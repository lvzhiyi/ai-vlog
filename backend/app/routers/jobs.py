"""渲染任务状态查询路由。"""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from app.db import get_db
from app.models import RenderJobRecord
from app.routers.entries import serialize_job
from app.schemas import RenderJobResponse

router = APIRouter(prefix="/jobs", tags=["jobs"])


@router.get("/{job_id}", response_model=RenderJobResponse)
def get_render_job(job_id: str, db: Session = Depends(get_db)) -> RenderJobResponse:
    job = db.get(RenderJobRecord, job_id)
    if not job:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="渲染任务不存在")
    return serialize_job(job)
