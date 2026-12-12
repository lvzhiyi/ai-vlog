"""角色性格原型、四维人格坐标与 LLM/模板人设扩写服务。"""
from __future__ import annotations

import json
import re
from typing import Any

import httpx

from workers.config import Settings
from workers.services.director import extract_json_object

PERSONALITY_AXES_KEYS: tuple[str, ...] = ("extroversion", "warmth", "chill", "humor")

PERSONA_ARCHETYPES: list[dict[str, Any]] = [
    {
        "id": "relaxed_sarcastic",
        "name": "松弛吐槽系",
        "tagline": "嘴硬心软，吐槽精准，下班后只想摊着唠嗑",
        "default_axes": {"extroversion": 48, "warmth": 68, "chill": 84, "humor": 78},
        "personality_traits": ["嘴硬心软很会自我开解", "对生活小物件有执念", "吐槽精准但底色温柔"],
        "catchphrases": ["怎么说呢", "讲真", "算了先这样吧"],
        "tone_style": "刚下班或宅家时对着手机前置镜头随便唠嗑的松弛感，偶尔轻微叹气和笑场",
        "worldview_tags": ["把下班后的两小时留给自己", "允许生活偶尔乱一点"],
        "recommended_voice_ids": ["Vivian", "Jie", "Mo"],
        "default_emotion": "complain_amused",
        "audition_template": "怎么说呢，{name}刚在{city}收工。讲真，今天本来挺想摆烂的，但想想还是对着镜头跟你说两句，算了先这样吧。",
    },
    {
        "id": "sunny_chatter",
        "name": "元气碎碎念",
        "tagline": "分享欲满满，一点小事也能聊得眉飞色舞",
        "default_axes": {"extroversion": 86, "warmth": 85, "chill": 62, "humor": 74},
        "personality_traits": ["高能量日常分享欲", "遇到好吃好玩立刻想安利", "情绪来得快去得也快"],
        "catchphrases": ["不是我说", "绝了真的", "等下你看"],
        "tone_style": "语速轻快上扬，像拿着手机边走边给好朋友发语音视频，带着笑意和即兴感叹",
        "worldview_tags": ["每天至少收集一件小开心", "再普通的一天也值得记下来"],
        "recommended_voice_ids": ["Lin", "Kai", "Nuan"],
        "default_emotion": "happy",
        "audition_template": "不是我说，今天{city}的空气也太舒服了吧！我是{name}，绝了真的，刚发现一件超有意思的小事想第一个拍给你看。",
    },
    {
        "id": "cool_deadpan",
        "name": "冷面毒舌派",
        "tagline": "表面冷静克制，一句话能戳中笑点的冷幽默观察家",
        "default_axes": {"extroversion": 28, "warmth": 40, "chill": 88, "humor": 82},
        "personality_traits": ["观察力极强言简意赅", "冷幽默反差萌", "极少情绪外露但很有主见"],
        "catchphrases": ["行吧", "懂的都懂", "也不算意外"],
        "tone_style": "语调平缓克制，停顿略长，往往在认真叙述后突然补一句冷笑话",
        "worldview_tags": ["远离无效社交消耗", "保持冷静是最省电的生活方式"],
        "recommended_voice_ids": ["Su", "Chen", "Mo"],
        "default_emotion": "calm",
        "audition_template": "行吧，这里是{city}，我是{name}。外面热闹归热闹，我还是觉得对着自己桌角说两句更实在，懂的都懂。",
    },
    {
        "id": "gentle_healer",
        "name": "温柔治愈系",
        "tagline": "像深夜电台一样温和包容，擅长捕捉微小的善意",
        "default_axes": {"extroversion": 44, "warmth": 92, "chill": 76, "humor": 45},
        "personality_traits": ["细腻敏感共情力强", "懂得照顾自己和身边小生命", "说话慢条斯理让人安心"],
        "catchphrases": ["慢慢来嘛", "其实挺好的", "辛苦啦"],
        "tone_style": "声音柔和靠近麦克风，像睡前和老朋友轻声聊天，带着温暖的呼吸感",
        "worldview_tags": ["把日常过成小小的仪式感", "允许情绪像天气一样慢慢放晴"],
        "recommended_voice_ids": ["Nuan", "Vivian", "Chen"],
        "default_emotion": "warm",
        "audition_template": "哈喽，我是{name}。今天{city}有点安静，泡了杯热茶坐下来，感觉其实挺好的。你今天也辛苦啦，我们慢慢来嘛。",
    },
    {
        "id": "overthink_soft",
        "name": "社恐内耗型",
        "tagline": "容易想太多又总能把自己哄好，真实到像另一个自己",
        "default_axes": {"extroversion": 24, "warmth": 72, "chill": 48, "humor": 66},
        "personality_traits": ["出门前会反复做心理建设", "内心戏丰富但表达真诚", "宅在房间才彻底松一口气"],
        "catchphrases": ["那个…就是", "我刚突然想到", "应该没事吧"],
        "tone_style": "略带犹豫、自我打断和轻声小叹气，说完一句小尴尬的事会忍不住自己笑一下",
        "worldview_tags": ["家门关上的那一刻世界才属于我", "不完美也没关系"],
        "recommended_voice_ids": ["Lin", "Jie", "Nuan"],
        "default_emotion": "tired_relaxed",
        "audition_template": "那个…就是，我是{name}。刚在{city}外面逛了一圈回来终于松口气，我刚突然想到刚才是不是有点社恐发作，应该没事吧。",
    },
]

_ARCHETYPE_BY_ID: dict[str, dict[str, Any]] = {a["id"]: a for a in PERSONA_ARCHETYPES}


def get_archetype(archetype_id: str | None) -> dict[str, Any]:
    if archetype_id and archetype_id in _ARCHETYPE_BY_ID:
        return _ARCHETYPE_BY_ID[archetype_id]
    return PERSONA_ARCHETYPES[0]


def list_archetypes() -> list[dict[str, Any]]:
    return [dict(item) for item in PERSONA_ARCHETYPES]


def normalize_personality_axes(
    raw: dict[str, Any] | None,
    archetype_id: str | None = None,
) -> dict[str, int]:
    """将四维性格数值归一为 0-100 的整数字典。"""
    base = dict(get_archetype(archetype_id)["default_axes"])
    if isinstance(raw, dict):
        for key in PERSONALITY_AXES_KEYS:
            if key in raw and raw[key] is not None:
                try:
                    val = int(round(float(raw[key])))
                    base[key] = max(0, min(100, val))
                except (TypeError, ValueError):
                    pass
    return base


def _describe_axes(axes: dict[str, int]) -> str:
    notes: list[str] = []
    if axes["extroversion"] >= 68:
        notes.append("表达外向有感染力")
    elif axes["extroversion"] <= 35:
        notes.append("偏内向慢热、像在自言自语")
    if axes["warmth"] >= 75:
        notes.append("温暖共情")
    elif axes["warmth"] <= 42:
        notes.append("冷静毒舌")
    if axes["chill"] >= 75:
        notes.append("松弛不紧绷")
    elif axes["chill"] <= 42:
        notes.append("有点小焦虑和认真劲儿")
    if axes["humor"] >= 70:
        notes.append("爱吐槽玩梗自嘲")
    return "、".join(notes) or "自然真诚、有生活呼吸感"


def _pick_recommended_voice(archetype: dict[str, Any], gender: str) -> str:
    if gender == "male":
        mapping = {
            "relaxed_sarcastic": "Jie",
            "sunny_chatter": "Kai",
            "cool_deadpan": "Chen",
            "gentle_healer": "Chen",
            "overthink_soft": "Jie",
        }
        return mapping.get(archetype["id"], "Kai")
    if gender == "non_binary":
        return "Mo"
    recs = archetype.get("recommended_voice_ids") or ["Vivian"]
    return str(recs[0])


def _clean_str_list(raw: Any, fallback: list[str], limit: int = 4) -> list[str]:
    if not isinstance(raw, list):
        return list(fallback)
    cleaned = [str(item).strip() for item in raw if str(item).strip()]
    return cleaned[:limit] if cleaned else list(fallback)


def _mock_suggest_persona(
    *,
    name: str,
    age_display: str,
    gender: str,
    city: str,
    occupation: str,
    archetype_id: str,
    axes: dict[str, int],
    inspiration: str,
) -> dict[str, Any]:
    arch = get_archetype(archetype_id)
    axes_desc = _describe_axes(axes)
    insp = inspiration.strip()

    traits = list(arch["personality_traits"])
    if insp:
        snippet = re.sub(r"[。！？!?]+$", "", insp)[:18]
        traits[0] = f"{snippet}（{arch['name']}）"

    gender_word = {"male": "男生", "non_binary": "中性气质年轻人"}.get(gender, "女生")
    appearance = (
        f"{age_display}东亚{gender_word}，生活在{city}的{occupation}，"
        "居家素颜自然皮肤纹理，微乱日常发型，松弛手机前置自拍视角"
    )
    if axes["chill"] >= 75:
        appearance += "，偏爱舒适宽大居家常服"
    elif axes["warmth"] >= 78:
        appearance += "，眼神柔和带点浅笑"

    bio = f"{age_display}、常驻{city}的{occupation}，{arch['tagline']}。"
    if insp:
        bio += f"最近日常关键词：{insp[:48]}。"

    tone_style = f"{arch['tone_style']}；整体气质偏向{axes_desc}。"
    audition_line = arch["audition_template"].format(name=name, city=city)
    if insp:
        audition_line = f"{arch['catchphrases'][0]}，我是{name}，在{city}当{occupation}。{insp[:36]}，{arch['catchphrases'][-1]}。"

    return {
        "persona_archetype": arch["id"],
        "personality_axes": axes,
        "bio": bio,
        "personality_traits": traits,
        "catchphrases": list(arch["catchphrases"]),
        "tone_style": tone_style,
        "worldview_tags": list(arch["worldview_tags"]),
        "appearance_prompt_tag": appearance,
        "recommended_voice_id": _pick_recommended_voice(arch, gender),
        "audition_line": audition_line,
    }


def suggest_persona(settings: Settings, payload: dict[str, Any]) -> dict[str, Any]:
    """根据用户灵感、原型和四维性格生成丰满的 IP 角色设定（LLM 模式失败时自动回退模板）。"""
    name = (payload.get("name") or "未命名角色").strip()
    age_display = (payload.get("age_display") or "24岁").strip()
    gender = (payload.get("gender") or "female").strip()
    city = (payload.get("city") or "上海").strip()
    occupation = (payload.get("occupation") or "自由创作者").strip()
    archetype_id = get_archetype(payload.get("persona_archetype"))["id"]
    axes = normalize_personality_axes(payload.get("personality_axes"), archetype_id)
    inspiration = (payload.get("inspiration") or "").strip()

    fallback = _mock_suggest_persona(
        name=name,
        age_display=age_display,
        gender=gender,
        city=city,
        occupation=occupation,
        archetype_id=archetype_id,
        axes=axes,
        inspiration=inspiration,
    )
    if settings.director_mode != "llm":
        return fallback

    arch = get_archetype(archetype_id)
    system_prompt = (
        "你是 AI Vlog 角色 IP 孵化总监。请根据给定的基础身份、性格原型与四维坐标，"
        "生成立体、生活化、像真实人类博主一样的虚拟主理人设定。\n"
        "严格输出 JSON 对象，包含字段：\n"
        "- bio (string, 40-80字中文简介)\n"
        "- personality_traits (list[string], 3条鲜明性格细节)\n"
        "- catchphrases (list[string], 3个口语口癖，2-6字)\n"
        "- tone_style (string, 说话腔调与镜头感描述)\n"
        "- worldview_tags (list[string], 2-3条生活观/小癖好)\n"
        "- appearance_prompt_tag (string, 中文外貌与日常穿搭视觉关键词)\n"
        "- audition_line (string, 25-45字带口癖的第一人称试音自我介绍台词)"
    )
    user_prompt = json.dumps(
        {
            "name": name,
            "age_display": age_display,
            "gender": gender,
            "city": city,
            "occupation": occupation,
            "persona_archetype": {"id": arch["id"], "name": arch["name"], "tagline": arch["tagline"]},
            "personality_axes": axes,
            "inspiration": inspiration,
        },
        ensure_ascii=False,
    )
    base = settings.llm_base_url.rstrip("/")
    headers = {"Authorization": f"Bearer {settings.llm_api_key}"}
    try:
        with httpx.Client(timeout=45.0) as client:
            model_id = settings.llm_model
            if not model_id or model_id == "auto":
                models_resp = client.get(f"{base}/models", headers=headers)
                models_resp.raise_for_status()
                models = [
                    m["id"]
                    for m in models_resp.json().get("data", [])
                    if m.get("id") and "embed" not in m["id"].lower()
                ]
                if not models:
                    return fallback
                model_id = models[0]
            req_body: dict[str, Any] = {
                "model": model_id,
                "messages": [
                    {"role": "system", "content": system_prompt},
                    {"role": "user", "content": user_prompt},
                ],
                "temperature": 0.75,
                "response_format": {"type": "json_object"},
            }
            resp = client.post(f"{base}/chat/completions", json=req_body, headers=headers)
            if resp.status_code in (400, 422):
                req_body.pop("response_format", None)
                resp = client.post(f"{base}/chat/completions", json=req_body, headers=headers)
            resp.raise_for_status()
            parsed = extract_json_object(resp.json()["choices"][0]["message"]["content"])
            return {
                "persona_archetype": archetype_id,
                "personality_axes": axes,
                "bio": str(parsed.get("bio") or fallback["bio"]).strip(),
                "personality_traits": _clean_str_list(
                    parsed.get("personality_traits"), fallback["personality_traits"], 4
                ),
                "catchphrases": _clean_str_list(parsed.get("catchphrases"), fallback["catchphrases"], 4),
                "tone_style": str(parsed.get("tone_style") or fallback["tone_style"]).strip(),
                "worldview_tags": _clean_str_list(
                    parsed.get("worldview_tags"), fallback["worldview_tags"], 4
                ),
                "appearance_prompt_tag": str(
                    parsed.get("appearance_prompt_tag") or fallback["appearance_prompt_tag"]
                ).strip(),
                "recommended_voice_id": fallback["recommended_voice_id"],
                "audition_line": str(parsed.get("audition_line") or fallback["audition_line"]).strip(),
            }
    except Exception:
        return fallback
