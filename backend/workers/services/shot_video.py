"""Video stage for Vlog. Keep provider state outside public exports."""
from __future__ import annotations

import hashlib
import json
import os
import shutil
import subprocess
import tempfile
import sys
import time
from pathlib import Path
from uuid import uuid4

from workers.services import fal_kling, storage


def digest(value):
    return hashlib.sha256(json.dumps(value, sort_keys=True, ensure_ascii=False).encode()).hexdigest()


def portable_refs(value, assets_dir):
    """Remove host-specific cache roots from storyboard reference paths."""
    if isinstance(value, dict):
        return {k: portable_refs(v, assets_dir) for k, v in value.items()}
    if isinstance(value, list):
        return [portable_refs(v, assets_dir) for v in value]
    if isinstance(value, str) and value.startswith(str(assets_dir) + os.sep):
        return "assets/" + Path(value).relative_to(assets_dir).as_posix()
    return value


def valid_clip(path):
    return path.is_file() and subprocess.run(
        ["ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i", str(path),
         "-map", "0:v:0", "-f", "null", "-"], stderr=subprocess.DEVNULL
    ).returncode == 0


class LocalShotStore:
    """Single-writer per entry, guaranteed by the render queue."""

    def __init__(self, root: Path):
        self.root = root
        root.mkdir(parents=True, exist_ok=True, mode=0o700)

    def load(self, key):
        path = self.root / f"{key}.json"
        return json.loads(path.read_text()) if storage.fetch("shot-cache", self.root.parent, path) else {}

    def save(self, key, state):
        with tempfile.TemporaryDirectory(dir=self.root) as tmp:
            path = Path(tmp) / "state"
            path.write_text(json.dumps(state, allow_nan=False))
            path.replace(self.root / f"{key}.json")
        storage.publish("shot-cache", self.root.parent, self.root / f"{key}.json")

    def restore(self, key, target):
        path = self.root / f"{key}.mp4"
        if not storage.fetch("shot-cache", self.root.parent, path) or not valid_clip(path):
            return False
        shutil.copyfile(path, target)
        return True

    def publish(self, key, source):
        if not valid_clip(source):
            raise RuntimeError("镜头片段缺失或无法解码")
        with tempfile.TemporaryDirectory(dir=self.root) as tmp:
            path = Path(tmp) / "clip"
            shutil.copyfile(source, path)
            path.replace(self.root / f"{key}.mp4")
        storage.publish("shot-cache", self.root.parent, self.root / f"{key}.mp4")


def invoke(command, request):
    # Only a server-configured executable. Never pass credentials via argv.
    result = subprocess.run(
        [command], input=json.dumps(request), text=True, capture_output=True, timeout=90,
        env={k: v for k, v in os.environ.items() if k in ("PATH", "HOME", "LANG") or k.startswith("VLOG_VIDEO_")},
    )
    if result.returncode:
        raise RuntimeError("视频适配器调用失败")
    try:
        response = json.loads(result.stdout)
        if isinstance(response, dict):
            return response
    except ValueError:
        pass
    raise RuntimeError("视频适配器响应无效")


def adapter_render(command, request, store, key, target, *, fal=None):
    state = store.load(key)
    if fal and state.get("status") == "submitting" and not state.get("task_id"):
        raise RuntimeError(f"可灵提交结果不明，请核对后恢复镜头 {key}")
    payload = None
    if not state or state["status"] == "failed":
        if fal:
            payload = fal_kling.prepare(request)
        if state:
            store.save(f"{key}-attempt-{state['attempt']}", state)
        state = {"status": "submitting", "request_id": uuid4().hex,
                 "attempt": state.get("attempt", 0) + 1, "model": request["model"],
                 "shot": request["shot"], "provider": "fal_kling" if fal else "adapter"}
        store.save(key, state)
    if not state.get("task_id"):
        submission = dict(request, action="submit", request_id=state["request_id"])
        try:
            reply = fal_kling.call(fal, submission, payload) if fal else invoke(command, submission)
        except fal_kling.Rejected:
            state.update(status="failed")
            store.save(key, state)
            raise
        task = reply.get("task_id")
        if not isinstance(task, str) or not task.strip():
            raise RuntimeError("视频适配器未返回任务 ID")
        state.update(task_id=task, status="running")
        store.save(key, state)

    deadline = time.monotonic() + 600
    while time.monotonic() < deadline:
        poll = {"action": "query", "task_id": state["task_id"],
                "model": state["model"], "output": str(target)}
        reply = fal_kling.call(fal, poll) if fal else invoke(command, poll)
        status = reply.get("status")
        if status in ("succeeded", "failed"):
            state.update(status=status, cost=reply.get("cost"), currency=reply.get("currency"))
            event = {k: state[k] for k in ("request_id", "model", "shot", "status", "cost", "currency")}
            print("@@cost " + json.dumps(event), file=sys.stderr, flush=True)
            store.save(key, state)
            if status == "failed":
                raise RuntimeError("第三方镜头生成失败")
            store.publish(key, target)
            return
        if status not in ("queued", "running"):
            raise RuntimeError("未知的视频任务状态")
        time.sleep(3)
    raise TimeoutError("第三方镜头仍在生成，重试将继续查询")


def generate_clips(board, out, settings, store, run_stage, progress=None, *, config=None):
    clips = out / "clips"
    clips.mkdir(exist_ok=True)
    timeline = json.loads((out / "timeline.json").read_text())
    shots = board["shots"]
    if not shots or len(timeline) != len(shots):
        raise RuntimeError("分镜与时间线不一致")
    local = settings.video_provider == "studio"
    cfg = config or Path(settings.ai_studio_engine_dir).expanduser() / "config.toml"
    version = hashlib.sha256(cfg.read_bytes()).hexdigest() if local else settings.video_model
    fal = settings if settings.video_provider == "fal_kling" else None
    if fal:
        fal_kling.check_config(fal)
        version = fal_kling.MODEL
        for row in timeline:
            fal_kling.duration(row["duration"])
    pending = []
    for index, (shot, row) in enumerate(zip(shots, timeline), 1):
        name = f"{int(shot['id']):02d}"
        if row["name"] != name:
            raise RuntimeError("镜头编号与时间线不一致")
        image = out / "images" / f"{name}.png"
        target = clips / f"{name}.mp4"
        inputs = [shot, board.get("characters"), board.get("defaults")]
        if settings.storage_provider == "s3":
            inputs = portable_refs(inputs, settings.assets_dir.resolve())
        key = digest([settings.video_provider, version, settings.video_adapter if not local and not fal else "",
                      *inputs, row["duration"],
                      hashlib.sha256(image.read_bytes()).hexdigest()])
        if store.restore(key, target):
            continue
        if local:
            pending.append((key, target))
        else:
            if progress:
                progress(55 + 25 * index // len(shots), f"正在生成镜头 {index}/{len(shots)}")
            adapter_render(settings.video_adapter, {
                "model": version, "shot": name, "image": str(image),
                "duration": row["duration"], "motion": shot.get("motion", ""),
                "prompt": shot.get("image", ""), "aspect_ratio": "9:16",
            }, store, key, target, fal=fal)
    if pending:
        # Studio writes each finished clip atomically. Keep completed shots even
        # when a later shot fails, without launching the model once per shot.
        try:
            run_stage("i2v")
        except Exception:
            for key, target in pending:
                if valid_clip(target):
                    store.publish(key, target)
            raise
        for key, target in pending:
            store.publish(key, target)
