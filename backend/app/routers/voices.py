"""云端高表现力 TTS 音色目录与声线实时试听路由。"""
from __future__ import annotations

import re

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from starlette.responses import FileResponse

from app.config import Settings, get_settings
from app.db import get_db
from app.models import CharacterRecord
from app.schemas import (
    VoiceCatalogItemResponse,
    VoiceCatalogResponse,
    VoicePreviewRequest,
    VoicePreviewResponse,
)
from app.services.tts_service import TTSService, list_voice_catalog

router = APIRouter(prefix="/voices", tags=["voices"])

_SAFE_WAV_RE = re.compile(r"^[A-Za-z0-9._-]{1,120}\.wav$")


@router.get("", response_model=VoiceCatalogResponse)
def list_voices(
    archetype: str | None = None,
    settings: Settings = Depends(get_settings),
) -> VoiceCatalogResponse:
    tts = TTSService(settings)
    summary = tts.status_summary()
    catalog = list_voice_catalog(archetype)
    return VoiceCatalogResponse(
        provider=summary["provider"],
        cloud_configured=summary["cloud_configured"],
        fallback_enabled=summary["fallback_enabled"],
        ready=summary["ready"],
        voices=[VoiceCatalogItemResponse(**item) for item in catalog],
    )


@router.post("/preview", response_model=VoicePreviewResponse)
def preview_voice(
    payload: VoicePreviewRequest,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> VoicePreviewResponse:
    ref_audio_uri: str | None = None
    if payload.character_id:
        record = db.get(CharacterRecord, payload.character_id)
        if record:
            ref_audio_uri = (
                record.continuity_state_json.get("core_profile", {})
                .get("voice_anchor", {})
                .get("ref_audio_uri")
            )

    tts = TTSService(settings)
    try:
        result = tts.synthesize_preview(
            text=payload.text,
            voice_id=payload.voice_id,
            emotion=payload.emotion,
            params=payload.params,
            provider_override=payload.provider,
            ref_audio_uri=ref_audio_uri,
        )
    except Exception as exc:
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail=str(exc)) from exc
    return VoicePreviewResponse(**result)


@router.get("/previews/{filename}")
def get_voice_preview_file(
    filename: str,
    settings: Settings = Depends(get_settings),
) -> FileResponse:
    if not _SAFE_WAV_RE.fullmatch(filename) or ".." in filename:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="试听音频不存在")
    base = (settings.assets_dir / "voice_previews").resolve()
    target = (base / filename).resolve()
    if not target.is_relative_to(base) or not target.is_file():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="试听音频不存在")
    return FileResponse(
        target,
        media_type="audio/wav",
        headers={"Cache-Control": "private, max-age=3600"},
    )
