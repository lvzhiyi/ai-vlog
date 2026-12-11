"""每日草稿生成、脚本编辑、触发渲染与手动提交日记路由。"""
from __future__ import annotations

import copy
import datetime as dt

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, Request, status
from starlette.responses import FileResponse
from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from app.config import Settings, get_settings
from app.db import SessionLocal, get_db
from app.models import CharacterRecord, DiaryEntryRecord, RenderJobRecord
from app.routers.characters import serialize_character_detail
from app.schemas import (
    CommitEntryRequest,
    CommitEntryResponse,
    DiaryEntryResponse,
    DiaryEntryUpdateRequest,
    DraftCreateRequest,
    RenderJobResponse,
    RenderTriggerRequest,
)
from app.services.continuity import apply_continuity_diff
from app.services.director import DirectorService
from app.services.render_router import execute_keyframes_job, execute_render_job

router = APIRouter(tags=["entries"])


@router.api_route("/entries/{entry_id}/preview.mp4", methods=["GET", "HEAD"])
def preview_video(entry_id: str, db: Session = Depends(get_db), settings: Settings = Depends(get_settings)) -> FileResponse:
    entry = db.get(DiaryEntryRecord, entry_id)
    if not entry or not entry.video_url:
        raise HTTPException(404, "成片尚未生成")
    path = (settings.exports_dir / entry.id / "preview.mp4").resolve()
    if not path.is_relative_to(settings.exports_dir.resolve()) or not path.is_file():
        raise HTTPException(404, "成片文件不存在，请重新生成")
    return FileResponse(path, media_type="video/mp4", headers={"Cache-Control": "no-cache"})


@router.get("/entries/{entry_id}/keyframes/{shot_index}.png")
def keyframe_image(
    entry_id: str,
    shot_index: int,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> FileResponse:
    if shot_index < 1 or shot_index > 99:
        raise HTTPException(404, "分镜首帧不存在")
    entry = db.get(DiaryEntryRecord, entry_id)
    if not entry:
        raise HTTPException(404, "日记条目不存在")
    path = (settings.exports_dir / entry.id / "keyframes" / f"shot_{shot_index:02d}.png").resolve()
    if not path.is_relative_to(settings.exports_dir.resolve()) or not path.is_file():
        raise HTTPException(404, "分镜首帧尚未生成")
    return FileResponse(path, media_type="image/png", headers={"Cache-Control": "no-cache"})


def serialize_entry(entry: DiaryEntryRecord) -> DiaryEntryResponse:
    return DiaryEntryResponse(
        id=entry.id,
        character_id=entry.character_id,
        day_index=entry.day_index,
        entry_date=entry.entry_date,
        title=entry.title,
        user_input=entry.user_input,
        status=entry.status,
        shots=entry.shots_json,
        proposed_diff=entry.proposed_diff_json,
        continuity_snapshot=entry.continuity_snapshot_json,
        selected_outfit_ids=entry.selected_outfit_ids_json,
        storyboard_path=entry.storyboard_path,
        video_url=entry.video_url,
        committed_at=entry.committed_at,
        created_at=entry.created_at,
        updated_at=entry.updated_at,
    )


def serialize_job(job: RenderJobRecord) -> RenderJobResponse:
    return RenderJobResponse(
        id=job.id,
        entry_id=job.entry_id,
        backend=job.backend,
        status=job.status,
        progress=job.progress,
        stage_message=job.stage_message,
        output_video_url=job.output_video_url,
        error_message=job.error_message,
        created_at=job.created_at,
        updated_at=job.updated_at,
    )


@router.get("/characters/{character_id}/entries", response_model=list[DiaryEntryResponse])
def list_entries(character_id: str, db: Session = Depends(get_db)) -> list[DiaryEntryResponse]:
    character = db.get(CharacterRecord, character_id)
    if not character:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")
    rows = db.scalars(
        select(DiaryEntryRecord)
        .where(DiaryEntryRecord.character_id == character_id)
        .order_by(DiaryEntryRecord.day_index.desc(), DiaryEntryRecord.created_at.desc())
    ).all()
    return [serialize_entry(row) for row in rows]


@router.post(
    "/characters/{character_id}/entries/draft",
    response_model=DiaryEntryResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_entry_draft(
    character_id: str,
    payload: DraftCreateRequest,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> DiaryEntryResponse:
    character = db.get(CharacterRecord, character_id)
    if not character:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="角色不存在")

    snapshot = copy.deepcopy(character.continuity_state_json)
    if payload.weather_override is not None:
        snapshot["environment_state"]["weather"] = payload.weather_override
    if payload.temperature_override is not None:
        snapshot["environment_state"]["temperature_c"] = payload.temperature_override

    director = DirectorService(settings)
    director_output = director.generate_draft(
        state=snapshot,
        mode=payload.mode,
        user_input=payload.user_input,
        selected_item_ids=payload.selected_item_ids,
        target_duration_sec=payload.target_duration_sec,
    )

    entry = DiaryEntryRecord(
        character_id=character.id,
        day_index=int(snapshot["current_day_index"]),
        entry_date=str(snapshot["environment_state"]["current_date"]),
        title=str(director_output.get("vlog_title") or f"第{snapshot['current_day_index']}天日记"),
        user_input=payload.user_input.strip(),
        status="draft",
        shots_json=director_output.get("shots") or [],
        proposed_diff_json=director_output.get("continuity_diff") or {},
        continuity_snapshot_json=snapshot,
        selected_outfit_ids_json=director_output.get("selected_outfit_ids") or [],
    )
    db.add(entry)
    db.commit()
    db.refresh(entry)
    return serialize_entry(entry)


@router.get("/entries/{entry_id}", response_model=DiaryEntryResponse)
def get_entry(entry_id: str, db: Session = Depends(get_db)) -> DiaryEntryResponse:
    entry = db.get(DiaryEntryRecord, entry_id)
    if not entry:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="日记条目不存在")
    return serialize_entry(entry)


@router.put("/entries/{entry_id}", response_model=DiaryEntryResponse)
def update_entry_draft(
    entry_id: str,
    payload: DiaryEntryUpdateRequest,
    db: Session = Depends(get_db),
) -> DiaryEntryResponse:
    entry = db.get(DiaryEntryRecord, entry_id)
    if not entry:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="日记条目不存在")
    if entry.status == "committed":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="已提交写入记忆的日记不可再修改")

    if payload.title is not None:
        entry.title = payload.title
    if payload.selected_outfit_ids is not None:
        entry.selected_outfit_ids_json = payload.selected_outfit_ids
    if payload.shots is not None:
        entry.shots_json = [shot.model_dump() for shot in payload.shots]

    db.commit()
    db.refresh(entry)
    return serialize_entry(entry)


@router.post(
    "/entries/{entry_id}/keyframes",
    response_model=RenderJobResponse,
    status_code=status.HTTP_202_ACCEPTED,
)
def trigger_entry_keyframes(
    entry_id: str,
    background_tasks: BackgroundTasks,
    request: Request,
    payload: RenderTriggerRequest | None = None,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> RenderJobResponse:
    entry = db.get(DiaryEntryRecord, entry_id)
    if not entry:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="日记条目不存在")
    if entry.status == "committed":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="已提交写入记忆的日记不可重绘首帧")

    backend_name = payload.backend if payload and payload.backend else settings.render_backend
    job = RenderJobRecord(
        entry_id=entry.id,
        backend=backend_name,
        status="queued",
        progress=5,
        stage_message="已加入首帧预览队列…",
    )
    db.add(job)
    db.commit()
    db.refresh(job)

    session_factory: sessionmaker[Session] = getattr(
        request.app.state, "session_factory", SessionLocal
    )
    background_tasks.add_task(
        execute_keyframes_job,
        job.id,
        entry.id,
        backend_name,
        settings,
        session_factory,
    )
    return serialize_job(job)


@router.post(
    "/entries/{entry_id}/render",
    response_model=RenderJobResponse,
    status_code=status.HTTP_202_ACCEPTED,
)
def trigger_entry_render(
    entry_id: str,
    background_tasks: BackgroundTasks,
    request: Request,
    payload: RenderTriggerRequest | None = None,
    db: Session = Depends(get_db),
    settings: Settings = Depends(get_settings),
) -> RenderJobResponse:
    entry = db.get(DiaryEntryRecord, entry_id)
    if not entry:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="日记条目不存在")

    backend_name = (payload.backend if payload and payload.backend else settings.render_backend)
    job = RenderJobRecord(
        entry_id=entry.id,
        backend=backend_name,
        status="queued",
        progress=5,
        stage_message="已加入渲染队列…",
    )
    entry.status = "rendering"
    db.add(job)
    db.commit()
    db.refresh(job)

    session_factory: sessionmaker[Session] = getattr(
        request.app.state, "session_factory", SessionLocal
    )
    background_tasks.add_task(
        execute_render_job,
        job.id,
        entry.id,
        backend_name,
        settings,
        session_factory,
    )
    return serialize_job(job)


@router.post("/entries/{entry_id}/commit", response_model=CommitEntryResponse)
def commit_entry_continuity(
    entry_id: str,
    payload: CommitEntryRequest | None = None,
    db: Session = Depends(get_db),
) -> CommitEntryResponse:
    entry = db.get(DiaryEntryRecord, entry_id)
    if not entry:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="日记条目不存在")
    if entry.status == "committed":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="该日记的记忆增量已提交，不能重复写入")

    character = db.get(CharacterRecord, entry.character_id)
    if not character:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="关联角色不存在")

    if (
        payload is not None
        and payload.expected_diary_version is not None
        and payload.expected_diary_version != character.diary_version
    ):
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"角色日记版本已更新（当前 v{character.diary_version}，请求 v{payload.expected_diary_version}），请刷新后复核再提交",
        )

    director_payload = {
        "day_index": entry.day_index,
        "vlog_title": entry.title,
        "selected_outfit_ids": entry.selected_outfit_ids_json,
        "continuity_diff": entry.proposed_diff_json,
    }
    next_state = apply_continuity_diff(character.continuity_state_json, director_payload)

    character.continuity_state_json = next_state
    character.diary_version += 1
    entry.status = "committed"
    entry.committed_at = dt.datetime.now(dt.timezone.utc)

    db.commit()
    db.refresh(character)
    db.refresh(entry)
    return CommitEntryResponse(
        entry=serialize_entry(entry),
        character=serialize_character_detail(character),
    )
