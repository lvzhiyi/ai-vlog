"""轻量级 OpenAI 兼容 LLM 客户端（适配本机 LM Studio / 云端 API）与离线 Mock。"""
from __future__ import annotations

import json
import re
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

_JSON_BLOCK_RE = re.compile(r"```(?:json)?\s*(\{.*\})\s*```", re.DOTALL)
_THINK_BLOCK_RE = re.compile(r"<think>.*?</think>", re.DOTALL)


def load_director_system_prompt(prompt_md_path: Path) -> str:
    """从 prompts/daily_vlog_director.md 中提取 System Prompt 正文，保持单一事实源。"""
    text = prompt_md_path.read_text(encoding="utf-8")
    match = re.search(r"## 一、System Prompt\s*```text\s*(.*?)\s*```", text, re.DOTALL)
    if not match:
        raise ValueError(f"未能从 {prompt_md_path} 解析 System Prompt")
    system_body = match.group(1).strip()

    schema_match = re.search(r"## 三、Output JSON Schema 规范\s*```json\s*(.*?)\s*```", text, re.DOTALL)
    if schema_match:
        system_body += f"\n\n### 输出 JSON 结构参考\n```json\n{schema_match.group(1).strip()}\n```"
    return system_body


def build_user_prompt(
    state: dict[str, Any],
    user_prompt_or_mood: str,
    user_selected_item_ids: list[str] | None = None,
    target_duration_sec: int = 22,
) -> str:
    return (
        "【当前连续性记忆状态 Continuity Log】\n"
        f"{json.dumps(state, ensure_ascii=False, indent=2)}\n\n"
        "【用户今日投喂 User Daily Input】\n"
        f"- 今日用户想表达的情绪/事件：{user_prompt_or_mood}\n"
        f"- 用户指定穿搭或道具（可选）：{json.dumps(user_selected_item_ids or [], ensure_ascii=False)}\n"
        f"- 期望时长档位：{target_duration_sec} 秒\n\n"
        "请严格按照 Output Schema 只输出合法 JSON 对象，不要包含额外解释。"
    )


def extract_json_object(raw_text: str) -> dict[str, Any]:
    """容错解析模型输出的 JSON（支持剥离 <think> 标签、裸 JSON 或 ```json 代码块）。"""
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


class OpenAICompatibleClient:
    """使用 Python 标准库调用 LM Studio (`http://127.0.0.1:1234/v1`) 或任意 OpenAI 兼容接口。"""

    def __init__(
        self,
        base_url: str = "http://127.0.0.1:1234/v1",
        model: str = "auto",
        api_key: str = "lm-studio",
        timeout_sec: int = 300,
    ) -> None:
        self.base_url = base_url.rstrip("/")
        self.model = model
        self.api_key = api_key
        self.timeout_sec = timeout_sec

    def list_models(self) -> list[str]:
        """查询当前端点可用的模型列表。"""
        req = urllib.request.Request(
            f"{self.base_url}/models",
            headers={"Authorization": f"Bearer {self.api_key}"},
            method="GET",
        )
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        return [m["id"] for m in data.get("data", []) if m.get("id")]

    def resolve_model(self) -> str:
        """当 model='auto' 时自动读取 LM Studio 当前已加载的第一个非 embedding 模型。"""
        if self.model and self.model != "auto":
            return self.model
        models = self.list_models()
        candidates = [m for m in models if "embed" not in m.lower()]
        if not candidates:
            raise RuntimeError(f"在 {self.base_url}/models 未找到已加载的对话模型: {models}")
        self.model = candidates[0]
        return self.model

    def generate_json(self, system_prompt: str, user_prompt: str, temperature: float = 0.7) -> dict[str, Any]:
        model_id = self.resolve_model()
        payload: dict[str, Any] = {
            "model": model_id,
            "messages": [
                {"role": "system", "content": system_prompt},
                {"role": "user", "content": user_prompt},
            ],
            "temperature": temperature,
            "response_format": {"type": "json_object"},
        }
        try:
            raw = self._post_chat(payload)
        except urllib.error.HTTPError as exc:
            # 部分本地模型服务不支持 response_format=json_object，自动降级重试一次
            if exc.code in (400, 422):
                payload.pop("response_format", None)
                raw = self._post_chat(payload)
            else:
                raise
        content = raw["choices"][0]["message"]["content"]
        return extract_json_object(content)

    def _post_chat(self, payload: dict[str, Any]) -> dict[str, Any]:
        req = urllib.request.Request(
            f"{self.base_url}/chat/completions",
            data=json.dumps(payload).encode("utf-8"),
            headers={
                "Content-Type": "application/json",
                "Authorization": f"Bearer {self.api_key}",
            },
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=self.timeout_sec) as resp:
            return json.loads(resp.read().decode("utf-8"))


class MockDirectorClient:
    """离线回归与状态机验证用的高保真 Mock 导演，模拟连续 5 天的剧情推进与伏笔回收。"""

    def generate_from_state(self, state: dict[str, Any], user_input: str) -> dict[str, Any]:
        day = int(state["current_day_index"])
        active_loops = [l for l in state["episodic_memory"]["open_loops"] if l["status"] == "active"]
        due_loop = next((l for l in active_loops if l.get("due_day_hint") == day), None)

        if day == 12:
            return {
                "day_index": 12,
                "vlog_title": "下雨天差点破戒喝奶茶，但台灯到了",
                "total_duration_sec": 22,
                "selected_outfit_ids": ["cloth_knit_olive"],
                "shots": [
                    {
                        "shot_index": 1,
                        "shot_type": "selfie_talking",
                        "duration_sec": 8,
                        "camera_rig": "desk_lean_front_cam",
                        "scene_anchor_id": "scene_desk_01",
                        "ref_asset_ids": ["face_sheet", "cloth_knit_olive", "scene_desk_01"],
                        "visual_generation_prompt": "Smartphone front-camera 24mm selfie, 26yo East Asian woman in olive chunky knit cardigan at messy wooden desk, overcast rainy window light.",
                        "dialogue_with_tags": "[breath] 讲真，今天上海这个雨下得人特别想点一杯全糖奶茶。[pause_short] 后来想了想，戒糖第五天了，算了先这样吧。",
                        "tts_emotion": "tired_relaxed",
                        "ambient_sfx": "distant_city_rain_soft",
                        "subtitle_text": "讲真今天这雨下得特别想喝奶茶，忍住了",
                    },
                    {
                        "shot_index": 2,
                        "shot_type": "pov_broll",
                        "duration_sec": 6,
                        "camera_rig": "pov_handheld_downward",
                        "scene_anchor_id": "scene_desk_01",
                        "ref_asset_ids": ["prop_ceramic_mug", "pet_meiqiou"],
                        "visual_generation_prompt": "POV handheld downward shot on desk, hand holding handmade cream ceramic mug with blue dots, chubby dark tabby cat curled up facing away.",
                        "dialogue_with_tags": "结果同城闪送把前天淘的二手台灯送到了，[chuckle] 煤球因为昨天剪指甲还在跟我冷战呢。",
                        "tts_emotion": "amused",
                        "ambient_sfx": "ceramic_cup_clink_rain",
                        "subtitle_text": "二手台灯到了，煤球还在因为剪指甲冷战",
                    },
                    {
                        "shot_index": 3,
                        "shot_type": "selfie_talking",
                        "duration_sec": 8,
                        "camera_rig": "handheld_front_cam",
                        "scene_anchor_id": "scene_desk_01",
                        "ref_asset_ids": ["face_sheet", "cloth_knit_olive", "scene_desk_01"],
                        "visual_generation_prompt": "Handheld front-camera selfie close-up under warm vintage table lamp light, natural skin texture, faint smile.",
                        "dialogue_with_tags": "[pause_short] 怎么说呢，成年人的快乐就是得靠这种小事自己找补回来。[breath] 行吧，开新台灯点热汤。",
                        "tts_emotion": "warm",
                        "ambient_sfx": "room_tone_quiet_rain",
                        "subtitle_text": "成年人的快乐全靠这种小事自己找补回来",
                    },
                ],
                "continuity_diff": {
                    "new_day_summary": "上海小雨11度，忍住没喝奶茶；第10天买的二手复古台灯到货；煤球剪指甲第二天仍在冷战。",
                    "mood_tag": "微小治愈",
                    "worn_item_ids": ["cloth_knit_olive", "prop_ceramic_mug"],
                    "scene_ids": ["scene_desk_01"],
                    "pet_status_updates": [{"pet_id": "pet_meiqiou", "recent_status": "剪指甲第二天背对着主人，但晚上凑到新台灯旁边取暖"}],
                    "open_loops_updates": [{"loop_id": "loop_lamp_delivery", "new_status": "resolved", "note": "第12天同城闪送到货"}],
                    "new_open_loops": [{"title": "用冻干哄好冷战中的煤球", "due_day_hint": 13, "context": "打算明天拆一包新冻干和它和解"}],
                },
            }

        # 通用递进 Mock：自动引用上一天摘要与到期 open_loop
        prev_summary = state["episodic_memory"]["recent_days"][-1]["summary"] if state["episodic_memory"]["recent_days"] else ""
        loop_note = f"顺便说一句，{due_loop['title']}总算搞定了。" if due_loop else "之前挂心的小事还在慢吞吞推进。"
        outfit_id = "cloth_hoodie_grey" if day % 2 == 1 else "cloth_knit_olive"
        scene_id = "scene_sofa_01" if day % 2 == 1 else "scene_desk_01"

        updates = []
        if due_loop:
            updates.append({"loop_id": due_loop["loop_id"], "new_status": "resolved", "note": f"第{day}天顺利解决"})

        return {
            "day_index": day,
            "vlog_title": f"第{day}天：{user_input[:10]}",
            "total_duration_sec": 20,
            "selected_outfit_ids": [outfit_id],
            "shots": [
                {
                    "shot_index": 1,
                    "shot_type": "selfie_talking",
                    "duration_sec": 7,
                    "camera_rig": "handheld_front_cam",
                    "scene_anchor_id": scene_id,
                    "ref_asset_ids": ["face_sheet", outfit_id, scene_id],
                    "visual_generation_prompt": f"Smartphone front-camera selfie, 26yo East Asian woman wearing {outfit_id} in {scene_id}, natural casual lighting, slight handheld shake.",
                    "dialogue_with_tags": f"[breath] 怎么说呢，{user_input} [pause_short] 想起昨天那事（{prev_summary[:18]}…）还觉得挺好笑的。",
                    "tts_emotion": "tired_relaxed",
                    "ambient_sfx": "room_tone_quiet_keyboard",
                    "subtitle_text": user_input[:16],
                },
                {
                    "shot_index": 2,
                    "shot_type": "pov_broll",
                    "duration_sec": 6,
                    "camera_rig": "pov_handheld_downward",
                    "scene_anchor_id": scene_id,
                    "ref_asset_ids": ["prop_ceramic_mug", "pet_meiqiou"],
                    "visual_generation_prompt": "First-person POV downward shot of ceramic mug and dark tabby cat stretching near sofa.",
                    "dialogue_with_tags": f"[chuckle] {loop_note}",
                    "tts_emotion": "amused",
                    "ambient_sfx": "room_tone_quiet_keyboard",
                    "subtitle_text": loop_note[:16],
                },
                {
                    "shot_index": 3,
                    "shot_type": "selfie_talking",
                    "duration_sec": 7,
                    "camera_rig": "desk_lean_front_cam",
                    "scene_anchor_id": scene_id,
                    "ref_asset_ids": ["face_sheet", outfit_id, scene_id],
                    "visual_generation_prompt": "Front-camera close-up leaning near desk, warm evening lamp light, relaxed eye contact with slight glance away.",
                    "dialogue_with_tags": "讲真，[pause_short] 日子就这么一天天过下去也挺好的，先这样吧。",
                    "tts_emotion": "warm",
                    "ambient_sfx": "room_tone_quiet_keyboard",
                    "subtitle_text": "日子就这么一天天过下去也挺好的",
                },
            ],
            "continuity_diff": {
                "new_day_summary": f"第{day}天：{user_input}；{loop_note}",
                "mood_tag": "平淡真实",
                "worn_item_ids": [outfit_id, "prop_ceramic_mug"],
                "scene_ids": [scene_id],
                "pet_status_updates": [{"pet_id": "pet_meiqiou", "recent_status": f"第{day}天心情不错，主动蹭过来求摸头"}],
                "open_loops_updates": updates,
                "new_open_loops": (
                    [{"title": "周末去巷口老咖啡馆写生", "due_day_hint": day + 2, "context": "打算带素描本去坐一下午"}]
                    if day == 13
                    else []
                ),
            },
        }
