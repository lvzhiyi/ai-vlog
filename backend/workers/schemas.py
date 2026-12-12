"""Pydantic v2 请求与响应 Schema 定义。"""
from __future__ import annotations

from typing import Any, Literal

from pydantic import BaseModel, Field


class CharacterCreateRequest(BaseModel):
    name: str = Field(..., min_length=1, max_length=60)
    age_display: str = "24岁"
    gender: Literal["female", "male", "non_binary"] = "female"
    city: str = Field(default="上海", min_length=1, max_length=60)
    occupation: str = "自由创作者"
    persona_archetype: str | None = None
    personality_axes: dict[str, int] | None = None
    bio: str | None = None
    personality_traits: list[str] = Field(default_factory=lambda: ["细腻真诚", "偶尔自嘲"])
    catchphrases: list[str] = Field(default_factory=lambda: ["怎么说呢", "讲真", "先这样吧"])
    tone_style: str = "刚下班对着手机前置镜头唠嗑的松弛感"
    worldview_tags: list[str] = Field(default_factory=lambda: ["把下班后的时间留给自己"])
    appearance_prompt_tag: str = "25岁东亚年轻人，自然日常素颜感，微微凌乱的碎发，松弛居家气质"
    voice_id: str = "Vivian"
    voice_provider: str | None = None
    voice_params: dict[str, Any] | None = None
    pet_name: str | None = None
    pet_species: str = "cat"
    pet_visual_tag: str | None = None
    initial_scene_name: str = "卧室书桌一角"
    initial_scene_prompt: str = "温馨略显生活气息的木质书桌，窗外自然光混合桌面暖黄台灯"
    weather: str = "多云"
    temperature_c: int = 18
    avatar_ref_id: str | None = None
    sync_weather: bool = False


class ContinuityPatchRequest(BaseModel):
    weather: str | None = None
    temperature_c: int | None = None
    physical_mood: str | None = None
    pet_status_updates: list[dict[str, str]] | None = None
    wardrobe_additions: list[dict[str, Any]] | None = None
    open_loops_updates: list[dict[str, Any]] | None = None


class WardrobeCreateRequest(BaseModel):
    name: str = Field(..., min_length=1, max_length=120)
    category: str = "top"
    visual_prompt_tag: str | None = None
    season_fit: list[str] | None = None
    origin_note: str = "从衣橱库新添置"
    outfit_ref_id: str | None = None


class AssetRefBindRequest(BaseModel):
    ref_id: str = Field(..., min_length=1)


class OutfitRefBindRequest(BaseModel):
    outfit_ref_id: str = Field(..., min_length=1)


class PersonaSuggestRequest(BaseModel):
    name: str = "林小夏"
    age_display: str = "24岁"
    gender: Literal["female", "male", "non_binary"] = "female"
    city: str = "上海"
    occupation: str = "自由创作者"
    persona_archetype: str | None = "relaxed_sarcastic"
    personality_axes: dict[str, int] | None = None
    inspiration: str = ""


class CharacterProfilePatchRequest(BaseModel):
    age_display: str | None = None
    gender: Literal["female", "male", "non_binary"] | None = None
    city: str | None = None
    occupation: str | None = None
    persona_archetype: str | None = None
    personality_axes: dict[str, int] | None = None
    bio: str | None = None
    personality_traits: list[str] | None = None
    catchphrases: list[str] | None = None
    tone_style: str | None = None
    worldview_tags: list[str] | None = None
    appearance_prompt_tag: str | None = None
    has_pet: bool | None = None
    pet_name: str | None = None
    pet_species: str | None = None
    voice_id: str | None = None
    voice_provider: str | None = None
    voice_params: dict[str, Any] | None = None


class ExpressionGenerateRequest(BaseModel):
    emotions: list[Literal["neutral", "happy", "annoyed", "sad"]] | None = None
    backend: Literal["mock", "ai_studio"] | None = None


class VoiceCatalogItemResponse(BaseModel):
    voice_id: str
    name: str
    gender: str
    age_range: str
    style_tags: list[str]
    description: str
    recommended_archetypes: list[str]
    recommended: bool = False
    default_params: dict[str, Any]


class VoiceCatalogResponse(BaseModel):
    provider: str
    cloud_configured: bool
    fallback_enabled: bool
    ready: bool
    voices: list[VoiceCatalogItemResponse]


class VoicePreviewRequest(BaseModel):
    voice_id: str = "Vivian"
    text: str = "怎么说呢，今天天气还行，对着镜头跟你打个招呼。"
    emotion: Literal["neutral", "happy", "annoyed", "sad", "warm"] = "neutral"
    params: dict[str, Any] | None = None
    character_id: str | None = None
    provider: Literal["mock", "volcengine", "fish_audio", "openai_compat", "gemini"] | None = None
