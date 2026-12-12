"""Domain adapters for persona generation, request normalization and character media."""
import base64
import datetime as dt
import json
import sys
import re
from pathlib import Path

from pydantic import ValidationError

from workers.config import get_settings
from workers.errors import WorkerError
from workers.services import storage
from workers.schemas import (
    AssetRefBindRequest, CharacterCreateRequest, CharacterProfilePatchRequest,
    ContinuityPatchRequest, ExpressionGenerateRequest, OutfitRefBindRequest,
    PersonaSuggestRequest, WardrobeCreateRequest,
)
from workers.services.asset_library import (
    MIME_BY_EXT, OUTFIT_SEASON_MAP, copy_library_asset_to_character,
    resolve_library_file, save_character_asset_bytes, save_character_audio_bytes,
)
from workers.services.continuity import build_initial_continuity_state
from workers.services.persona import list_archetypes, normalize_personality_axes, suggest_persona
from workers.services.tts_service import normalize_voice_params
from workers.services.weather import fetch_city_weather, season_for_month


def _copy_ref(settings, char_id, prefix, ref_id, library):
    root = Path(settings.ai_studio_engine_dir).expanduser() / "output" / library
    src = resolve_library_file(root, ref_id)
    return copy_library_asset_to_character(src, settings.assets_dir, char_id, prefix)[1]


def _asset_path(settings, char_id, filename):
    if re.fullmatch(r"[A-Za-z0-9_-]{1,64}", char_id) and re.fullmatch(r"[A-Za-z0-9._-]{1,120}", filename) and ".." not in filename:
        base = (settings.assets_dir / "characters" / char_id).resolve()
        path = (base / filename).resolve()
        if path.is_relative_to(base) and storage.fetch("assets", settings.assets_dir, path):
            return {"path": str(path), "mime": MIME_BY_EXT.get(path.suffix.lower(), "application/octet-stream")}
    raise WorkerError(404, "资产文件不存在")


def handle(operation, payload):
    settings = get_settings()
    body = payload.get("body")
    char_id = payload.get("id")
    if operation == "archetypes":
        return list_archetypes()
    if operation == "suggest":
        return suggest_persona(settings, PersonaSuggestRequest.model_validate(body).model_dump())
    if operation == "create":
        request = CharacterCreateRequest.model_validate(body)
        state = build_initial_continuity_state(char_id, request)
        avatar = None
        if request.avatar_ref_id:
            avatar = _copy_ref(settings, char_id, "avatar", request.avatar_ref_id, "_character_refs")
            state["core_profile"]["visual_anchors"]["face_sheet_uris"] = [avatar]
        if request.sync_weather and settings.weather_sync_enabled:
            try:
                weather, temp = fetch_city_weather(request.city, settings.weather_timeout_sec)
                state["environment_state"].update(weather=weather, temperature_c=temp)
            except Exception:
                pass
        return dict(name=request.name, city=request.city, avatar_url=avatar, voice_id=request.voice_id, continuity_state_json=state)
    if operation == "profile":
        patch = CharacterProfilePatchRequest.model_validate(body).model_dump(exclude_none=True)
        core = payload["core"]
        if "personality_axes" in patch:
            patch["personality_axes"] = normalize_personality_axes(patch["personality_axes"], patch.get("persona_archetype", core.get("persona_archetype")))
        if "voice_params" in patch:
            previous = core.get("voice_anchor", {}).get("params") or {}
            patch["voice_params"] = normalize_voice_params({**previous, **patch["voice_params"]})
        return patch
    if operation == "continuity":
        return ContinuityPatchRequest.model_validate(body).model_dump(exclude_none=True)
    if operation == "wardrobe":
        patch = WardrobeCreateRequest.model_validate(body)
        ref_id = patch.outfit_ref_id
        url = _copy_ref(settings, char_id, payload["prefix"], ref_id, "_outfits") if ref_id else ""
        return dict(name=patch.name.strip(), category=patch.category,
                    visual_prompt_tag=(patch.visual_prompt_tag or patch.name).strip(),
                    season_fit=patch.season_fit or OUTFIT_SEASON_MAP.get((ref_id or "").split("/")[0], ["all"]),
                    origin_note=patch.origin_note.strip() or "从衣橱库新添置", ref_image_uri=url)
    if operation == "asset_path":
        return _asset_path(settings, char_id, payload["filename"])
    if operation == "upload":
        prefix = payload["prefix"]
        if payload.get("bind"):
            try:
                if prefix == "avatar":
                    ref_id = AssetRefBindRequest.model_validate(body).ref_id
                    return _copy_ref(settings, char_id, prefix, ref_id, "_character_refs")
                ref_id = OutfitRefBindRequest.model_validate(body).outfit_ref_id
                return _copy_ref(settings, char_id, prefix, ref_id, "_outfits")
            except ValidationError as exc:
                raise WorkerError(400, str(exc)) from exc
        raw = base64.b64decode(payload["base64"])
        save = save_character_audio_bytes if prefix == "voice_ref" else save_character_asset_bytes
        return save(settings.assets_dir, char_id, prefix, raw, payload["mime"])[1]
    if operation == "voice_params":
        return normalize_voice_params({**(payload.get("params") or {}), "clone_ready": True})
    if operation == "weather":
        if not settings.weather_sync_enabled:
            raise ValueError("实时天气同步未启用")
        try:
            weather, temperature = fetch_city_weather(payload["city"], settings.weather_timeout_sec)
        except Exception as exc:
            raise WorkerError(502, str(exc)) from exc
        return dict(weather=weather, temperature_c=temperature, season=season_for_month(dt.date.today().month))
    if operation == "expression_request":
        from workers.services.expression_media import EXPRESSION_ORDER
        request = ExpressionGenerateRequest.model_validate({} if body is None else body)
        return dict(emotions=request.emotions or list(EXPRESSION_ORDER), backend=request.backend or settings.render_backend)
    if operation == "render_expressions":
        return _render_expressions(settings, char_id, payload)
    raise ValueError(f"Unknown character operation: {operation}")


def _render_expressions(settings, char_id, payload):
    from workers.services.expression_media import render_expression_sheets

    def progress(percent, message):
        event = json.dumps({"progress": percent, "message": message}, ensure_ascii=False)
        print("@@progress " + event, file=sys.stderr, flush=True)

    return render_expression_sheets(
        settings, payload["job_id"], char_id, payload["state"], payload["emotions"],
        payload["backend"], progress,
    )
