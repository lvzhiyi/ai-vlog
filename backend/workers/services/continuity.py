"""Continuity Log 状态机、新建角色初始化与 ai-studio 分镜导出服务。"""
from __future__ import annotations

import copy
import datetime as dt
import re
from pathlib import Path
from typing import Any

from workers.schemas import CharacterCreateRequest
from workers.services.asset_library import resolve_character_asset_url_to_path

_TAG_PATTERN = re.compile(r"\[(breath|pause_short|chuckle|self_correct)\]\s*")
_STAGE_DIR_ZH_RE = re.compile(r"（\s*(?:画外音|旁白|voiceover|vo)[^）]*）\s*", re.IGNORECASE)
_STAGE_DIR_EN_RE = re.compile(r"\(\s*(?:画外音|旁白|voiceover|vo)[^)]*\)\s*", re.IGNORECASE)
_EMPTY_PARENS_RE = re.compile(r"(?:（\s*）|\(\s*\))\s*")


def clean_dialogue_for_tts(tagged_text: str) -> str:
    """移除口语呼吸控制标签、括号舞台提示与残余空括号，输出纯净 TTS 台词。"""
    text = tagged_text or ""
    text = _TAG_PATTERN.sub("", text)
    text = _STAGE_DIR_ZH_RE.sub("", text)
    text = _STAGE_DIR_EN_RE.sub("", text)
    text = _EMPTY_PARENS_RE.sub("", text)
    text = re.sub(r"\s{2,}", " ", text).strip()
    return text


def normalize_loop_status(raw_status: str | None) -> str | None:
    """将模型产出的多样状态值归一为 active / resolved / expired。"""
    if not raw_status:
        return None
    val = str(raw_status).strip().lower()
    if val.startswith("resolved") or val in {"done", "completed", "closed"}:
        return "resolved"
    if val.startswith("expired") or val in {"cancelled", "dropped"}:
        return "expired"
    if val.startswith("active") or val in {"open", "pending"}:
        return "active"
    return None


def match_expression_key(raw_emotion: str | None) -> str:
    """将镜头情绪标签映射到 4 张标准情感定妆照键（neutral/happy/annoyed/sad）。"""
    val = (raw_emotion or "").strip().lower()
    if not val:
        return "neutral"
    if any(k in val for k in ("complain", "annoy", "frustrat", "angry", "sarcastic")):
        return "annoyed"
    if any(k in val for k in ("sad", "tired", "low", "thoughtful", "down", "sigh")):
        return "sad"
    if any(k in val for k in ("happy", "amused", "funny", "joy", "excited", "warm", "heal")):
        return "happy"
    return "neutral"


def map_tts_emotion(raw_emotion: str | None) -> str:
    """将英文情绪标识容错映射为中文声线情绪提示词。"""
    val = (raw_emotion or "").strip().lower()
    if not val:
        return "自然松弛"
    if "warm" in val or "heal" in val or "gentle" in val:
        return "温柔治愈"
    if "amused" in val or "happy" in val or "funny" in val:
        return "轻松好笑带点调侃"
    if "complain" in val or "annoy" in val or "frustrat" in val:
        return "无奈吐槽"
    if "tired" in val or "thoughtful" in val or "low" in val or "calm" in val:
        return "疲惫但松弛地小声倾诉"
    return "自然松弛"


def apply_continuity_diff(
    state: dict[str, Any],
    director_output: dict[str, Any],
    next_weather: str | None = None,
    next_temperature_c: int | None = None,
    next_physical_mood: str | None = None,
) -> dict[str, Any]:
    """根据已确认的 `continuity_diff` 返回推进到次日的全新 Continuity Log。"""
    new_state = copy.deepcopy(state)
    day_idx = int(state["current_day_index"])
    curr_date_str = state["environment_state"]["current_date"]
    diff = director_output.get("continuity_diff") or {}

    # 1. 更新 7 天滑动窗口记忆 (recent_days)
    recent_days: list[dict[str, Any]] = list(new_state["episodic_memory"].get("recent_days") or [])
    worn_ids = list(
        dict.fromkeys(diff.get("worn_item_ids") or director_output.get("selected_outfit_ids") or [])
    )
    scene_ids = list(dict.fromkeys(diff.get("scene_ids") or []))

    recent_days.append(
        {
            "day_index": day_idx,
            "date": curr_date_str,
            "summary": diff.get("new_day_summary")
            or director_output.get("vlog_title")
            or f"第 {day_idx} 天日常记录",
            "worn_item_ids": worn_ids,
            "scene_ids": scene_ids,
            "mood_tag": diff.get("mood_tag") or "日常",
        }
    )
    new_state["episodic_memory"]["recent_days"] = recent_days[-7:]

    # 2. 更新衣橱与道具使用频次
    valid_item_ids = {item["item_id"] for item in new_state.get("wardrobe_and_inventory", [])}
    worn_set = set(worn_ids) & valid_item_ids
    for item in new_state.get("wardrobe_and_inventory", []):
        if item["item_id"] in worn_set:
            item["wear_count"] = int(item.get("wear_count", 0)) + 1
            item["last_worn_day"] = day_idx

    # 3. 更新宠物状态
    pet_updates = {
        u["pet_id"]: u["recent_status"]
        for u in (diff.get("pet_status_updates") or [])
        if u.get("pet_id") and u.get("recent_status")
    }
    for pet in new_state.get("pets", []):
        if pet["pet_id"] in pet_updates:
            pet["recent_status"] = pet_updates[pet["pet_id"]]

    # 4. 更新 open_loops（兼容 new_status 与 status 字段，并归一 resolved_in_hand 等状态）
    open_loops: list[dict[str, Any]] = list(new_state["episodic_memory"].get("open_loops") or [])
    loop_updates = {
        u["loop_id"]: u
        for u in (diff.get("open_loops_updates") or [])
        if u.get("loop_id")
    }
    for loop in open_loops:
        upd = loop_updates.get(loop["loop_id"])
        if upd:
            normalized = normalize_loop_status(upd.get("new_status") or upd.get("status"))
            if normalized in {"active", "resolved", "expired"}:
                loop["status"] = normalized
            if upd.get("note"):
                loop["context"] = f"{loop.get('context', '')} -> [Day {day_idx}] {upd['note']}".strip()

    existing_titles = {loop["title"] for loop in open_loops}
    for idx, new_loop in enumerate(diff.get("new_open_loops") or [], 1):
        title = (new_loop.get("title") or "").strip()
        if not title or title in existing_titles:
            continue
        open_loops.append(
            {
                "loop_id": new_loop.get("loop_id") or f"loop_d{day_idx}_{idx}",
                "title": title,
                "status": "active",
                "created_day": day_idx,
                "due_day_hint": new_loop.get("due_day_hint"),
                "context": new_loop.get("context") or "",
            }
        )
        existing_titles.add(title)

    active_loops = [loop for loop in open_loops if loop.get("status") == "active"]
    closed_loops = [loop for loop in open_loops if loop.get("status") != "active"][-5:]
    new_state["episodic_memory"]["open_loops"] = active_loops + closed_loops

    # 5. 推进到次日日期与环境状态
    curr_date = dt.date.fromisoformat(curr_date_str)
    next_date = curr_date + dt.timedelta(days=1)
    new_state["current_day_index"] = day_idx + 1
    new_state["last_updated_at"] = dt.datetime.now(dt.timezone.utc).isoformat()
    new_state["environment_state"]["current_date"] = next_date.isoformat()
    if next_weather is not None:
        new_state["environment_state"]["weather"] = next_weather
    if next_temperature_c is not None:
        new_state["environment_state"]["temperature_c"] = next_temperature_c
    if next_physical_mood is not None:
        new_state["environment_state"]["physical_mood"] = next_physical_mood

    return new_state


def export_to_ai_studio_storyboard(
    state: dict[str, Any],
    director_output: dict[str, Any],
    default_voice: str = "Vivian",
    assets_dir: Path | None = None,
    *,
    language: str = "zh",
) -> dict[str, Any]:
    """将 POV 分镜导出为兼容 ai-studio `studio/storyboard.py` 的渲染清单。"""
    char_id = _normalize_char_id(state["character_id"])
    core = state["core_profile"]
    selected_ids = director_output.get("selected_outfit_ids") or []
    outfit_tags = _collect_outfit_prompt_tags(state, selected_ids)
    outfit_refs = _collect_outfit_ref_paths(state, selected_ids, assets_dir)
    look_desc = core["visual_anchors"]["appearance_prompt_tag"]
    if outfit_tags:
        look_desc = f"{look_desc}; wearing {outfit_tags}"

    ref_uris = core["visual_anchors"].get("face_sheet_uris") or []
    expr_sheets = core["visual_anchors"].get("expression_sheets") or {}
    expression_refs: dict[str, str] = {}
    for key, item in expr_sheets.items():
        if isinstance(item, dict) and item.get("image_url"):
            resolved_expr = resolve_character_asset_url_to_path(assets_dir, item.get("image_url"))
            if resolved_expr is not None:
                expression_refs[key] = str(resolved_expr)

    char_entry: dict[str, Any] = {
        "name": core["name"],
        "look": look_desc,
    }
    if ref_uris:
        resolved_ref = resolve_character_asset_url_to_path(assets_dir, ref_uris[0])
        if resolved_ref is not None:
            char_entry["ref"] = str(resolved_ref)
        elif not str(ref_uris[0]).startswith(("oss://", "http://", "https://", "mock://")):
            char_entry["ref"] = ref_uris[0]
    if expression_refs:
        char_entry["expression_refs"] = expression_refs
    if outfit_refs:
        char_entry["outfit_refs"] = outfit_refs

    voice_anchor = core.get("voice_anchor") or {}
    voice_params = voice_anchor.get("params") or {}
    voice_provider = voice_anchor.get("provider") or "mock"
    ref_audio_path = resolve_character_asset_url_to_path(assets_dir, voice_anchor.get("ref_audio_uri"))

    scene_map = {
        s["scene_id"]: s["visual_prompt_tag"]
        for s in core["visual_anchors"].get("home_scenes", [])
    }

    shots_out: list[dict[str, Any]] = []
    for idx, shot in enumerate(director_output.get("shots") or [], 1):
        is_selfie = shot.get("shot_type") == "selfie_talking"
        raw_prompt = (shot.get("visual_generation_prompt") or "").strip()
        if is_selfie and f"{{{char_id}}}" not in raw_prompt:
            image_prompt = f"Smartphone front-camera 9:16 vertical selfie shot of {{{char_id}}}. {raw_prompt}"
        else:
            image_prompt = raw_prompt

        expr_key = match_expression_key(shot.get("tts_emotion"))
        shot_obj: dict[str, Any] = {
            "id": int(shot.get("shot_index") or idx),
            "image": image_prompt,
            "characters": [char_id] if is_selfie else [],
            "line": clean_dialogue_for_tts(shot.get("dialogue_with_tags") or ""),
            "voice": default_voice,
            "voice_provider": voice_provider,
            "voice_params": voice_params,
            "emotion": map_tts_emotion(shot.get("tts_emotion")),
            "expression_key": expr_key,
            "duration": float(shot.get("duration_sec") or 5.0),
            "motion": _build_pov_motion(char_id, shot),
        }
        if language == "en" and shot.get("subtitle_text"):
            shot_obj["subtitle_text"] = shot["subtitle_text"]
        if is_selfie and expr_key in expression_refs:
            shot_obj["expression_ref"] = expression_refs[expr_key]
        if ref_audio_path is not None:
            shot_obj["voice_ref_audio"] = str(ref_audio_path)
        scene_id = shot.get("scene_anchor_id")
        if scene_id in scene_map:
            shot_obj["scene_description"] = scene_map[scene_id]
        shots_out.append(shot_obj)

    day_idx = director_output.get("day_index") or state["current_day_index"]
    title = director_output.get("vlog_title") or f"第{day_idx}天日记"
    return {
        "title": f"day{day_idx:02d}_{title}",
        "defaults": {
            "voice": default_voice,
            "voice_provider": voice_provider,
            "voice_params": voice_params,
            **({"language": "en"} if language == "en" else {}),
        },
        "characters": {char_id: char_entry},
        "shots": shots_out,
    }


def build_initial_continuity_state(character_id: str, payload: CharacterCreateRequest) -> dict[str, Any]:
    """为 App 新建角色构造符合 continuity_log.schema.json 的初始连续性记忆。"""
    today = dt.date.today()
    month = today.month
    if month in {3, 4, 5}:
        season = "spring"
    elif month in {6, 7, 8}:
        season = "summer"
    elif month in {9, 10, 11}:
        season = "autumn"
    else:
        season = "winter"

    pets: list[dict[str, Any]] = []
    if payload.pet_name and payload.pet_name.strip():
        pets.append(
            {
                "pet_id": "pet_01",
                "name": payload.pet_name.strip(),
                "species": payload.pet_species,
                "breed": payload.pet_species,
                "visual_prompt_tag": payload.pet_visual_tag
                or f"一只粘人的{payload.pet_species}，毛发柔顺，喜欢趴在主人桌面或脚边",
                "ref_image_uri": "",
                "recent_status": f"{payload.pet_name.strip()}今天状态不错，正懒洋洋地晒太阳",
            }
        )

    return {
        "schema_version": "1.0.0",
        "character_id": character_id,
        "current_day_index": 1,
        "last_updated_at": dt.datetime.now(dt.timezone.utc).isoformat(),
        "core_profile": {
            "name": payload.name,
            "age_display": payload.age_display,
            "gender": payload.gender,
            "city": payload.city,
            "timezone": "Asia/Shanghai",
            "occupation": payload.occupation,
            "persona_archetype": payload.persona_archetype or "relaxed_sarcastic",
            "personality_axes": payload.personality_axes
            or {"extroversion": 48, "warmth": 68, "chill": 84, "humor": 78},
            "bio": (payload.bio or "").strip(),
            "personality_traits": payload.personality_traits,
            "speech_habits": {
                "pace": "natural",
                "catchphrases": payload.catchphrases,
                "tone_style": payload.tone_style,
            },
            "worldview_tags": payload.worldview_tags,
            "visual_anchors": {
                "face_sheet_uris": [],
                "expression_sheets": {},
                "appearance_prompt_tag": payload.appearance_prompt_tag,
                "home_scenes": [
                    {
                        "scene_id": "scene_desk_01",
                        "name": payload.initial_scene_name,
                        "visual_prompt_tag": payload.initial_scene_prompt,
                        "ref_image_uri": "",
                        "ambient_sfx_default": "room_tone_quiet_keyboard",
                    }
                ],
            },
            "voice_anchor": {
                "provider": payload.voice_provider or "fish_audio",
                "voice_id": payload.voice_id,
                "ref_audio_uri": "",
                "params": payload.voice_params
                or {
                    "speed": 1.0,
                    "pitch_semitones": 0.0,
                    "emotion_intensity": 0.65,
                    "breathiness": 0.5,
                    "room_reverb": 0.25,
                    "clone_ready": False,
                },
            },
        },
        "environment_state": {
            "current_date": today.isoformat(),
            "weather": payload.weather,
            "temperature_c": payload.temperature_c,
            "season": season,
            "physical_mood": "刚安顿好手机支架，准备记录今天的日常",
        },
        "pets": pets,
        "wardrobe_and_inventory": [
            {
                "item_id": "cloth_tee_cream",
                "category": "top",
                "name": "奶白色宽松纯棉长袖T恤",
                "season_fit": ["spring", "autumn", "all"],
                "visual_prompt_tag": "奶白色宽松做旧纯棉长袖T恤，自然微皱居家感",
                "ref_image_uri": "",
                "wear_count": 0,
                "last_worn_day": None,
                "acquired_day": 1,
                "origin_note": "开局初始高频居家服",
            },
            {
                "item_id": "cloth_cardigan_oat",
                "category": "outerwear",
                "name": "燕麦色针织开衫",
                "season_fit": ["autumn", "winter", "spring"],
                "visual_prompt_tag": "燕麦色粗针织宽松开衫，木质纽扣，居家松弛感",
                "ref_image_uri": "",
                "wear_count": 0,
                "last_worn_day": None,
                "acquired_day": 1,
                "origin_note": "开局初始保暖外套",
            },
            {
                "item_id": "prop_ceramic_mug",
                "category": "mug_or_prop",
                "name": "日常手作陶瓷杯",
                "season_fit": ["all"],
                "visual_prompt_tag": "米白色粗糙陶土手感马克杯，冒着热气",
                "ref_image_uri": "",
                "wear_count": 0,
                "last_worn_day": None,
                "acquired_day": 1,
                "origin_note": "开局自带桌面常驻道具",
            },
        ],
        "episodic_memory": {
            "recent_days": [],
            "open_loops": [
                {
                    "loop_id": "loop_first_vlog",
                    "title": "开始记录第一本连续生活日记",
                    "status": "active",
                    "created_day": 1,
                    "due_day_hint": 2,
                    "context": "第一天在房间里随手架起手机，想看看能坚持多少天",
                }
            ],
            "milestones": [
                {
                    "day_index": 1,
                    "event": f"{payload.name}在{payload.city}开启了第一篇 POV 日常日记。",
                }
            ],
        },
        "expression_preferences": {
            "liked_topics": ["生活碎碎念", "微小治愈时刻"],
            "avoid_topics": ["空洞说教鸡汤"],
            "realism_level": "raw_casual",
        },
    }


def _normalize_char_id(raw_id: str) -> str:
    cleaned = re.sub(r"[^A-Za-z0-9_-]", "_", raw_id)
    if not cleaned or not cleaned[0].isalpha():
        cleaned = f"char_{cleaned}"
    return cleaned


def _collect_outfit_prompt_tags(state: dict[str, Any], selected_ids: list[str]) -> str:
    inv = {item["item_id"]: item for item in state.get("wardrobe_and_inventory", [])}
    tags = [
        (inv[iid].get("visual_prompt_tag") or inv[iid].get("name") or "").strip()
        for iid in selected_ids
        if iid in inv and inv[iid].get("category") in {"top", "outerwear", "bottom", "full_outfit", "accessory"}
    ]
    return ", ".join(t for t in tags if t)


def _collect_outfit_ref_paths(
    state: dict[str, Any],
    selected_ids: list[str],
    assets_dir: Path | None,
) -> list[str]:
    if assets_dir is None:
        return []
    inv = {item["item_id"]: item for item in state.get("wardrobe_and_inventory", [])}
    paths: list[str] = []
    for iid in selected_ids:
        item = inv.get(iid)
        if not item:
            continue
        resolved = resolve_character_asset_url_to_path(assets_dir, item.get("ref_image_uri"))
        if resolved is not None:
            paths.append(str(resolved))
    return paths


def _build_pov_motion(char_id: str, shot: dict[str, Any]) -> str:
    if shot.get("shot_type") == "selfie_talking":
        return (
            f"{{{char_id}}} speaks naturally into the front phone camera, "
            "subtle handheld selfie shake, natural blinking and breathing, slight head tilt"
        )
    return (
        "First-person POV handheld smartphone camera movement, gentle natural micro-shake, "
        "subtle realistic ambient motion in frame"
    )
