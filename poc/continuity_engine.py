"""Continuity Log 状态机与 ai-studio 分镜导出器。

负责：
1. 读取与深拷贝当前 Continuity Log 状态；
2. 校验并确定性应用 LLM 输出的 `continuity_diff`（滑动窗口、衣橱磨损次数、宠物状态、Open Loops 生命周期）；
3. 将 POV 分镜 JSON 导出为兼容 `/Users/lv/work/AI/ai-studio/engine/studio/storyboard.py` 的分镜文件。
"""
from __future__ import annotations

import copy
import datetime as dt
import re
from typing import Any

_TAG_PATTERN = re.compile(r"\[(breath|pause_short|chuckle|self_correct)\]\s*")


def clean_dialogue_for_tts(tagged_text: str) -> str:
    """移除口语呼吸控制标记，生成适合当前 Qwen3-TTS 的纯净中文台词。"""
    text = _TAG_PATTERN.sub("", tagged_text or "").strip()
    return re.sub(r"\s{2,}", " ", text)


def apply_continuity_diff(
    state: dict[str, Any],
    director_output: dict[str, Any],
    next_weather: str | None = None,
    next_temperature_c: int | None = None,
    next_physical_mood: str | None = None,
) -> dict[str, Any]:
    """根据当日编剧输出的 `continuity_diff` 返回推进到次日的全新状态字典。"""
    new_state = copy.deepcopy(state)
    day_idx = int(state["current_day_index"])
    curr_date_str = state["environment_state"]["current_date"]
    diff = director_output.get("continuity_diff") or {}

    # 1. 更新 7 天滑动窗口记忆 (recent_days)
    recent_days: list[dict[str, Any]] = list(new_state["episodic_memory"].get("recent_days") or [])
    worn_ids = list(dict.fromkeys(diff.get("worn_item_ids") or director_output.get("selected_outfit_ids") or []))
    scene_ids = list(dict.fromkeys(diff.get("scene_ids") or []))

    recent_days.append(
        {
            "day_index": day_idx,
            "date": curr_date_str,
            "summary": diff.get("new_day_summary") or director_output.get("vlog_title") or f"第 {day_idx} 天日常记录",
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

    # 4. 更新 open_loops（先更新旧线索状态，再追加新埋下的悬念）
    open_loops: list[dict[str, Any]] = list(new_state["episodic_memory"].get("open_loops") or [])
    loop_updates = {
        u["loop_id"]: u
        for u in (diff.get("open_loops_updates") or [])
        if u.get("loop_id")
    }
    for loop in open_loops:
        upd = loop_updates.get(loop["loop_id"])
        if upd:
            if upd.get("new_status") in {"active", "resolved", "expired"}:
                loop["status"] = upd["new_status"]
            if upd.get("note"):
                loop["context"] = f"{loop.get('context', '')} -> [Day {day_idx}] {upd['note']}".strip()

    existing_titles = {l["title"] for l in open_loops}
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

    # 只保留 active 线索 + 最近完结的 5 条，控制上下文长度
    active_loops = [l for l in open_loops if l.get("status") == "active"]
    closed_loops = [l for l in open_loops if l.get("status") != "active"][-5:]
    new_state["episodic_memory"]["open_loops"] = active_loops + closed_loops

    # 5. 推进到次日日期与环境状态
    curr_date = dt.date.fromisoformat(curr_date_str)
    next_date = curr_date + dt.timedelta(days=1)
    new_state["current_day_index"] = day_idx + 1
    new_state["last_updated_at"] = f"{curr_date_str}T23:00:00+08:00"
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
) -> dict[str, Any]:
    """将编剧输出的 POV 分镜转换为 ai-studio `studio/storyboard.py` 兼容格式。"""
    char_id = _normalize_char_id(state["character_id"])
    core = state["core_profile"]
    outfit_tags = _collect_outfit_prompt_tags(state, director_output.get("selected_outfit_ids") or [])
    look_desc = core["visual_anchors"]["appearance_prompt_tag"]
    if outfit_tags:
        look_desc = f"{look_desc}; wearing {outfit_tags}"

    ref_uris = core["visual_anchors"].get("face_sheet_uris") or []
    char_entry: dict[str, Any] = {
        "name": core["name"],
        "look": look_desc,
    }
    # 本地若已换成实际文件路径，可以直接被 ai-studio 读取
    if ref_uris and not str(ref_uris[0]).startswith("oss://"):
        char_entry["ref"] = ref_uris[0]

    scene_map = {
        s["scene_id"]: s["visual_prompt_tag"]
        for s in core["visual_anchors"].get("home_scenes", [])
    }

    emotion_map = {
        "tired_relaxed": "疲惫但松弛地小声倾诉",
        "amused": "轻松好笑带点调侃",
        "complaining": "无奈吐槽",
        "warm": "温柔治愈",
    }

    shots_out: list[dict[str, Any]] = []
    for idx, shot in enumerate(director_output.get("shots") or [], 1):
        is_selfie = shot.get("shot_type") == "selfie_talking"
        raw_prompt = (shot.get("visual_generation_prompt") or "").strip()
        if is_selfie and f"{{{char_id}}}" not in raw_prompt:
            image_prompt = f"Smartphone front-camera 9:16 vertical selfie shot of {{{char_id}}}. {raw_prompt}"
        else:
            image_prompt = raw_prompt

        shot_obj: dict[str, Any] = {
            "id": int(shot.get("shot_index") or idx),
            "image": image_prompt,
            "characters": [char_id] if is_selfie else [],
            "line": clean_dialogue_for_tts(shot.get("dialogue_with_tags") or ""),
            "voice": default_voice,
            "emotion": emotion_map.get(shot.get("tts_emotion", ""), "自然松弛"),
            "duration": float(shot.get("duration_sec") or 5.0),
            "motion": _build_pov_motion(char_id, shot),
        }
        scene_id = shot.get("scene_anchor_id")
        if scene_id in scene_map:
            shot_obj["scene_description"] = scene_map[scene_id]
        shots_out.append(shot_obj)

    day_idx = director_output.get("day_index") or state["current_day_index"]
    title = director_output.get("vlog_title") or f"第{day_idx}天日记"
    return {
        "title": f"day{day_idx:02d}_{title}",
        "defaults": {"voice": default_voice},
        "characters": {char_id: char_entry},
        "shots": shots_out,
    }


def _normalize_char_id(raw_id: str) -> str:
    cleaned = re.sub(r"[^A-Za-z0-9_-]", "_", raw_id)
    if not cleaned or not cleaned[0].isalpha():
        cleaned = f"char_{cleaned}"
    return cleaned


def _collect_outfit_prompt_tags(state: dict[str, Any], selected_ids: list[str]) -> str:
    inv = {item["item_id"]: item for item in state.get("wardrobe_and_inventory", [])}
    tags = [
        inv[iid]["visual_prompt_tag"]
        for iid in selected_ids
        if iid in inv and inv[iid].get("category") in {"top", "outerwear", "bottom", "full_outfit", "accessory"}
    ]
    return ", ".join(tags)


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
