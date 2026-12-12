"""Run the installed Studio CLI in a per-render workspace; publish only verified output."""
from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import tempfile
from textwrap import fill
import tomllib
from collections.abc import Callable
from pathlib import Path
from urllib.parse import urlsplit
from uuid import uuid4

ProgressCallback = Callable[[int, str], None]


def _shot_index_from_dict(shot: dict, fallback_idx: int) -> int:
    raw = shot.get("id", fallback_idx)
    try:
        return int(raw)
    except (TypeError, ValueError):
        return fallback_idx


def _prepare_workspace(engine: Path, storyboard: dict, work: Path) -> tuple[Path, Path, dict]:
    engine = engine.expanduser().resolve()
    python = engine / ".venv/bin/python"
    if not python.is_file():
        raise FileNotFoundError(f"找不到已安装的 AI Studio 引擎：{python}")
    config = engine / "config.toml"
    with config.open("rb") as f:
        cfg = tomllib.load(f)
    if urlsplit(cfg["comfy"]["url"]).hostname not in {"127.0.0.1", "localhost", "::1"}:
        raise ValueError("本机渲染仅允许本地 ComfyUI")

    shutil.copytree(
        engine / "studio",
        work / "studio",
        ignore=shutil.ignore_patterns("__pycache__", "static"),
    )
    shutil.copyfile(config, work / "config.toml")
    (work / "workflows").symlink_to(engine / "workflows", target_is_directory=True)
    if (engine / "models").is_dir():
        (work / "models").symlink_to(engine / "models", target_is_directory=True)

    board = json.loads(json.dumps(storyboard))
    for shot in board.get("shots", []):
        if shot.get("voice", board.get("defaults", {}).get("voice")) == "voice_lxx_clone_v2":
            shot["voice"] = cfg["tts"]["default_voice"]
        shot["line"] = re.sub(r"\[sound:[^\]]*\]", "", shot.get("line", ""), flags=re.I).strip()
    for char in board.get("characters", {}).values():
        if char.get("ref"):
            ref_path = Path(char["ref"]).expanduser()
            char["ref"] = str(ref_path if ref_path.is_absolute() else (engine / ref_path))

    source = work / f"agent-run-{uuid4()}.json"
    source.write_text(json.dumps(board, ensure_ascii=False), encoding="utf-8")
    return python, source, board


def _map_stage_progress(line: str) -> tuple[int, str] | None:
    if "定妆照" in line or "出图" in line or "生成镜头" in line:
        return 25, "正在调用 ComfyUI 绘制第一视角关键帧…"
    if "配音" in line:
        return 48, "正在合成角色自然口语声线…"
    if "图生视频" in line:
        return 68, "正在驱动第一视角动态镜头…"
    if "字幕" in line:
        return 84, "正在校准时间轴与口语字幕…"
    if "预览视频" in line or "合成" in line:
        return 92, "正在拼装 9:16 成片并封装音频…"
    return None


def _run_studio_cli(
    python: Path,
    work: Path,
    args: list[str],
    on_progress: ProgressCallback | None = None,
) -> None:
    env = {k: v for k, v in os.environ.items() if not k.startswith(("STUDIO_", "VLOG_VIDEO_", "AWS_", "S3_", "FAL_"))}
    env.update(PYTHONPATH=str(work), HF_HUB_OFFLINE="1", UV_OFFLINE="1")
    process = subprocess.Popen(
        [str(python), "-m", "studio.cli", *args],
        cwd=work,
        env=env,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )
    tail = ""
    last_progress = -1
    assert process.stdout is not None
    for raw_line in process.stdout:
        tail = (tail + raw_line)[-2000:]
        if on_progress is not None:
            mapped = _map_stage_progress(raw_line)
            if mapped is not None:
                pct, msg = mapped
                if pct > last_progress:
                    last_progress = pct
                    on_progress(pct, msg)
    returncode = process.wait()
    if returncode:
        raise RuntimeError(f"本机 AI Studio 渲染失败：{tail}")


def _publish_keyframes(src_images_dir: Path, keyframes_dir: Path, shots: list[dict]) -> list[int]:
    keyframes_dir.mkdir(parents=True, exist_ok=True)
    published: list[int] = []
    for idx, shot in enumerate(shots, 1):
        shot_id = _shot_index_from_dict(shot, idx)
        src = src_images_dir / f"{shot_id:02d}.png"
        if not src.is_file():
            continue
        dst = keyframes_dir / f"shot_{shot_id:02d}.png"
        with tempfile.TemporaryDirectory(dir=keyframes_dir, prefix=".kf-") as tmp:
            staged = Path(tmp) / dst.name
            shutil.copyfile(src, staged)
            staged.replace(dst)
        published.append(shot_id)
    return published


def render_keyframes(
    engine: Path,
    storyboard: dict,
    destination: Path,
    on_progress: ProgressCallback | None = None,
) -> list[int]:
    """仅运行 AI Studio 的出图阶段，产出可供用户复核的 9:16 分镜首帧。"""
    destination = destination.resolve()
    destination.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination, prefix=".studio-kf-") as tmp:
        work = Path(tmp)
        python, source, board = _prepare_workspace(engine, storyboard, work)
        shots = board.get("shots") or []
        if not shots:
            raise RuntimeError("分镜为空，无法生成首帧预览")
        if on_progress is not None:
            on_progress(20, "正在调用 ComfyUI 绘制分镜首帧预览…")
        _run_studio_cli(
            python,
            work,
            ["--llm-mode", "local", "run", str(source), "--only", "images", "--no-qa"],
            on_progress=on_progress,
        )
        out = work / "output" / "agent" / source.stem
        published = _publish_keyframes(out / "images", destination / "keyframes", shots)
        if not published:
            raise RuntimeError("未生成任何分镜首帧预览图")
        return published


def render_expression_pack(
    engine: Path,
    storyboard: dict,
    destination: Path,
    on_progress: ProgressCallback | None = None,
) -> dict[str, Path]:
    """仅运行 AI Studio 出图阶段，生成并映射角色多情绪定妆照文件路径。"""
    destination = destination.resolve()
    destination.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination, prefix=".studio-expr-") as tmp:
        work = Path(tmp)
        python, source, board = _prepare_workspace(engine, storyboard, work)
        shots = board.get("shots") or []
        if not shots:
            raise RuntimeError("情感定妆照分镜为空")
        if on_progress is not None:
            on_progress(25, "正在调用 ComfyUI 绘制角色喜怒哀乐定妆照…")
        _run_studio_cli(
            python,
            work,
            ["--llm-mode", "local", "run", str(source), "--only", "images", "--no-qa"],
            on_progress=on_progress,
        )
        out_images = work / "output" / "agent" / source.stem / "images"
        published_dir = destination / "published"
        published_dir.mkdir(parents=True, exist_ok=True)
        result: dict[str, Path] = {}
        for idx, shot in enumerate(shots, 1):
            shot_id = _shot_index_from_dict(shot, idx)
            expr_key = str(shot.get("expression_key") or f"expr_{shot_id}")
            src = out_images / f"{shot_id:02d}.png"
            if src.is_file():
                dst = published_dir / f"{expr_key}.png"
                shutil.copyfile(src, dst)
                result[expr_key] = dst
        if not result:
            raise RuntimeError("AI Studio 未输出任何情感定妆照")
        return result


def _prepare_cloud_narration(board: dict, audio_dir: Path) -> None:
    from workers.config import get_settings
    from workers.services.tts_service import TTSService

    settings = get_settings()
    if settings.tts_provider == "mock":
        return
    speech = TTSService(settings.model_copy(update={"tts_fallback_to_mock": False}))
    audio_dir.mkdir(parents=True, exist_ok=True)
    for shot in board["shots"]:
        if not shot.get("line"):
            continue
        result = speech.synthesize_preview(
            text=shot["line"], voice_id=shot.get("voice") or "Vivian",
            emotion=shot.get("expression_key") or "neutral", params=shot.get("voice_params"),
            ref_audio_uri=shot.get("voice_ref_audio"),
        )
        if result["fallback_used"] or result["provider_used"] != settings.tts_provider or result["duration_sec"] <= 0:
            raise RuntimeError("分镜未取得有效云端语音")
        cached = settings.assets_dir / "voice_previews" / Path(result["audio_url"]).name
        shutil.copyfile(cached, audio_dir / f"{int(shot['id']):02d}.wav")
        shot["duration"] = max(float(shot.get("duration") or 0), result["duration_sec"] + 0.15)


def _srt_timestamp(seconds: float) -> str:
    second, millis = divmod(round(seconds * 1000), 1000)
    minute, second = divmod(second, 60)
    hour, minute = divmod(minute, 60)
    return f"{hour:02d}:{minute:02d}:{second:02d},{millis:03d}"


def _mux_english_subtitles(out: Path, shots: list[dict]) -> Path:
    timeline = json.loads((out / "timeline.json").read_text(encoding="utf-8"))
    captions = []
    for shot, beat in zip(shots, timeline, strict=True):
        if not beat["speech"] or not beat["line"]:
            continue
        text = shot.get("subtitle_text") or beat["line"]
        start = _srt_timestamp(beat["start"])
        end = _srt_timestamp(beat["start"] + min(beat["speech"], beat["duration"]))
        caption = fill(" ".join(text.split()), width=36, break_long_words=False, break_on_hyphens=False)
        captions.append(f"{len(captions) + 1}\n{start} --> {end}\n{caption}\n")
    if not captions:
        raise RuntimeError("No timed narration was available for the English subtitles")
    srt = out / "subtitles-en.srt"
    srt.write_text("\n".join(captions), encoding="utf-8")
    output = out / "preview-en.mp4"
    subprocess.run([
        "ffmpeg", "-nostdin", "-v", "error", "-i", str(out / "preview.mp4"), "-i", str(srt),
        "-map", "0:v:0", "-map", "0:a:0", "-map", "1:0", "-c", "copy", "-c:s", "mov_text",
        "-metadata:s:s:0", "language=eng", "-disposition:s:0", "default", "-movflags", "+faststart",
        str(output),
    ], check=True)
    return output


def render_preview(
    engine: Path,
    storyboard: dict,
    destination: Path,
    on_progress: ProgressCallback | None = None,
) -> list[int]:
    """按阶段运行，允许替换图生视频，验证后发布 preview.mp4。"""
    from workers.config import get_settings
    from workers.services.shot_video import LocalShotStore, generate_clips

    settings = get_settings()
    if settings.video_provider == "fal_kling":
        from workers.services.fal_kling import check_config
        check_config(settings)
    if settings.video_provider == "adapter":
        adapter = Path(settings.video_adapter)
        if not (settings.video_model.strip() and adapter.is_absolute()
                and adapter.is_file() and os.access(adapter, os.X_OK)):
            raise ValueError("请配置 VIDEO_MODEL 和可执行的 VIDEO_ADAPTER 绝对路径")
    store = LocalShotStore(settings.shot_cache_dir / destination.resolve().name)
    destination = destination.resolve()
    destination.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination, prefix=".studio-") as tmp:
        work = Path(tmp)
        python, source, board = _prepare_workspace(engine, storyboard, work)
        shots = board.get("shots") or []
        out = work / "output" / "agent" / source.stem
        _prepare_cloud_narration(board, out / "audio")
        source.write_text(json.dumps(board, ensure_ascii=False), encoding="utf-8")
        work_images = out / "images"
        keyframes_dir = destination / "keyframes"

        # 复用两段式渲染中已生成的分镜首帧，避免重复耗费出图算力
        if keyframes_dir.is_dir():
            work_images.mkdir(parents=True, exist_ok=True)
            for idx, shot in enumerate(shots, 1):
                shot_id = _shot_index_from_dict(shot, idx)
                cached = keyframes_dir / f"shot_{shot_id:02d}.png"
                if cached.is_file():
                    shutil.copyfile(cached, work_images / f"{shot_id:02d}.png")

        def run_stage(stage: str) -> None:
            _run_studio_cli(
                python, work,
                ["--llm-mode", "local", "run", str(source), "--only", stage, "--no-qa"],
                on_progress=on_progress,
            )

        if not shots or len({s["id"] for s in shots}) != len(shots):
            raise ValueError("分镜为空或编号重复")
        run_stage("images")
        published_keyframes = _publish_keyframes(work_images, keyframes_dir, shots)
        if len(published_keyframes) != len(shots):
            raise RuntimeError("分镜首帧缺失")
        run_stage("audio")
        generate_clips(board, out, settings, store, run_stage, on_progress, config=work / "config.toml")
        run_stage("subtitle")
        subtitles = out / "subtitles.srt"
        if not subtitles.read_text(encoding="utf-8").strip():
            subtitles.unlink()  # FFmpeg cannot demux an empty subtitle file.
        run_stage("video")

        if not shots or len(list((out / "clips").glob("*.mp4"))) != len(shots):
            raise RuntimeError("图生视频片段缺失，未发布预览")
        preview = (
            _mux_english_subtitles(out, shots)
            if board.get("defaults", {}).get("language") == "en" and any(s.get("line") for s in shots)
            else out / "preview.mp4"
        )
        subprocess.run(
            [
                "ffmpeg",
                "-nostdin",
                "-v",
                "error",
                "-xerror",
                "-i",
                str(preview),
                "-map",
                "0:v:0",
                "-map",
                "0:a?",
                "-f",
                "null",
                "-",
            ],
            check=True,
        )
        with tempfile.TemporaryDirectory(dir=destination, prefix=".pub-") as pub_tmp:
            staged = Path(pub_tmp) / "preview.mp4"
            shutil.copyfile(preview, staged)
            staged.replace(destination / "preview.mp4")
        return published_keyframes
