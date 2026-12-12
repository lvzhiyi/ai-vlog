"""角色参考图库、服装库检索与本地角色资产持久化服务（零 Pillow 依赖）。"""
from __future__ import annotations

import hashlib
import re
import subprocess
import tempfile
from pathlib import Path
from typing import Any
from urllib.parse import quote

from workers.services import storage

CHAR_REF_CATEGORIES: tuple[str, ...] = ("face", "styling")
OUTFIT_CATEGORIES: tuple[str, ...] = (
    "春",
    "夏",
    "秋",
    "冬",
    "パーティ",
    "セクシー",
    "ランジェリー",
    "水着",
)
OUTFIT_SEASON_MAP: dict[str, list[str]] = {
    "春": ["spring"],
    "夏": ["summer"],
    "秋": ["autumn"],
    "冬": ["winter"],
}
IMAGE_EXTS: set[str] = {".png", ".jpg", ".jpeg", ".webp"}
MIME_BY_EXT: dict[str, str] = {
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".webp": "image/webp",
    ".wav": "audio/wav",
    ".mp3": "audio/mpeg",
    ".m4a": "audio/mp4",
    ".ogg": "audio/ogg",
}
EXT_BY_MIME: dict[str, str] = {
    "image/png": ".png",
    "image/jpeg": ".jpg",
    "image/webp": ".webp",
}
AUDIO_EXT_BY_MIME: dict[str, str] = {
    "audio/wav": ".wav",
    "audio/x-wav": ".wav",
    "audio/wave": ".wav",
    "audio/mpeg": ".mp3",
    "audio/mp3": ".mp3",
    "audio/mp4": ".m4a",
    "audio/x-m4a": ".m4a",
    "audio/m4a": ".m4a",
    "audio/aac": ".m4a",
    "audio/ogg": ".ogg",
    "video/mp4": ".mp4",
    "video/quicktime": ".mov",
}
MAX_UPLOAD_BYTES: int = 5 * 1024 * 1024
MAX_AUDIO_UPLOAD_BYTES: int = 15 * 1024 * 1024

_PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
_JPEG_MAGIC = b"\xff\xd8\xff"
_CHAR_ASSET_URL_RE = re.compile(
    r"^/api/v1/characters/([A-Za-z0-9_-]{1,64})/assets/([A-Za-z0-9._-]{1,120})$"
)


def _category_sort_key(name: str, category_order: tuple[str, ...]) -> tuple[int, str]:
    try:
        idx = category_order.index(name)
    except ValueError:
        idx = len(category_order)
    return (idx, name)


def resolve_library_file(root: Path, item_id: str) -> Path:
    """安全解析素材库相对路径（category/filename），防止路径穿越与符号链接越界。"""
    if not isinstance(item_id, str) or "\\" in item_id or "/" not in item_id:
        raise ValueError("找不到指定的参考图")
    parts = item_id.split("/")
    if len(parts) != 2:
        raise ValueError("找不到指定的参考图")
    category, filename = parts
    if (
        not category
        or not filename
        or category in (".", "..")
        or filename in (".", "..")
        or category.startswith(".")
        or filename.startswith(".")
        or Path(filename).suffix.lower() not in IMAGE_EXTS
    ):
        raise ValueError("找不到指定的参考图")

    cat_dir = root / category
    target = cat_dir / filename
    if not root.is_dir() or cat_dir.is_symlink() or target.is_symlink():
        raise ValueError("找不到指定的参考图")
    resolved_root = root.resolve()
    resolved_target = target.resolve()
    if not resolved_target.is_relative_to(resolved_root) or not resolved_target.is_file():
        raise ValueError("找不到指定的参考图")
    return resolved_target


def list_library(
    root: Path,
    category_order: tuple[str, ...],
    url_prefix: str,
    category: str = "",
    query: str = "",
    offset: int = 0,
    limit: int = 36,
    include_season: bool = False,
) -> dict[str, Any]:
    """分页检索素材库目录中的分类与图片条目。"""
    bounded_limit = max(1, min(100, int(limit)))
    bounded_offset = max(0, int(offset))
    if not root.is_dir():
        return {
            "categories": [],
            "total": 0,
            "offset": bounded_offset,
            "limit": bounded_limit,
            "items": [],
        }

    cat_dirs = [
        d
        for d in root.iterdir()
        if not d.name.startswith(".") and not d.is_symlink() and d.is_dir()
    ]
    cat_dirs.sort(key=lambda d: _category_sort_key(d.name, category_order))

    categories: list[dict[str, Any]] = []
    matched: list[dict[str, Any]] = []
    q = (query or "").strip().lower()
    cat_filter = (category or "").strip()

    for cat_dir in cat_dirs:
        files = sorted(
            (
                p
                for p in cat_dir.iterdir()
                if not p.name.startswith(".")
                and not p.is_symlink()
                and p.is_file()
                and p.suffix.lower() in IMAGE_EXTS
            ),
            key=lambda p: p.name,
        )
        if not files:
            continue
        categories.append({"name": cat_dir.name, "count": len(files)})
        if cat_filter and cat_dir.name != cat_filter:
            continue
        for p in files:
            rel_id = f"{cat_dir.name}/{p.name}"
            if q and q not in p.name.lower() and q not in rel_id.lower():
                continue
            encoded = quote(rel_id, safe="")
            item: dict[str, Any] = {
                "id": rel_id,
                "category": cat_dir.name,
                "name": p.stem,
                "thumb_url": f"{url_prefix}?id={encoded}&thumb=1",
                "image_url": f"{url_prefix}?id={encoded}",
            }
            if include_season:
                item["season_fit"] = OUTFIT_SEASON_MAP.get(cat_dir.name, ["all"])
            matched.append(item)

    total = len(matched)
    page_items = matched[bounded_offset : bounded_offset + bounded_limit]
    return {
        "categories": categories,
        "total": total,
        "offset": bounded_offset,
        "limit": bounded_limit,
        "items": page_items,
    }


def get_library_thumbnail(
    root: Path,
    cache_dir: Path,
    item_id: str,
    max_side: int = 260,
) -> tuple[Path, str]:
    """优先命中 ai-studio 只读缩略图缓存，否则在后端可写目录用 ffmpeg 生成 JPEG 缩略图。"""
    src = resolve_library_file(root, item_id)
    stat = src.stat()
    side = max(64, min(800, int(max_side)))
    digest = hashlib.sha256(f"{item_id}:{stat.st_mtime_ns}:{side}".encode("utf-8")).hexdigest()

    ro_thumb = root / ".thumbs" / f"{digest}.jpg"
    if ro_thumb.is_file():
        return ro_thumb, "image/jpeg"

    rw_dir = cache_dir / ".thumbs"
    rw_thumb = rw_dir / f"{digest}.jpg"
    if rw_thumb.is_file():
        return rw_thumb, "image/jpeg"

    src_mime = MIME_BY_EXT.get(src.suffix.lower(), "image/png")
    try:
        rw_dir.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(dir=rw_dir, prefix=".thumb-") as tmp:
            temp_out = Path(tmp) / "thumb.jpg"
            proc = subprocess.run(
                [
                    "ffmpeg",
                    "-nostdin",
                    "-v",
                    "error",
                    "-y",
                    "-i",
                    str(src),
                    "-vf",
                    f"scale={side}:{side}:force_original_aspect_ratio=decrease",
                    "-frames:v",
                    "1",
                    "-q:v",
                    "4",
                    str(temp_out),
                ],
                capture_output=True,
                check=False,
            )
            if proc.returncode == 0 and temp_out.is_file() and temp_out.stat().st_size > 0:
                temp_out.replace(rw_thumb)
                return rw_thumb, "image/jpeg"
    except OSError:
        pass
    return src, src_mime


def validate_image_bytes(data: bytes, content_type: str) -> tuple[str, str]:
    """校验上传图片的大小、MIME 与魔数头，返回 (扩展名, 标准 MIME)。"""
    mime = (content_type or "").split(";", 1)[0].strip().lower()
    if mime == "image/jpg":
        mime = "image/jpeg"
    if mime not in EXT_BY_MIME:
        raise ValueError("仅支持 PNG、JPEG 或 WebP 图片")
    if not data or len(data) > MAX_UPLOAD_BYTES:
        raise ValueError("请上传不超过 5 MB 的图片")

    if mime == "image/png" and not data.startswith(_PNG_MAGIC):
        raise ValueError("PNG 图片文件头校验失败")
    if mime == "image/jpeg" and not data.startswith(_JPEG_MAGIC):
        raise ValueError("JPEG 图片文件头校验失败")
    if mime == "image/webp" and not (len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP"):
        raise ValueError("WebP 图片文件头校验失败")
    return EXT_BY_MIME[mime], mime


def save_character_asset_bytes(
    assets_dir: Path,
    character_id: str,
    prefix: str,
    data: bytes,
    content_type: str,
) -> tuple[Path, str]:
    """将校验后的图片字节原子写入角色资产目录并返回 (磁盘路径, 访问 URL)。"""
    ext, _ = validate_image_bytes(data, content_type)
    safe_prefix = re.sub(r"[^A-Za-z0-9_-]", "_", prefix).strip("_") or "asset"
    short_hash = hashlib.sha256(data).hexdigest()[:10]
    filename = f"{safe_prefix}_{short_hash}{ext}"

    char_dir = assets_dir / "characters" / character_id
    char_dir.mkdir(parents=True, exist_ok=True)
    target = char_dir / filename
    with tempfile.TemporaryDirectory(dir=char_dir, prefix=".tmp-") as tmp:
        staged = Path(tmp) / filename
        staged.write_bytes(data)
        staged.replace(target)
    storage.publish("assets", assets_dir, target)
    return target, f"/api/v1/characters/{character_id}/assets/{filename}"


def copy_library_asset_to_character(
    src: Path,
    assets_dir: Path,
    character_id: str,
    prefix: str,
) -> tuple[Path, str]:
    """从参考库复制图片到角色独立资产目录。"""
    mime = MIME_BY_EXT.get(src.suffix.lower())
    if not mime or not src.is_file():
        raise ValueError("参考图片格式不受支持或文件不存在")
    return save_character_asset_bytes(assets_dir, character_id, prefix, src.read_bytes(), mime)


def resolve_character_asset_url_to_path(assets_dir: Path | None, uri: str | None) -> Path | None:
    """将角色资产 URL 或本地路径安全解析为真实存在的磁盘文件路径。"""
    if not uri:
        return None
    text = str(uri).strip()
    if not text:
        return None
    match = _CHAR_ASSET_URL_RE.fullmatch(text)
    if match and assets_dir is not None:
        char_id, filename = match.groups()
        if ".." in filename:
            return None
        base = (assets_dir / "characters" / char_id).resolve()
        candidate = (base / filename).resolve()
        if candidate.is_relative_to(base) and storage.fetch("assets", assets_dir, candidate):
            return candidate
        return None
    if text.startswith(("oss://", "http://", "https://", "mock://")):
        return None
    local = Path(text).expanduser()
    if local.is_file():
        return local.resolve()
    return None


def save_character_audio_bytes(
    assets_dir: Path,
    character_id: str,
    prefix: str,
    data: bytes,
    content_type: str,
) -> tuple[Path, str]:
    """校验上传音频或带人声短视频，统一转码为 24kHz 单声道 WAV 声纹参考并保存。"""
    mime = (content_type or "").split(";", 1)[0].strip().lower()
    if mime not in AUDIO_EXT_BY_MIME:
        raise ValueError("仅支持 WAV/MP3/M4A/OGG 音频或 MP4/MOV 语音片段")
    if not data or len(data) > MAX_AUDIO_UPLOAD_BYTES:
        raise ValueError("请上传不超过 15 MB 的声音样本")

    src_ext = AUDIO_EXT_BY_MIME[mime]
    out_bytes = data
    out_ext = ".wav"
    converted = False

    with tempfile.TemporaryDirectory(prefix=".voice-ref-") as tmp:
        src = Path(tmp) / f"src{src_ext}"
        dst = Path(tmp) / "ref_24k.wav"
        src.write_bytes(data)
        try:
            proc = subprocess.run(
                [
                    "ffmpeg",
                    "-nostdin",
                    "-v",
                    "error",
                    "-y",
                    "-i",
                    str(src),
                    "-vn",
                    "-ar",
                    "24000",
                    "-ac",
                    "1",
                    "-t",
                    "30",
                    str(dst),
                ],
                capture_output=True,
                check=False,
            )
            if proc.returncode == 0 and dst.is_file() and dst.stat().st_size > 44:
                out_bytes = dst.read_bytes()
                converted = True
        except OSError:
            pass

    if not converted:
        if src_ext != ".wav" or not data.startswith(b"RIFF"):
            raise ValueError("音频转码失败，请直接上传标准 WAV 音频或确认系统已安装 ffmpeg")
        out_ext = ".wav"

    safe_prefix = re.sub(r"[^A-Za-z0-9_-]", "_", prefix).strip("_") or "voice_ref"
    short_hash = hashlib.sha256(out_bytes).hexdigest()[:10]
    filename = f"{safe_prefix}_{short_hash}{out_ext}"

    char_dir = assets_dir / "characters" / character_id
    char_dir.mkdir(parents=True, exist_ok=True)
    target = char_dir / filename
    with tempfile.TemporaryDirectory(dir=char_dir, prefix=".tmp-") as tmp:
        staged = Path(tmp) / filename
        staged.write_bytes(out_bytes)
        staged.replace(target)
    storage.publish("assets", assets_dir, target)
    return target, f"/api/v1/characters/{character_id}/assets/{filename}"
