"""File-backed media library and TTS operations called by the NestJS API."""
import re
from pathlib import Path
from typing import Any

from workers.config import get_settings
from workers.errors import WorkerError
from workers.services import storage
from workers.schemas import VoiceCatalogResponse, VoicePreviewRequest
from workers.services.asset_library import (
    CHAR_REF_CATEGORIES,
    MIME_BY_EXT,
    OUTFIT_CATEGORIES,
    get_library_thumbnail,
    list_library,
    resolve_library_file,
)
from workers.services.tts_service import TTSService, list_voice_catalog


def handle(operation: str, payload: dict[str, Any]) -> Any:
    settings = get_settings()
    if operation == "export_file":
        entry_id, filename = payload["id"], payload["filename"]
        if not re.fullmatch(r"[A-Za-z0-9_-]{1,64}", entry_id) or not re.fullmatch(
            r"preview[.]mp4|keyframes/shot_[0-9]{2}[.]png", filename
        ):
            raise WorkerError(404, "媒体文件不存在")
        target = settings.exports_dir / entry_id / filename
        if not storage.fetch("exports", settings.exports_dir, target):
            raise WorkerError(404, "媒体文件不存在")
        return str(target.resolve())
    if operation in ("list_assets", "asset_file"):
        collection = payload["collection"]
        folder, categories = {
            "character-refs": ("_character_refs", CHAR_REF_CATEGORIES),
            "outfits": ("_outfits", OUTFIT_CATEGORIES),
        }[collection]
        root = Path(settings.ai_studio_engine_dir).expanduser() / "output" / folder
        if operation == "list_assets":
            return list_library(
                root, categories,
                f"{settings.api_v1_prefix}/assets/{collection}/image",
                category=payload["category"], query=payload["q"],
                offset=payload["offset"], limit=payload["limit"],
                include_season=collection == "outfits",
            )
        try:
            if payload["thumb"]:
                path, mime = get_library_thumbnail(
                    root, settings.assets_dir / "thumbs" / folder.lstrip("_"), payload["id"]
                )
            else:
                path = resolve_library_file(root, payload["id"])
                mime = MIME_BY_EXT[path.suffix.lower()]
        except ValueError as exc:
            raise WorkerError(404, str(exc)) from exc
        return {"path": str(path.resolve()), "mime": mime}

    if operation == "voice_catalog":
        return VoiceCatalogResponse(
            **TTSService(settings).status_summary(), voices=list_voice_catalog(payload.get("archetype"))
        ).model_dump()
    if operation == "voice_preview":
        request = VoicePreviewRequest.model_validate(payload.get("request"))
        try:
            return TTSService(settings).synthesize_preview(
                text=request.text, voice_id=request.voice_id, emotion=request.emotion,
                params=request.params, provider_override=request.provider,
                ref_audio_uri=payload.get("ref_audio_uri"),
            )
        except Exception as exc:
            raise WorkerError(502, str(exc)) from exc
    if operation == "voice_file":
        filename = payload["filename"]
        if ".." in filename or not re.fullmatch(r"[A-Za-z0-9._-]{1,120}\.wav", filename):
            raise WorkerError(404, "试听音频不存在")
        base = (settings.assets_dir / "voice_previews").resolve()
        target = (base / filename).resolve()
        if not target.is_relative_to(base) or not storage.fetch("assets", settings.assets_dir, target):
            raise WorkerError(404, "试听音频不存在")
        return str(target)
    raise ValueError(f"Unknown media operation: {operation}")
