"""角色 4 张情感定妆照矩阵（日常 / 开心 / 吐槽 / 委屈）异步生成与单张重抽服务。"""
from __future__ import annotations

import copy
import datetime as dt
from sqlalchemy.orm import Session, sessionmaker

from app.config import Settings
from app.models import CharacterAssetJobRecord, CharacterRecord
from app.services.expression_media import EXPRESSION_ORDER, EXPRESSION_SPECS, render_expression_sheets


def _update_asset_job(
    session_factory: sessionmaker[Session],
    job_id: str,
    *,
    status: str = "running",
    progress: int,
    stage_message: str,
) -> None:
    with session_factory() as db:
        job = db.get(CharacterAssetJobRecord, job_id)
        if job:
            job.status = status
            job.progress = progress
            job.stage_message = stage_message
            db.commit()


def execute_expressions_job(
    job_id: str,
    character_id: str,
    target_emotions: list[str],
    backend_name: str,
    settings: Settings,
    session_factory: sessionmaker[Session],
) -> None:
    """后台任务：为角色批量生成或单张重抽喜怒哀乐情感定妆照。"""
    normalized_targets = [e for e in target_emotions if e in EXPRESSION_SPECS]
    if not normalized_targets:
        normalized_targets = list(EXPRESSION_ORDER)

    try:
        with session_factory() as db:
            record = db.get(CharacterRecord, character_id)
            if not record:
                raise ValueError("角色不存在")
            state_snapshot = copy.deepcopy(record.continuity_state_json)

        _update_asset_job(
            session_factory,
            job_id,
            progress=15,
            stage_message=f"正在准备 {len(normalized_targets)} 张角色情感定妆照…",
        )

        saved_entries = render_expression_sheets(
            settings, job_id, character_id, state_snapshot, normalized_targets, backend_name,
            lambda pct, msg: _update_asset_job(session_factory, job_id, progress=pct, stage_message=msg),
        )
        now_iso = dt.datetime.now(dt.timezone.utc).isoformat()

        with session_factory() as db:
            record = db.get(CharacterRecord, character_id)
            job = db.get(CharacterAssetJobRecord, job_id)
            if not record:
                raise ValueError("角色不存在")
            state = copy.deepcopy(record.continuity_state_json)
            anchors = state.setdefault("core_profile", {}).setdefault("visual_anchors", {})
            sheets = dict(anchors.get("expression_sheets") or {})
            sheets.update(saved_entries)
            anchors["expression_sheets"] = sheets
            state["last_updated_at"] = now_iso
            record.continuity_state_json = state
            record.diary_version += 1

            if job:
                job.status = "completed"
                job.progress = 100
                job.stage_message = f"已完成 {len(saved_entries)} 张情感定妆照"
                job.result_json = {"expression_sheets": saved_entries}
            db.commit()
    except Exception as exc:  # pragma: no cover - defensive persistence
        with session_factory() as db:
            job = db.get(CharacterAssetJobRecord, job_id)
            if job:
                job.status = "failed"
                job.stage_message = "情感定妆照生成失败"
                job.error_message = str(exc)
                db.commit()
