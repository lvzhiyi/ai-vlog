"""ai-studio 参考人物库与服装库浏览路由（只读代理）。"""
from __future__ import annotations

from pathlib import Path
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Query
from starlette.responses import FileResponse

from app.config import Settings, get_settings
from app.services.asset_library import (
    CHAR_REF_CATEGORIES,
    MIME_BY_EXT,
    OUTFIT_CATEGORIES,
    get_library_thumbnail,
    list_library,
    resolve_library_file,
)

router = APIRouter(prefix="/assets", tags=["assets"])


def _char_refs_root(settings: Settings) -> Path:
    return Path(settings.ai_studio_engine_dir).expanduser() / "output" / "_character_refs"


def _outfits_root(settings: Settings) -> Path:
    return Path(settings.ai_studio_engine_dir).expanduser() / "output" / "_outfits"


@router.get("/character-refs")
def list_character_refs(
    category: str = "",
    q: str = "",
    offset: int = Query(default=0, ge=0),
    limit: int = Query(default=36, ge=1, le=100),
    settings: Settings = Depends(get_settings),
) -> dict[str, Any]:
    return list_library(
        root=_char_refs_root(settings),
        category_order=CHAR_REF_CATEGORIES,
        url_prefix=f"{settings.api_v1_prefix}/assets/character-refs/image",
        category=category,
        query=q,
        offset=offset,
        limit=limit,
        include_season=False,
    )


@router.get("/character-refs/image")
def get_character_ref_image(
    id: str = "",
    thumb: bool = False,
    settings: Settings = Depends(get_settings),
) -> FileResponse:
    root = _char_refs_root(settings)
    try:
        if thumb:
            path, media_type = get_library_thumbnail(
                root, settings.assets_dir / "thumbs" / "character_refs", id
            )
        else:
            path = resolve_library_file(root, id)
            media_type = MIME_BY_EXT.get(path.suffix.lower(), "image/png")
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    return FileResponse(
        path,
        media_type=media_type,
        headers={"Cache-Control": "private, max-age=86400"},
    )


@router.get("/outfits")
def list_outfits(
    category: str = "",
    q: str = "",
    offset: int = Query(default=0, ge=0),
    limit: int = Query(default=36, ge=1, le=100),
    settings: Settings = Depends(get_settings),
) -> dict[str, Any]:
    return list_library(
        root=_outfits_root(settings),
        category_order=OUTFIT_CATEGORIES,
        url_prefix=f"{settings.api_v1_prefix}/assets/outfits/image",
        category=category,
        query=q,
        offset=offset,
        limit=limit,
        include_season=True,
    )


@router.get("/outfits/image")
def get_outfit_image(
    id: str = "",
    thumb: bool = False,
    settings: Settings = Depends(get_settings),
) -> FileResponse:
    root = _outfits_root(settings)
    try:
        if thumb:
            path, media_type = get_library_thumbnail(
                root, settings.assets_dir / "thumbs" / "outfits", id
            )
        else:
            path = resolve_library_file(root, id)
            media_type = MIME_BY_EXT.get(path.suffix.lower(), "image/png")
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc)) from exc
    return FileResponse(
        path,
        media_type=media_type,
        headers={"Cache-Control": "private, max-age=86400"},
    )
