"""Stateless director and render operations called by the NestJS entry service."""
import json
import shutil
import sys
import tempfile
from pathlib import Path

from workers.config import get_settings
from workers.services import storage
from workers.services.continuity import apply_continuity_diff, export_to_ai_studio_storyboard
from workers.services.director import DirectorService


def _progress(percent, message):
    print("@@progress " + json.dumps({"progress": percent, "message": message}, ensure_ascii=False),
          file=sys.stderr, flush=True)


def _render(payload, keyframes_only):
    settings = get_settings()
    if settings.storage_provider == "s3":
        settings.exports_dir.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(dir=settings.exports_dir) as temp:
            return _produce(payload, keyframes_only, settings, Path(temp))
    return _produce(payload, keyframes_only, settings, settings.exports_dir)


def _produce(payload, keyframes_only, settings, root):
    entry = payload["entry"]
    state = entry["continuity_snapshot_json"]
    entry_id = entry["id"]
    destination = (root / entry_id).resolve()
    if destination.parent != root.resolve():
        raise ValueError("无效的日记导出目录")
    destination.mkdir(parents=True, exist_ok=True)
    storyboard = export_to_ai_studio_storyboard(
        state,
        {
            "day_index": entry["day_index"],
            "vlog_title": entry["title"],
            "selected_outfit_ids": entry["selected_outfit_ids_json"],
            "shots": entry["shots_json"],
        },
        default_voice=state.get("core_profile", {}).get("voice_anchor", {}).get("voice_id") or "Vivian",
        assets_dir=settings.assets_dir,
        language="en" if settings.director_language == "en-US" else "zh",
    )
    if settings.storage_provider == "s3" and not keyframes_only:
        for shot in storyboard["shots"]:
            frame = destination / "keyframes" / f"shot_{int(shot['id']):02d}.png"
            storage.fetch("exports", root, frame)
    storyboard_path = destination / "studio_storyboard.json"
    with tempfile.TemporaryDirectory(dir=destination) as temp:
        staging = Path(temp)
        board = staging / storyboard_path.name
        board.write_text(json.dumps(storyboard, ensure_ascii=False, indent=2), encoding="utf8")
        board.replace(storyboard_path)
        if payload["backend"] == "ai_studio":
            from workers.services.local_studio import render_keyframes, render_preview

            render = render_keyframes if keyframes_only else render_preview
            render(Path(settings.ai_studio_engine_dir), storyboard, destination, on_progress=_progress)
        else:
            from workers.services.mock_frames import _write_mock_keyframe_png

            _progress(30, "正在输出分镜预览图…")
            for index, shot in enumerate(storyboard.get("shots", []), 1):
                shot_id = int(shot.get("id", index))
                frame = destination / "keyframes" / f"shot_{shot_id:02d}.png"
                if keyframes_only or not frame.is_file():
                    _write_mock_keyframe_png(frame, shot_id)
            if not keyframes_only:
                _progress(85, "正在生成视频预览…")
                manifest = {
                    "entry_id": entry_id, "title": storyboard.get("title"),
                    "shot_count": len(storyboard.get("shots", [])),
                    "aspect_ratio": "9:16", "mode": "mock_preview",
                }
                manifest_path = staging / "mock_render_manifest.json"
                manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf8")
                manifest_path.replace(destination / manifest_path.name)
                sample = Path(__file__).resolve().parents[1] / "workers/assets/mock_preview.mp4"
                shutil.copyfile(sample, staging / "preview.mp4")
                (staging / "preview.mp4").replace(destination / "preview.mp4")
    frames = [
        i for i in (int(shot.get("shot_index", n)) for n, shot in enumerate(entry["shots_json"], 1))
        if (destination / "keyframes" / f"shot_{i:02d}.png").is_file()
    ]
    reference = str(storyboard_path)
    if settings.storage_provider == "s3":
        for index in frames:
            storage.publish("exports", root, destination / "keyframes" / f"shot_{index:02d}.png")
        storage.publish("exports", root, storyboard_path)
        reference = storage.object_key("exports", root, storyboard_path)
        if not keyframes_only:
            storage.publish("exports", root, destination / "preview.mp4")
    return {"storyboard_path": reference, "frames": frames}


def handle(operation, payload):
    if operation == "draft":
        return DirectorService(get_settings()).generate_draft(**payload)
    if operation == "commit":
        return apply_continuity_diff(payload["state"], payload["director"])
    if operation in {"render", "keyframes"}:
        return _render(payload, operation == "keyframes")
    raise ValueError(f"Unknown entry operation: {operation}")
