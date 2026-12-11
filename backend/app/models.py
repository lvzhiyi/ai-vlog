"""ORM 数据模型：角色档案与连续性状态、日记条目、渲染任务。"""
from __future__ import annotations

import datetime as dt
import uuid
from typing import Any

from sqlalchemy import JSON, DateTime, ForeignKey, Integer, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db import Base


def _utcnow() -> dt.datetime:
    return dt.datetime.now(dt.timezone.utc)


def _new_uuid() -> str:
    return uuid.uuid4().hex


class CharacterRecord(Base):
    __tablename__ = "characters"

    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    city: Mapped[str] = mapped_column(String(120), nullable=False)
    avatar_url: Mapped[str | None] = mapped_column(String(512), nullable=True)
    voice_id: Mapped[str] = mapped_column(String(120), default="Vivian", nullable=False)
    diary_version: Mapped[int] = mapped_column(Integer, default=1, nullable=False)
    continuity_state_json: Mapped[dict[str, Any]] = mapped_column(JSON, nullable=False)
    created_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True), default=_utcnow, nullable=False)
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, onupdate=_utcnow, nullable=False
    )

    entries: Mapped[list[DiaryEntryRecord]] = relationship(
        back_populates="character", cascade="all, delete-orphan"
    )
    asset_jobs: Mapped[list[CharacterAssetJobRecord]] = relationship(
        back_populates="character", cascade="all, delete-orphan"
    )


class DiaryEntryRecord(Base):
    __tablename__ = "diary_entries"

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=_new_uuid)
    character_id: Mapped[str] = mapped_column(ForeignKey("characters.id", ondelete="CASCADE"), index=True)
    day_index: Mapped[int] = mapped_column(Integer, nullable=False)
    entry_date: Mapped[str] = mapped_column(String(32), nullable=False)
    title: Mapped[str] = mapped_column(String(200), nullable=False)
    user_input: Mapped[str] = mapped_column(Text, default="", nullable=False)
    status: Mapped[str] = mapped_column(String(32), default="draft", nullable=False)
    shots_json: Mapped[list[dict[str, Any]]] = mapped_column(JSON, nullable=False)
    proposed_diff_json: Mapped[dict[str, Any]] = mapped_column(JSON, nullable=False)
    continuity_snapshot_json: Mapped[dict[str, Any]] = mapped_column(JSON, nullable=False)
    selected_outfit_ids_json: Mapped[list[str]] = mapped_column(JSON, default=list, nullable=False)
    storyboard_path: Mapped[str | None] = mapped_column(String(512), nullable=True)
    video_url: Mapped[str | None] = mapped_column(String(512), nullable=True)
    committed_at: Mapped[dt.datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True), default=_utcnow, nullable=False)
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, onupdate=_utcnow, nullable=False
    )

    character: Mapped[CharacterRecord] = relationship(back_populates="entries")
    render_jobs: Mapped[list[RenderJobRecord]] = relationship(
        back_populates="entry", cascade="all, delete-orphan"
    )


class RenderJobRecord(Base):
    __tablename__ = "render_jobs"

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=_new_uuid)
    entry_id: Mapped[str] = mapped_column(ForeignKey("diary_entries.id", ondelete="CASCADE"), index=True)
    backend: Mapped[str] = mapped_column(String(32), default="mock", nullable=False)
    status: Mapped[str] = mapped_column(String(32), default="queued", nullable=False)
    progress: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    stage_message: Mapped[str] = mapped_column(String(255), default="排队中", nullable=False)
    output_video_url: Mapped[str | None] = mapped_column(String(512), nullable=True)
    error_message: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True), default=_utcnow, nullable=False)
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, onupdate=_utcnow, nullable=False
    )

    entry: Mapped[DiaryEntryRecord] = relationship(back_populates="render_jobs")


class CharacterAssetJobRecord(Base):
    __tablename__ = "character_asset_jobs"

    id: Mapped[str] = mapped_column(String(64), primary_key=True, default=_new_uuid)
    character_id: Mapped[str] = mapped_column(ForeignKey("characters.id", ondelete="CASCADE"), index=True)
    job_type: Mapped[str] = mapped_column(String(32), default="expressions", nullable=False)
    target_keys_json: Mapped[list[str]] = mapped_column(JSON, default=list, nullable=False)
    backend: Mapped[str] = mapped_column(String(32), default="mock", nullable=False)
    status: Mapped[str] = mapped_column(String(32), default="queued", nullable=False)
    progress: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    stage_message: Mapped[str] = mapped_column(String(255), default="排队中", nullable=False)
    result_json: Mapped[dict[str, Any]] = mapped_column(JSON, default=dict, nullable=False)
    error_message: Mapped[str | None] = mapped_column(Text, nullable=True)
    created_at: Mapped[dt.datetime] = mapped_column(DateTime(timezone=True), default=_utcnow, nullable=False)
    updated_at: Mapped[dt.datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, onupdate=_utcnow, nullable=False
    )

    character: Mapped[CharacterRecord] = relationship(back_populates="asset_jobs")
