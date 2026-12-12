"""每日 POV Vlog 编剧服务（支持离线 Mock 与 OpenAI 兼容 LLM 实测）。"""
from __future__ import annotations

import json
import re
from pathlib import Path
from typing import Any

import httpx

from workers.config import Settings

_JSON_BLOCK_RE = re.compile(r"```(?:json)?\s*(\{.*\})\s*```", re.DOTALL)
_THINK_BLOCK_RE = re.compile(r"<think>.*?</think>", re.DOTALL)


def load_director_system_prompt(prompt_md_path: Path) -> str:
    """从 prompts/daily_vlog_director.md 读取 System Prompt 与 Schema，保持单一事实源。"""
    text = prompt_md_path.read_text(encoding="utf-8")
    match = re.search(r"## 一、System Prompt\s*```text\s*(.*?)\s*```", text, re.DOTALL)
    if not match:
        raise ValueError(f"未能从 {prompt_md_path} 解析 System Prompt")
    system_body = match.group(1).strip()

    schema_match = re.search(r"## 三、Output JSON Schema 规范\s*```json\s*(.*?)\s*```", text, re.DOTALL)
    if schema_match:
        system_body += f"\n\n### 输出 JSON 结构参考\n```json\n{schema_match.group(1).strip()}\n```"
    return system_body


def extract_json_object(raw_text: str) -> dict[str, Any]:
    """容错解析模型返回的 JSON 对象。"""
    text = _THINK_BLOCK_RE.sub("", raw_text).strip()
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        m = _JSON_BLOCK_RE.search(text)
        if m:
            return json.loads(m.group(1))
        first = text.find("{")
        last = text.rfind("}")
        if first != -1 and last != -1 and last > first:
            return json.loads(text[first : last + 1])
        raise


class DirectorService:
    def __init__(self, settings: Settings) -> None:
        self.settings = settings

    def generate_draft(
        self,
        state: dict[str, Any],
        mode: str,
        user_input: str,
        selected_item_ids: list[str],
        target_duration_sec: int = 22,
    ) -> dict[str, Any]:
        topic = user_input.strip()
        if mode == "auto" or not topic:
            topic = self._build_auto_topic(state)

        if self.settings.director_mode == "llm":
            return self._generate_via_llm(state, topic, selected_item_ids, target_duration_sec)
        return self._generate_mock(state, topic, selected_item_ids, target_duration_sec)

    def _build_auto_topic(self, state: dict[str, Any]) -> str:
        env = state["environment_state"]
        day = int(state["current_day_index"])
        active_loops = [
            loop for loop in state["episodic_memory"].get("open_loops", []) if loop.get("status") == "active"
        ]
        due = next((loop for loop in active_loops if loop.get("due_day_hint") == day), None)
        if self.settings.director_language == "en-US":
            if due:
                return f"Check in on this unfinished story: {due['title']}."
            if state.get("pets"):
                return f"Film a quiet moment at home and include {state['pets'][0]['name']}."
            return f"For Day {day}, film one small moment from an ordinary day."
        if due:
            return f"今天{env['weather']} {env['temperature_c']}℃，顺便看看之前惦记的「{due['title']}」怎么样了。"
        if state.get("pets"):
            pet = state["pets"][0]
            return f"{env['weather']}待在家里，聊聊今天的状态，顺便拍拍{pet['name']}。"
        return f"第 {day} 天的{env['weather']}日常，对着镜头随便碎碎念几句。"

    def _generate_via_llm(
        self,
        state: dict[str, Any],
        topic: str,
        selected_item_ids: list[str],
        target_duration_sec: int,
    ) -> dict[str, Any]:
        system_prompt = load_director_system_prompt(self.settings.prompt_md_path)
        profile = {key: value for key, value in state.items() if key != "episodic_memory"}
        memory = state.get("episodic_memory") or {}
        user_prompt = (
            "【当前连续性记忆状态 Continuity Log】\n"
            f"{json.dumps(profile, ensure_ascii=False, indent=2)}\n\n"
            "【已提交的经历，按日记顺序】\n"
            f"{json.dumps(memory, ensure_ascii=False, indent=2)}\n\n"
            "【用户今日投喂 User Daily Input】\n"
            f"- 今日用户想表达的情绪/事件：{topic}\n"
            f"- 用户指定穿搭或道具（可选）：{json.dumps(selected_item_ids, ensure_ascii=False)}\n"
            f"- 期望时长档位：{target_duration_sec} 秒\n\n"
            "请严格按照 Output Schema 只输出合法 JSON 对象，不要包含额外解释。"
        )
        if self.settings.director_language == "en-US":
            system_prompt += (
                "\n\nUS English release requirements. These override language and duration examples above. "
                "Write all titles, summaries, spoken lines, subtitles, and new memory descriptions "
                "in natural US English. Preserve proper names and existing identifiers. Keep JSON keys, "
                "enum values, and delivery tags such as [breath] unchanged. Subtitle text must omit "
                "delivery tags. Keep the total shot duration between 15 and 30 seconds and leave "
                "enough time for the spoken lines and natural pauses. Use the supplied continuity "
                "as story context and preserve established character details."
            )
        base = self.settings.llm_base_url.rstrip("/")
        headers = {"Authorization": f"Bearer {self.settings.llm_api_key}"}

        with httpx.Client(timeout=180.0) as client:
            model_id = self.settings.llm_model
            if not model_id or model_id == "auto":
                models_resp = client.get(f"{base}/models", headers=headers)
                models_resp.raise_for_status()
                models = [
                    m["id"]
                    for m in models_resp.json().get("data", [])
                    if m.get("id") and "embed" not in m["id"].lower()
                ]
                if not models:
                    raise RuntimeError(f"在 {base}/models 未找到可用对话模型")
                model_id = models[0]

            payload: dict[str, Any] = {
                "model": model_id,
                "messages": [
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": user_prompt},
                ],
                "temperature": 0.7,
                "response_format": {"type": "json_object"},
            }
            resp = client.post(f"{base}/chat/completions", json=payload, headers=headers)
            if resp.status_code in (400, 422):
                payload.pop("response_format", None)
                resp = client.post(f"{base}/chat/completions", json=payload, headers=headers)
            resp.raise_for_status()
            content = resp.json()["choices"][0]["message"]["content"]
            return extract_json_object(content)

    def _generate_mock(
        self,
        state: dict[str, Any],
        topic: str,
        selected_item_ids: list[str],
        target_duration_sec: int,
    ) -> dict[str, Any]:
        day = int(state["current_day_index"])
        core = state["core_profile"]
        env = state["environment_state"]
        catchphrases = core["speech_habits"].get("catchphrases") or ["讲真", "怎么说呢"]
        phrase_a = catchphrases[0]
        phrase_b = catchphrases[1] if len(catchphrases) > 1 else catchphrases[0]
        archetype = core.get("persona_archetype") or "relaxed_sarcastic"
        opening_emotion, closing_emotion = {
            "sunny_chatter": ("happy", "amused"),
            "cool_deadpan": ("calm", "calm"),
            "gentle_healer": ("warm", "warm"),
            "overthink_soft": ("tired_relaxed", "warm"),
        }.get(archetype, ("complain_amused", "warm"))
        archetype_lead = {
            "sunny_chatter": "哇，今天必须跟你们分享一下，",
            "cool_deadpan": "简单记录一下，",
            "gentle_healer": "坐下来慢悠悠地聊聊，",
            "overthink_soft": "其实刚才还纠结了半天要不要录，",
        }.get(archetype, "")

        scenes = core["visual_anchors"].get("home_scenes") or []
        scene_id = scenes[0]["scene_id"] if scenes else "scene_desk_01"
        scene_prompt = (
            scenes[0]["visual_prompt_tag"]
            if scenes
            else "cozy wooden bedroom desk corner with overcast window light and warm lamp"
        )

        inv = state.get("wardrobe_and_inventory") or []
        outfit_candidates = [
            i["item_id"] for i in inv if i.get("category") in {"top", "outerwear", "full_outfit"}
        ]
        chosen_outfit = [iid for iid in selected_item_ids if iid in outfit_candidates]
        if not chosen_outfit and outfit_candidates:
            chosen_outfit = [outfit_candidates[(day - 1) % len(outfit_candidates)]]

        prop_items = [i["item_id"] for i in inv if i.get("category") == "mug_or_prop"]
        prop_id = prop_items[0] if prop_items else "prop_ceramic_mug"

        active_loops = [
            loop for loop in state["episodic_memory"].get("open_loops", []) if loop.get("status") == "active"
        ]
        due_loop = next(
            (loop for loop in active_loops if loop.get("due_day_hint") == day),
            active_loops[0] if active_loops else None,
        )

        pet = state["pets"][0] if state.get("pets") else None
        recent_days = state["episodic_memory"].get("recent_days") or []
        prev_note = (
            f"昨天刚记了「{recent_days[-1]['summary'][:16]}…」，"
            if recent_days
            else "刚翻开这本新日记，"
        )

        loop_line = (
            f"顺手把之前惦记的「{due_loop['title']}」给兑现了，[chuckle] 总算踏实。"
            if due_loop
            else "手边热茶还冒着气，先把这一刻留下来。"
        )
        pet_line = f"{pet['name']}今天倒是乖乖趴在旁边陪着。" if pet else ""

        d1 = max(5, round(target_duration_sec * 0.36))
        d2 = max(4, round(target_duration_sec * 0.28))
        d3 = max(5, target_duration_sec - d1 - d2)

        worn_ids = list(dict.fromkeys([*chosen_outfit, *([prop_id] if prop_id else [])]))
        open_loops_updates = (
            [
                {
                    "loop_id": due_loop["loop_id"],
                    "new_status": "resolved",
                    "note": f"第 {day} 天日记中自然完成",
                }
            ]
            if due_loop
            else []
        )
        pet_updates = (
            [
                {
                    "pet_id": pet["pet_id"],
                    "recent_status": f"第{day}天{env['weather']}天在镜头角落安静打盹",
                }
            ]
            if pet
            else []
        )

        title_snippet = topic.replace("今天", "").strip("。，！？ ")[:12] or f"第{day}天碎碎念"
        return {
            "day_index": day,
            "vlog_title": title_snippet,
            "total_duration_sec": d1 + d2 + d3,
            "selected_outfit_ids": chosen_outfit,
            "shots": [
                {
                    "shot_index": 1,
                    "shot_type": "selfie_talking",
                    "duration_sec": d1,
                    "camera_rig": "desk_lean_front_cam",
                    "scene_anchor_id": scene_id,
                    "ref_asset_ids": ["face_sheet", *chosen_outfit, scene_id],
                    "visual_generation_prompt": (
                        f"Smartphone front-camera 24mm wide-angle 9:16 selfie video, slightly off-center framing. "
                        f"{core['visual_anchors']['appearance_prompt_tag']}. Scene: {scene_prompt}. "
                        f"Weather outside: {env['weather']} {env['temperature_c']}C, natural mixed indoor lighting."
                    ),
                    "dialogue_with_tags": (
                        f"[breath] {phrase_a}，{archetype_lead}今天{core['city']}{env['weather']}，{topic} [pause_short] {prev_note}"
                    ),
                    "tts_emotion": opening_emotion,
                    "ambient_sfx": "room_tone_quiet_rain",
                    "subtitle_text": topic[:22],
                },
                {
                    "shot_index": 2,
                    "shot_type": "pov_broll",
                    "duration_sec": d2,
                    "camera_rig": "pov_handheld_downward",
                    "scene_anchor_id": scene_id,
                    "ref_asset_ids": [prop_id, *([pet["pet_id"]] if pet else [])],
                    "visual_generation_prompt": (
                        "First-person POV handheld smartphone shot looking down at wooden desk, "
                        "hand holding warm ceramic mug with gentle steam, authentic lived-in clutter, subtle micro-shake."
                    ),
                    "dialogue_with_tags": f"{loop_line} {pet_line}".strip(),
                    "tts_emotion": "amused",
                    "ambient_sfx": "ceramic_cup_clink_rain",
                    "subtitle_text": (due_loop["title"] if due_loop else "热茶还冒着气，记录这一刻")[:22],
                },
                {
                    "shot_index": 3,
                    "shot_type": "selfie_talking",
                    "duration_sec": d3,
                    "camera_rig": "handheld_front_cam",
                    "scene_anchor_id": scene_id,
                    "ref_asset_ids": ["face_sheet", *chosen_outfit, scene_id],
                    "visual_generation_prompt": (
                        "Handheld front-camera selfie close-up under warm desk lamp side light, "
                        "faint relaxed smile, natural skin texture and subtle phone lens grain."
                    ),
                    "dialogue_with_tags": f"[pause_short] {phrase_b}，日子还是按自己的节奏过最舒服，先这样吧。",
                    "tts_emotion": closing_emotion,
                    "ambient_sfx": "room_tone_quiet_keyboard",
                    "subtitle_text": "按自己的节奏过日子最舒服，先这样吧",
                },
            ],
            "continuity_diff": {
                "new_day_summary": f"{core['city']}{env['weather']}{env['temperature_c']}℃，{topic[:36]}",
                "mood_tag": "真实松弛",
                "worn_item_ids": worn_ids,
                "scene_ids": [scene_id],
                "pet_status_updates": pet_updates,
                "open_loops_updates": open_loops_updates,
                "new_open_loops": (
                    [
                        {
                            "title": "下一次想在窗边录一段傍晚光线",
                            "due_day_hint": day + 2,
                            "context": f"第{day}天聊完之后顺口定下的小念头",
                        }
                    ]
                    if day == 1
                    else []
                ),
            },
        }
