"""Python Worker 运行时配置。"""
from __future__ import annotations

from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict

BACKEND_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = BACKEND_DIR.parent


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=BACKEND_DIR / ".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    api_v1_prefix: str = "/api/v1"

    director_mode: Literal["mock", "llm"] = "mock"
    director_language: Literal["zh-CN", "en-US"] = "zh-CN"
    llm_base_url: str = "http://127.0.0.1:1234/v1"
    llm_model: str = "auto"
    llm_api_key: str = "lm-studio"

    render_backend: Literal["mock", "ai_studio"] = "mock"
    ai_studio_engine_dir: str = "/Users/lv/work/AI/ai-studio/engine"

    video_provider: Literal["studio", "adapter", "fal_kling"] = "studio"
    fal_key: SecretStr = SecretStr("")
    video_adapter: str = ""
    video_model: str = ""
    shot_cache_dir: Path = BACKEND_DIR / "data" / "shot-cache"

    tts_provider: Literal["mock", "volcengine", "fish_audio", "openai_compat", "gemini"] = "mock"
    tts_api_base_url: str = "https://api.fish.audio/v1"
    tts_api_key: str = ""
    tts_model: str = "speech-1.6"
    volc_resource_id: str = "seed-tts-2.0"
    volc_app_id: str = ""
    tts_timeout_sec: float = 30.0
    tts_fallback_to_mock: bool = True

    prompt_md_path: Path = REPO_ROOT / "prompts" / "daily_vlog_director.md"
    storage_provider: Literal["local", "s3"] = "local"
    s3_bucket: str = ""
    s3_prefix: str = "vlog"
    s3_region: str = "us-east-1"
    s3_endpoint_url: str = ""
    exports_dir: Path = BACKEND_DIR / "data" / "exports"
    assets_dir: Path = BACKEND_DIR / "data" / "assets"
    weather_sync_enabled: bool = True
    weather_timeout_sec: float = 5.0


@lru_cache
def get_settings() -> Settings:
    return Settings()
