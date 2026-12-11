"""FastAPI 应用入口：CORS、建表与样例角色自动导入。"""
from __future__ import annotations

import json
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import func, select
from sqlalchemy.orm import Session, sessionmaker

from app.config import Settings, get_settings
from app.db import SessionLocal, engine, init_db
from app.models import CharacterRecord
from app.routers import assets, characters, entries, health, jobs, voices


def seed_sample_character(session_factory: sessionmaker[Session], settings: Settings) -> None:
    """数据库为空时自动写入 schemas/sample_continuity_state.json 中的样例角色（林小夏）。"""
    if not settings.sample_state_path.exists():
        return
    with session_factory() as db:
        count = db.scalar(select(func.count()).select_from(CharacterRecord))
        if count and count > 0:
            return
        sample = json.loads(settings.sample_state_path.read_text(encoding="utf-8"))
        core = sample["core_profile"]
        record = CharacterRecord(
            id=sample["character_id"],
            name=core["name"],
            city=core["city"],
            avatar_url=None,
            voice_id=core.get("voice_anchor", {}).get("voice_id", "Vivian"),
            diary_version=1,
            continuity_state_json=sample,
        )
        db.add(record)
        db.commit()


def create_app(
    settings_override: Settings | None = None,
    session_factory: sessionmaker[Session] | None = None,
) -> FastAPI:
    settings = settings_override or get_settings()
    active_session_factory = session_factory or SessionLocal

    @asynccontextmanager
    async def lifespan(app_instance: FastAPI):
        bind_engine = active_session_factory.kw.get("bind") or engine
        init_db(bind_engine)
        seed_sample_character(active_session_factory, settings)
        yield

    app_instance = FastAPI(title=settings.app_name, lifespan=lifespan)
    app_instance.state.session_factory = active_session_factory

    app_instance.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    prefix = settings.api_v1_prefix
    app_instance.include_router(health.router)
    app_instance.include_router(health.router, prefix=prefix)
    app_instance.include_router(assets.router, prefix=prefix)
    app_instance.include_router(characters.router, prefix=prefix)
    app_instance.include_router(entries.router, prefix=prefix)
    app_instance.include_router(jobs.router, prefix=prefix)
    app_instance.include_router(voices.router, prefix=prefix)
    return app_instance


app = create_app()
