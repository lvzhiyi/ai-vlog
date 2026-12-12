"""Expression portrait rendering independent of the database and job runner."""
from __future__ import annotations

import datetime as dt
import re
import subprocess
import tempfile
from collections.abc import Callable
from pathlib import Path
from typing import Any

from workers.config import Settings
from workers.services.asset_library import resolve_character_asset_url_to_path, save_character_asset_bytes
from workers.services.mock_frames import _fallback_solid_png_bytes

EXPRESSION_ORDER: tuple[str, ...] = ("neutral", "happy", "annoyed", "sad")

EXPRESSION_SPECS: dict[str, dict[str, Any]] = {
    "neutral": {
        "key": "neutral",
        "label": "日常松弛",
        "subtitle": "自然发呆 · 基准自拍",
        "prompt": (
            "Smartphone front-camera 9:16 portrait selfie, relaxed neutral expression, "
            "looking casually at lens, soft indoor window light, authentic skin texture"
        ),
        "vf": "scale=540:960:force_original_aspect_ratio=increase,crop=540:960,eq=brightness=0.0:saturation=1.0",
        "bg_hex": "0xE8EEF2",
        "bg_rgb": (232, 238, 242),
    },
    "happy": {
        "key": "happy",
        "label": "开心笑场",
        "subtitle": "眉眼弯弯 · 轻松安利",
        "prompt": (
            "Smartphone front-camera 9:16 portrait selfie, genuine warm laugh and bright crinkled eyes, "
            "slight head tilt, sunny warm indoor lighting, candid cheerful mood"
        ),
        "vf": "scale=570:1014:force_original_aspect_ratio=increase,crop=540:960:15:18,eq=brightness=0.05:saturation=1.18:gamma=1.06,colorbalance=rs=0.06:gs=0.02:bs=-0.04",
        "bg_hex": "0xF5E6D8",
        "bg_rgb": (245, 230, 216),
    },
    "annoyed": {
        "key": "annoyed",
        "label": "无语吐槽",
        "subtitle": "微皱眉头 · 嘴硬槽点",
        "prompt": (
            "Smartphone front-camera 9:16 portrait selfie, playful exasperated eye-roll and slight frown, "
            "comical complaining expression, handheld casual framing, cool daylight room"
        ),
        "vf": "scale=560:996:force_original_aspect_ratio=increase,crop=540:960:10:12,eq=contrast=1.10:saturation=0.92,colorbalance=rs=-0.03:gs=0.01:bs=0.05",
        "bg_hex": "0xEAE2EA",
        "bg_rgb": (234, 226, 234),
    },
    "sad": {
        "key": "sad",
        "label": "疲惫委屈",
        "subtitle": "熬夜叹气 · 脆弱倾诉",
        "prompt": (
            "Smartphone front-camera 9:16 portrait selfie, tired slightly downhearted vulnerable expression, "
            "soft sighing eyes, dim cozy bedside lamp lighting, intimate late-night vlog vibe"
        ),
        "vf": "scale=540:960:force_original_aspect_ratio=increase,crop=540:960,eq=brightness=-0.05:saturation=0.78,colorbalance=rs=-0.04:gs=0.0:bs=0.08",
        "bg_hex": "0xDCE4EE",
        "bg_rgb": (220, 228, 238),
    },
}


def _render_mock_expression_png(
    spec: dict[str, Any],
    base_face_path: Path | None,
) -> bytes:
    """用 ffmpeg 基于主头像生成同脸情绪滤镜变体，或离线生成 9:16 占位定妆照。"""
    with tempfile.TemporaryDirectory(prefix=".expr-mock-") as tmp:
        out_path = Path(tmp) / f"{spec['key']}.png"
        try:
            if base_face_path is not None and base_face_path.is_file():
                cmd = [
                    "ffmpeg",
                    "-nostdin",
                    "-v",
                    "error",
                    "-y",
                    "-i",
                    str(base_face_path),
                    "-vf",
                    spec["vf"],
                    "-frames:v",
                    "1",
                    str(out_path),
                ]
            else:
                cmd = [
                    "ffmpeg",
                    "-nostdin",
                    "-v",
                    "error",
                    "-y",
                    "-f",
                    "lavfi",
                    "-i",
                    f"color=c={spec['bg_hex']}:s=540x960:d=1",
                    "-frames:v",
                    "1",
                    str(out_path),
                ]
            proc = subprocess.run(cmd, capture_output=True, check=False)
            if proc.returncode == 0 and out_path.is_file() and out_path.stat().st_size > 0:
                return out_path.read_bytes()
        except OSError:
            pass
    return _fallback_solid_png_bytes(spec["bg_rgb"])


def _build_expression_storyboard(
    state: dict[str, Any],
    target_emotions: list[str],
    base_face_path: Path | None,
) -> dict[str, Any]:
    raw_id = str(state.get("character_id") or "char_01")
    char_id = re.sub(r"[^A-Za-z0-9_-]", "_", raw_id)
    if not char_id or not char_id[0].isalpha():
        char_id = f"char_{char_id}"

    core = state.get("core_profile") or {}
    anchors = core.get("visual_anchors") or {}
    appearance = anchors.get("appearance_prompt_tag") or "25岁东亚年轻人，自然日常素颜感"
    scenes = anchors.get("home_scenes") or []
    scene_desc = scenes[0].get("visual_prompt_tag", "") if scenes else ""

    char_entry: dict[str, Any] = {
        "name": core.get("name") or "主理人",
        "look": appearance,
    }
    if base_face_path is not None:
        char_entry["ref"] = str(base_face_path)

    shots: list[dict[str, Any]] = []
    for idx, emotion_key in enumerate(target_emotions, 1):
        spec = EXPRESSION_SPECS[emotion_key]
        shot: dict[str, Any] = {
            "id": idx,
            "expression_key": emotion_key,
            "image": f"{spec['prompt']}. {{{char_id}}}, {appearance}",
            "characters": [char_id],
            "line": "",
            "duration": 3.0,
        }
        if scene_desc:
            shot["scene_description"] = scene_desc
        shots.append(shot)

    return {
        "title": f"{char_id}_expressions",
        "defaults": {"voice": core.get("voice_anchor", {}).get("voice_id") or "Vivian"},
        "characters": {char_id: char_entry},
        "shots": shots,
    }


def render_expression_sheets(
    settings: Settings,
    job_id: str,
    character_id: str,
    state: dict[str, Any],
    normalized_targets: list[str],
    backend_name: str,
    on_progress: Callable[[int, str], None],
) -> dict[str, dict[str, Any]]:
    """Generate and save emotion portraits; the caller owns job and character persistence."""
    anchors = state.get("core_profile", {}).get("visual_anchors", {})
    face_uris = anchors.get("face_sheet_uris") or []
    base_face_path = (
        resolve_character_asset_url_to_path(settings.assets_dir, face_uris[0])
        if face_uris
        else None
    )

    generated_bytes: dict[str, bytes] = {}
    if backend_name == "ai_studio":
        from workers.services.local_studio import render_expression_pack

        storyboard = _build_expression_storyboard(
            state, normalized_targets, base_face_path
        )
        dest_dir = settings.assets_dir / "characters" / character_id / "_expr_work" / job_id
        rendered_paths = render_expression_pack(
            Path(settings.ai_studio_engine_dir),
            storyboard,
            dest_dir,
            on_progress=lambda pct, msg: on_progress(max(20, min(90, pct)), msg),
        )
        for emotion_key in normalized_targets:
            img_path = rendered_paths.get(emotion_key)
            if img_path and img_path.is_file():
                generated_bytes[emotion_key] = img_path.read_bytes()
    else:
        total = len(normalized_targets)
        for idx, emotion_key in enumerate(normalized_targets, 1):
            spec = EXPRESSION_SPECS[emotion_key]
            on_progress(
                15 + round(70 * idx / total),
                f"正在生成「{spec['label']}」情感照（{idx}/{total}）…",
            )
            generated_bytes[emotion_key] = _render_mock_expression_png(spec, base_face_path)

    if not generated_bytes:
        raise RuntimeError("未能生成任何情感定妆照")

    now_iso = dt.datetime.now(dt.timezone.utc).isoformat()
    saved_entries: dict[str, dict[str, Any]] = {}
    for emotion_key, raw_png in generated_bytes.items():
        spec = EXPRESSION_SPECS[emotion_key]
        _, url = save_character_asset_bytes(
            settings.assets_dir,
            character_id,
            f"expr_{emotion_key}",
            raw_png,
            "image/png",
        )
        saved_entries[emotion_key] = {
            "key": emotion_key,
            "label": spec["label"],
            "subtitle": spec["subtitle"],
            "image_url": url,
            "prompt": spec["prompt"],
            "backend": backend_name,
            "updated_at": now_iso,
        }

    return saved_entries
