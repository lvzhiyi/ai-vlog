"""Pydantic v2 请求与响应 Schema 定义。"""
from __future__ import annotations

import datetime as dt
from typing import Any, Literal

from pydantic import BaseModel, Field


class HealthResponse(BaseModel):
    status: str
    app_name: str
    director_mode: str
    render_backend: str
    tts_provider: str = "mock"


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


class CharacterSummaryResponse(BaseModel):
    id: str
    name: str
    city: str
    avatar_url: str | None
    voice_id: str
    diary_version: int
    current_day_index: int
    current_date: str
    weather: str
    temperature_c: int
    pet_count: int
    wardrobe_count: int
    active_loop_count: int


class CharacterDetailResponse(BaseModel):
    id: str
    name: str
    city: str
    avatar_url: str | None
    voice_id: str
    diary_version: int
    continuity_state: dict[str, Any]
    created_at: dt.datetime
    updated_at: dt.datetime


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


class VlogShot(BaseModel):
    shot_index: int = Field(..., ge=1)
    shot_type: Literal["selfie_talking", "pov_broll"]
    duration_sec: float = Field(..., gt=0, le=30)
    camera_rig: str = "handheld_front_cam"
    scene_anchor_id: str = "scene_desk_01"
    ref_asset_ids: list[str] = Field(default_factory=list)
    visual_generation_prompt: str
    dialogue_with_tags: str
    tts_emotion: str = "warm"
    ambient_sfx: str = "room_tone_quiet_rain"
    subtitle_text: str = ""
    keyframe_url: str | None = None


class DraftCreateRequest(BaseModel):
    mode: Literal["auto", "manual"] = "manual"
    user_input: str = ""
    selected_item_ids: list[str] = Field(default_factory=list)
    target_duration_sec: int = Field(default=22, ge=10, le=60)
    weather_override: str | None = None
    temperature_override: int | None = None


class DiaryEntryUpdateRequest(BaseModel):
    title: str | None = None
    selected_outfit_ids: list[str] | None = None
    shots: list[VlogShot] | None = None


class DiaryEntryResponse(BaseModel):
    id: str
    character_id: str
    day_index: int
    entry_date: str
    title: str
    user_input: str
    status: str
    shots: list[dict[str, Any]]
    proposed_diff: dict[str, Any]
    continuity_snapshot: dict[str, Any]
    selected_outfit_ids: list[str]
    storyboard_path: str | None
    video_url: str | None
    committed_at: dt.datetime | None
    created_at: dt.datetime
    updated_at: dt.datetime


class RenderTriggerRequest(BaseModel):
    backend: Literal["mock", "ai_studio"] | None = None


class RenderJobResponse(BaseModel):
    id: str
    entry_id: str
    backend: str
    status: str
    progress: int
    stage_message: str
    output_video_url: str | None
    error_message: str | None
    created_at: dt.datetime
    updated_at: dt.datetime


class CommitEntryRequest(BaseModel):
    expected_diary_version: int | None = None


class CommitEntryResponse(BaseModel):
    entry: DiaryEntryResponse
    character: CharacterDetailResponse


class PersonaArchetypeResponse(BaseModel):
    id: str
    name: str
    tagline: str
    default_axes: dict[str, int]
    personality_traits: list[str]
    catchphrases: list[str]
    tone_style: str
    worldview_tags: list[str]
    recommended_voice_ids: list[str]
    default_emotion: str
    audition_template: str


class PersonaSuggestRequest(BaseModel):
    name: str = "林小夏"
    age_display: str = "24岁"
    gender: Literal["female", "male", "non_binary"] = "female"
    city: str = "上海"
    occupation: str = "自由创作者"
    persona_archetype: str | None = "relaxed_sarcastic"
    personality_axes: dict[str, int] | None = None
    inspiration: str = ""


class PersonaSuggestResponse(BaseModel):
    persona_archetype: str
    personality_axes: dict[str, int]
    bio: str
    personality_traits: list[str]
    catchphrases: list[str]
    tone_style: str
    worldview_tags: list[str]
    appearance_prompt_tag: str
    recommended_voice_id: str
    audition_line: str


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


class CharacterAssetJobResponse(BaseModel):
    id: str
    character_id: str
    job_type: str
    target_keys: list[str]
    backend: str
    status: str
    progress: int
    stage_message: str
    result: dict[str, Any]
    error_message: str | None
    created_at: dt.datetime
    updated_at: dt.datetime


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


class VoicePreviewResponse(BaseModel):
    audio_url: str
    duration_sec: float
    provider_used: str
    fallback_used: bool
    voice_id: str
    emotion: str
    params: dict[str, Any]
