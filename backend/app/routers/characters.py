"""角色孵化室与 Continuity Log 管理路由（含参考图/服装资产绑定与城市实时天气同步）。"""
from __future__ import annotations

import copy
import datetime as dt
import re
import uuid
from pathlib import Path

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, Request, status
from sqlalchemy import select
from sqlalchemy.orm import Session
from starlette.responses import FileResponse

from app.config import Settings, get_settings
from app.db import get_db
from app.models import CharacterAssetJobRecord, CharacterRecord
from app.schemas import (
    AssetRefBindRequest,
    CharacterAssetJobResponse,
    CharacterCreateRequest,
    CharacterDetailResponse,
    CharacterProfilePatchRequest,
    CharacterSummaryResponse,
    ContinuityPatchRequest,
    ExpressionGenerateRequest,
    OutfitRefBindRequest,
    PersonaArchetypeResponse,
    PersonaSuggestRequest,
    PersonaSuggestResponse,
    WardrobeCreateRequest,
)
from app.services.asset_library import (
    MAX_AUDIO_UPLOAD_BYTES,
    MAX_UPLOAD_BYTES,
    MIME_BY_EXT,
    OUTFIT_SEASON_MAP,
    copy_library_asset_to_character,
    resolve_library_file,
    save_character_asset_bytes,
    save_character_audio_bytes,
)
from app.services.continuity import build_initial_continuity_state, normalize_loop_status
from app.services.expressions import EXPRESSION_ORDER, execute_expressions_job
from app.services.persona import (
    list_archetypes,
    normalize_personality_axes,
    suggest_persona,
)
from app.services.tts_service import normalize_voice_params
from app.services.weather import fetch_city_weather, season_for_month

router = APIRouter(prefix="/characters", tags=["characters"])

_SAFE_ASSET_FILENAME_RE = re.compile(r"^[A-Za-z0-9._-]{1,120}$")


def _char_refs_root(settings: Settings) -> Path:
    return Path(settings.ai_studio_engine_dir).expanduser() / "output" / "_character_refs"


def _outfits_root(settings: Settings) -> Path:
    return Path(settings.ai_studio_engine_dir).expanduser() / "output" / "_outfits"


async def _read_image_upload(request: Request) -> tuple[bytes, str]:
    content_type = (request.headers.get("content-type") or "").split(";", 1)[0].strip().lower()
    buf = bytearray()
    async for chunk in request.stream():
        if len(buf) + len(chunk) > MAX_UPLOAD_BYTES:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="请上传不超过 5 MB 的图片")
        buf.extend(chunk)
    return bytes(buf), content_type


def serialize_character_summary(record: CharacterRecord) -> CharacterSummaryResponse:
    state = record.continuity_state_json
    env = state.get("environment_state", {})
    loops = state.get("episodic_memory", {}).get("open_loops", [])
    active_loops = sum(1 for loop in loops if loop.get("status") == "active")
    return CharacterSummaryResponse(
        id=record.id,
        name=record.name,
        city=record.city,
        avatar_url=record.avatar_url,
        voice_id=record.voice_id,
        diary_version=record.diary_version,
        current_day_index=int(state.get("current_day_index", 1)),
        current_date=str(env.get("current_date", "")),
        weather=str(env.get("weather", "")),
        temperature_c=int(env.get("temperature_c", 20)),
        pet_count=len(state.get("pets", [])),
        wardrobe_count=len(state.get("wardrobe_and_inventory", [])),
        active_loop_count=active_loops,
    )


def serialize_character_detail(record: CharacterRecord) -> CharacterDetailResponse:
    return CharacterDetailResponse(
        id=record.id,
        name=record.name,
        city=record.city,
        avatar_url=record.avatar_url,
        voice_id=record.voice_id,
        diary_version=record.diary_version,
        continuity_state=record.continuity_state_json,
        created_at=record.created_at,
        updated_at=record.updated_at,
    )


def serialize_asset_job(job: CharacterAssetJobRecord) -> CharacterAssetJobResponse:
    return CharacterAssetJobResponse(
        id=job.id,
        character_id=job.character_id,
        job_type=job.job_type,
        target_keys=job.target_keys_json,
        backend=job.backend,
        status=job.status,
        progress=job.progress,
        stage_message=job.stage_message,
        result=job.result_json,
        error_message=job.error_message,
        created_at=job.created_at,
        updated_at=job.updated_at,
    )


async def _read_audio_upload(request: Request) -> tuple[bytes, str]:
    content_type = (request.headers.get("content-type") or "").split(";", 1)[0].strip().lower()
    buf = bytearray()
    async for chunk in request.stream():
        if len(buf) + len(chunk) > MAX_AUDIO_UPLOAD_BYTES:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="请上传不超过 15 MB 的声音样本")
        buf.extend(chunk)
    return bytes(buf), content_type


@router.get("/archetypes", response_model=list[PersonaArchetypeResponse])
def get_persona_archetypes() -> list[PersonaArchetypeResponse]:
    return [PersonaArchetypeResponse(**item) for item in list_archetypes()]


@router.post("/persona-suggest", response_model=PersonaSuggestResponse)
def suggest_character_persona(
    payload: PersonaSuggestRequest,
    settings: Settings = Depends(get_settings),
) -> PersonaSuggestResponse:
    result = suggest_persona(settings, payload.model_dump())
    return PersonaSuggestResponse(**result)


@router.get("", response_model=list[CharacterSummaryResponse])
def list_characters(db: Session = Depends(get_db)) -> list[CharacterSummaryResponse]:
    rows = db.scalars(select(CharacterRecord).order_by(CharacterRecord.created_at.asc())).all()
    return [serialize_character_summary(row) for row in rows]


@router.post("", response_model=CharacterDetailResponse, status_code=status.HTTP_201_CREATED)
def create_character(
    payload: CharacterCreateRequest,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterDetailResponse:
    char_id = f"char_{uuid.uuid4().hex[:10]}"
    continuity_state = build_initial_continuity_state(char_id, payload)
    avatar_url: str | None = None

    if payload.avatar_ref_id:
        try:
            src = resolve_library_file(_char_refs_root(settings), payload.avatar_ref_id)
            _, avatar_url = copy_library_asset_to_character(
                src, settings.assets_dir, char_id, prefix="avatar"
            )
        except ValueError as exc:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc
        continuity_state["core_profile"]["visual_anchors"]["face_sheet_uris"] = [avatar_url]

    if payload.sync_weather and settings.weather_sync_enabled:
        try:
            weather_zh, temp_c = fetch_city_weather(
                payload.city, timeout_sec=settings.weather_timeout_sec
            )
            continuity_state["environment_state"]["weather"] = weather_zh
            continuity_state["environment_state"]["temperature_c"] = temp_c
        except Exception:
            pass

    record = CharacterRecord(
        id=char_id,
        name=payload.name,
        city=payload.city,
        avatar_url=avatar_url,
        voice_id=payload.voice_id,
        diary_version=1,
        continuity_state_json=continuity_state,
    )
    db.add(record)
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.get("/{character_id}", response_model=CharacterDetailResponse)
def get_character(character_id: str, db: Session = Depends(get_db)) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")
    return serialize_character_detail(record)


@router.get("/{character_id}/assets/{filename}")
def get_character_asset(
    character_id: str,
    filename: str,
    settings: Settings = Depends(get_settings),
) -> FileResponse:
    if (
        not _SAFE_ASSET_FILENAME_RE.fullmatch(filename)
        or ".." in filename
        or not re.fullmatch(r"^[A-Za-z0-9_-]{1,64}$", character_id)
    ):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="资产文件不存在")
    base = (settings.assets_dir / "characters" / character_id).resolve()
    target = (base / filename).resolve()
    if not target.is_relative_to(base) or not target.is_file():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="资产文件不存在")
    media_type = MIME_BY_EXT.get(target.suffix.lower(), "application/octet-stream")
    return FileResponse(
        target,
        media_type=media_type,
        headers={"Cache-Control": "private, max-age=86400"},
    )


@router.put("/{character_id}/avatar", response_model=CharacterDetailResponse)
async def update_character_avatar(
    character_id: str,
    request: Request,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    content_type = (request.headers.get("content-type") or "").split(";", 1)[0].strip().lower()
    if content_type == "application/json":
        try:
            body = await request.json()
            parsed = AssetRefBindRequest.model_validate(body)
            src = resolve_library_file(_char_refs_root(settings), parsed.ref_id)
            _, asset_url = copy_library_asset_to_character(
                src, settings.assets_dir, character_id, prefix="avatar"
            )
        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc
    else:
        raw, mime = await _read_image_upload(request)
        try:
            _, asset_url = save_character_asset_bytes(
                settings.assets_dir, character_id, "avatar", raw, mime
            )
        except ValueError as exc:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    state = copy.deepcopy(record.continuity_state_json)
    anchors = state.setdefault("core_profile", {}).setdefault("visual_anchors", {})
    existing = [u for u in (anchors.get("face_sheet_uris") or []) if u and u != asset_url]
    anchors["face_sheet_uris"] = [asset_url, *existing]

    record.avatar_url = asset_url
    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.put("/{character_id}/scenes/{scene_id}/image", response_model=CharacterDetailResponse)
async def upload_scene_image(
    character_id: str,
    scene_id: str,
    request: Request,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    state = copy.deepcopy(record.continuity_state_json)
    scenes = state.setdefault("core_profile", {}).setdefault("visual_anchors", {}).setdefault("home_scenes", [])
    target_scene = next((s for s in scenes if s.get("scene_id") == scene_id), None)
    if target_scene is None and scene_id == "room_main":
        if scenes:
            target_scene = scenes[0]
        else:
            target_scene = {
                "scene_id": "scene_desk_01",
                "name": "常驻房间",
                "visual_prompt_tag": "cozy natural daylight apartment desk",
                "ref_image_uri": "",
                "ambient_sfx_default": "room_tone_quiet_keyboard",
            }
            scenes.append(target_scene)
    if target_scene is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="常驻场景不存在")

    effective_scene_id = str(target_scene.get("scene_id") or scene_id)
    raw, mime = await _read_image_upload(request)
    try:
        _, asset_url = save_character_asset_bytes(
            settings.assets_dir, character_id, f"scene_{effective_scene_id}", raw, mime
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    target_scene["ref_image_uri"] = asset_url
    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.put("/{character_id}/pet/image", response_model=CharacterDetailResponse)
async def upload_pet_image(
    character_id: str,
    request: Request,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    raw, mime = await _read_image_upload(request)
    try:
        _, asset_url = save_character_asset_bytes(
            settings.assets_dir, character_id, "pet_01", raw, mime
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    state = copy.deepcopy(record.continuity_state_json)
    pets = state.setdefault("pets", [])
    if not pets:
        pets.append(
            {
                "pet_id": "pet_01",
                "name": "麻薯",
                "species": "猫",
                "breed": "银渐层",
                "visual_prompt_tag": "一只粘人的银渐层猫咪，毛发柔顺，喜欢趴在主人桌面或脚边",
                "ref_image_uri": asset_url,
                "recent_status": "麻薯今天状态不错，正懒洋洋地晒太阳",
            }
        )
    else:
        pets[0]["ref_image_uri"] = asset_url

    state["last_updated_at"] = dt.datetime.now(dt.timezone.utc).isoformat()
    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.post(
    "/{character_id}/wardrobe",
    response_model=CharacterDetailResponse,
    status_code=status.HTTP_201_CREATED,
)
def add_wardrobe_item(
    character_id: str,
    payload: WardrobeCreateRequest,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    item_id = f"item_{uuid.uuid4().hex[:8]}"
    ref_image_uri = ""
    inferred_season: list[str] | None = None

    if payload.outfit_ref_id:
        try:
            src = resolve_library_file(_outfits_root(settings), payload.outfit_ref_id)
            _, ref_image_uri = copy_library_asset_to_character(
                src, settings.assets_dir, character_id, prefix=f"wardrobe_{item_id}"
            )
            cat_name = payload.outfit_ref_id.split("/", 1)[0]
            inferred_season = OUTFIT_SEASON_MAP.get(cat_name, ["all"])
        except ValueError as exc:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    state = copy.deepcopy(record.continuity_state_json)
    inv = state.setdefault("wardrobe_and_inventory", [])
    inv.append(
        {
            "item_id": item_id,
            "category": payload.category,
            "name": payload.name.strip(),
            "season_fit": payload.season_fit or inferred_season or ["all"],
            "visual_prompt_tag": (payload.visual_prompt_tag or payload.name).strip(),
            "ref_image_uri": ref_image_uri,
            "wear_count": 0,
            "last_worn_day": None,
            "acquired_day": int(state.get("current_day_index", 1)),
            "origin_note": payload.origin_note.strip() or "从衣橱库新添置",
        }
    )

    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.put("/{character_id}/wardrobe/{item_id}/image", response_model=CharacterDetailResponse)
async def update_wardrobe_item_image(
    character_id: str,
    item_id: str,
    request: Request,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    state = copy.deepcopy(record.continuity_state_json)
    inv = state.setdefault("wardrobe_and_inventory", [])
    target = next((item for item in inv if item.get("item_id") == item_id), None)
    if target is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="衣橱单品不存在")

    content_type = (request.headers.get("content-type") or "").split(";", 1)[0].strip().lower()
    if content_type == "application/json":
        try:
            body = await request.json()
            parsed = OutfitRefBindRequest.model_validate(body)
            src = resolve_library_file(_outfits_root(settings), parsed.outfit_ref_id)
            _, asset_url = copy_library_asset_to_character(
                src, settings.assets_dir, character_id, prefix=f"wardrobe_{item_id}"
            )
        except HTTPException:
            raise
        except Exception as exc:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc
    else:
        raw, mime = await _read_image_upload(request)
        try:
            _, asset_url = save_character_asset_bytes(
                settings.assets_dir, character_id, f"wardrobe_{item_id}", raw, mime
            )
        except ValueError as exc:
            raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    target["ref_image_uri"] = asset_url
    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.delete("/{character_id}/wardrobe/{item_id}", response_model=CharacterDetailResponse)
def delete_wardrobe_item(
    character_id: str,
    item_id: str,
    db: Session = Depends(get_db),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    state = copy.deepcopy(record.continuity_state_json)
    inv = state.get("wardrobe_and_inventory", [])
    filtered = [item for item in inv if item.get("item_id") != item_id]
    if len(filtered) == len(inv):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="衣橱单品不存在")

    state["wardrobe_and_inventory"] = filtered
    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.post("/{character_id}/weather/sync", response_model=CharacterDetailResponse)
def sync_character_weather(
    character_id: str,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")
    if not settings.weather_sync_enabled:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="实时天气同步未启用")

    try:
        weather_zh, temp_c = fetch_city_weather(
            record.city, timeout_sec=settings.weather_timeout_sec
        )
    except Exception as exc:
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail=str(exc)) from exc

    state = copy.deepcopy(record.continuity_state_json)
    env = state.setdefault("environment_state", {})
    env["weather"] = weather_zh
    env["temperature_c"] = temp_c
    env["season"] = season_for_month(dt.date.today().month)

    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.patch("/{character_id}/continuity", response_model=CharacterDetailResponse)
def patch_continuity_state(
    character_id: str,
    payload: ContinuityPatchRequest,
    db: Session = Depends(get_db),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    state = copy.deepcopy(record.continuity_state_json)
    env = state.setdefault("environment_state", {})
    if payload.weather is not None:
        env["weather"] = payload.weather
    if payload.temperature_c is not None:
        env["temperature_c"] = payload.temperature_c
    if payload.physical_mood is not None:
        env["physical_mood"] = payload.physical_mood

    if payload.pet_status_updates:
        upd_map = {
            u["pet_id"]: u["recent_status"]
            for u in payload.pet_status_updates
            if u.get("pet_id") and u.get("recent_status")
        }
        for pet in state.get("pets", []):
            if pet["pet_id"] in upd_map:
                pet["recent_status"] = upd_map[pet["pet_id"]]

    if payload.wardrobe_additions:
        inv = state.setdefault("wardrobe_and_inventory", [])
        existing_ids = {i["item_id"] for i in inv}
        for item in payload.wardrobe_additions:
            item_id = item.get("item_id") or f"item_{uuid.uuid4().hex[:6]}"
            if item_id in existing_ids:
                continue
            inv.append(
                {
                    "item_id": item_id,
                    "category": item.get("category", "top"),
                    "name": item.get("name", "新单品"),
                    "season_fit": item.get("season_fit", ["all"]),
                    "visual_prompt_tag": item.get("visual_prompt_tag", item.get("name", "新单品")),
                    "ref_image_uri": item.get("ref_image_uri", ""),
                    "wear_count": int(item.get("wear_count", 0)),
                    "last_worn_day": item.get("last_worn_day"),
                    "acquired_day": int(state.get("current_day_index", 1)),
                    "origin_note": item.get("origin_note", "用户手动添置"),
                }
            )
            existing_ids.add(item_id)

    if payload.open_loops_updates:
        loop_map = {u["loop_id"]: u for u in payload.open_loops_updates if u.get("loop_id")}
        for loop in state.get("episodic_memory", {}).get("open_loops", []):
            upd = loop_map.get(loop["loop_id"])
            if upd:
                norm = normalize_loop_status(upd.get("new_status") or upd.get("status"))
                if norm:
                    loop["status"] = norm
                if upd.get("note"):
                    loop["context"] = f"{loop.get('context', '')} -> {upd['note']}".strip()

    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.patch("/{character_id}/profile", response_model=CharacterDetailResponse)
def update_character_profile(
    character_id: str,
    payload: CharacterProfilePatchRequest,
    db: Session = Depends(get_db),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    state = copy.deepcopy(record.continuity_state_json)
    core = state.setdefault("core_profile", {})
    habits = core.setdefault("speech_habits", {})
    anchors = core.setdefault("visual_anchors", {})
    voice_anchor = core.setdefault("voice_anchor", {})

    if payload.age_display is not None:
        core["age_display"] = payload.age_display.strip() or core.get("age_display", "24岁")
    if payload.gender is not None:
        core["gender"] = payload.gender
    if payload.city is not None and payload.city.strip():
        city = payload.city.strip()
        core["city"] = city
        record.city = city
    if payload.occupation is not None and payload.occupation.strip():
        core["occupation"] = payload.occupation.strip()
    if payload.persona_archetype is not None:
        core["persona_archetype"] = payload.persona_archetype
    if payload.personality_axes is not None:
        core["personality_axes"] = normalize_personality_axes(
            payload.personality_axes,
            core.get("persona_archetype"),
        )
    if payload.bio is not None:
        core["bio"] = payload.bio.strip()
    if payload.personality_traits is not None:
        core["personality_traits"] = [t.strip() for t in payload.personality_traits if t.strip()]
    if payload.catchphrases is not None:
        habits["catchphrases"] = [c.strip() for c in payload.catchphrases if c.strip()]
    if payload.tone_style is not None:
        habits["tone_style"] = payload.tone_style.strip()
    if payload.worldview_tags is not None:
        core["worldview_tags"] = [w.strip() for w in payload.worldview_tags if w.strip()]
    if payload.appearance_prompt_tag is not None:
        anchors["appearance_prompt_tag"] = payload.appearance_prompt_tag.strip()

    if payload.has_pet is False:
        state["pets"] = []
    elif payload.has_pet is True or payload.pet_name is not None or payload.pet_species is not None:
        pets = state.setdefault("pets", [])
        pet_name = (payload.pet_name or "").strip()
        pet_species = (payload.pet_species or "").strip()
        if not pets:
            resolved_name = pet_name or "麻薯"
            resolved_species = pet_species or "银渐层"
            pets.append(
                {
                    "pet_id": "pet_01",
                    "name": resolved_name,
                    "species": resolved_species,
                    "breed": resolved_species,
                    "visual_prompt_tag": f"一只粘人的{resolved_species}，毛发柔顺，喜欢趴在主人桌面或脚边",
                    "ref_image_uri": "",
                    "recent_status": f"{resolved_name}今天状态不错，正懒洋洋地晒太阳",
                }
            )
        else:
            if pet_name:
                pets[0]["name"] = pet_name
            if pet_species:
                pets[0]["species"] = pet_species
                pets[0]["breed"] = pet_species

    if payload.voice_id is not None and payload.voice_id.strip():
        voice_id = payload.voice_id.strip()
        voice_anchor["voice_id"] = voice_id
        record.voice_id = voice_id
    if payload.voice_provider is not None and payload.voice_provider.strip():
        voice_anchor["provider"] = payload.voice_provider.strip()
    if payload.voice_params is not None:
        merged_params = dict(voice_anchor.get("params") or {})
        merged_params.update(payload.voice_params)
        voice_anchor["params"] = normalize_voice_params(merged_params)

    state["last_updated_at"] = dt.datetime.now(dt.timezone.utc).isoformat()
    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)


@router.post(
    "/{character_id}/expressions/generate",
    response_model=CharacterAssetJobResponse,
    status_code=status.HTTP_202_ACCEPTED,
)
def trigger_expressions_generation(
    character_id: str,
    request: Request,
    background_tasks: BackgroundTasks,
    payload: ExpressionGenerateRequest | None = None,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterAssetJobResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    targets = list(payload.emotions) if payload and payload.emotions else list(EXPRESSION_ORDER)
    backend_name = (payload.backend if payload and payload.backend else settings.render_backend)
    job = CharacterAssetJobRecord(
        character_id=character_id,
        job_type="expressions",
        target_keys_json=targets,
        backend=backend_name,
        status="queued",
        progress=5,
        stage_message="已加入情感定妆照生成队列…",
        result_json={},
    )
    db.add(job)
    db.commit()
    db.refresh(job)

    session_factory = request.app.state.session_factory
    background_tasks.add_task(
        execute_expressions_job,
        job.id,
        character_id,
        targets,
        backend_name,
        settings,
        session_factory,
    )
    return serialize_asset_job(job)


@router.get("/{character_id}/asset-jobs", response_model=list[CharacterAssetJobResponse])
def list_character_asset_jobs(
    character_id: str,
    db: Session = Depends(get_db),
) -> list[CharacterAssetJobResponse]:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")
    rows = db.scalars(
        select(CharacterAssetJobRecord)
        .where(CharacterAssetJobRecord.character_id == character_id)
        .order_by(CharacterAssetJobRecord.created_at.desc())
        .limit(20)
    ).all()
    return [serialize_asset_job(row) for row in rows]


@router.get("/{character_id}/asset-jobs/{job_id}", response_model=CharacterAssetJobResponse)
def get_character_asset_job(
    character_id: str,
    job_id: str,
    db: Session = Depends(get_db),
) -> CharacterAssetJobResponse:
    job = db.get(CharacterAssetJobRecord, job_id)
    if not job or job.character_id != character_id:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="资产生成任务不存在")
    return serialize_asset_job(job)


@router.put("/{character_id}/voice-ref", response_model=CharacterDetailResponse)
async def upload_character_voice_ref(
    character_id: str,
    request: Request,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> CharacterDetailResponse:
    record = db.get(CharacterRecord, character_id)
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    raw, mime = await _read_audio_upload(request)
    try:
        _, audio_url = save_character_audio_bytes(
            settings.assets_dir, character_id, "voice_ref", raw, mime
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc)) from exc

    state = copy.deepcopy(record.continuity_state_json)
    voice_anchor = state.setdefault("core_profile", {}).setdefault("voice_anchor", {})
    voice_anchor["ref_audio_uri"] = audio_url
    params = dict(voice_anchor.get("params") or {})
    params["clone_ready"] = True
    voice_anchor["params"] = normalize_voice_params(params)

    state["last_updated_at"] = dt.datetime.now(dt.timezone.utc).isoformat()
    record.continuity_state_json = state
    record.diary_version += 1
    db.commit()
    db.refresh(record)
    return serialize_character_detail(record)
