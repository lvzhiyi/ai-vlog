"""三层混合算力渲染路由器（Mock 预览与本机 ai-studio 实验适配器，支持两段式首帧预览）。"""
from __future__ import annotations

import copy
import json
import shutil
import tempfile
from abc import ABC, abstractmethod
from pathlib import Path
from typing import Any

from sqlalchemy.orm import Session, sessionmaker

from app.config import Settings
from app.models import DiaryEntryRecord, RenderJobRecord
from app.services.mock_frames import _fallback_solid_png_bytes, _write_mock_keyframe_png
from app.services.continuity import export_to_ai_studio_storyboard


def _update_job_progress(
    session_factory: sessionmaker[Session],
    job_id: str,
    progress: int,
    stage_message: str,
) -> None:
    with session_factory() as db:
        job = db.get(RenderJobRecord, job_id)
        if job:
            job.status = "running"
            job.progress = progress
            job.stage_message = stage_message
            db.commit()


class BaseRenderProvider(ABC):
    name: str

    @abstractmethod
    def render_keyframes(
        self,
        job_id: str,
        entry_id: str,
        storyboard: dict[str, Any],
        storyboard_path: Path,
        session_factory: sessionmaker[Session],
    ) -> list[int]:
        """生成分镜首帧预览图，返回已生成的 shot_index 列表。"""

    @abstractmethod
    def render(
        self,
        job_id: str,
        entry_id: str,
        storyboard: dict[str, Any],
        storyboard_path: Path,
        session_factory: sessionmaker[Session],
    ) -> str:
        """执行完整视频渲染并返回可访问的视频地址或本地路径。"""


class MockRenderProvider(BaseRenderProvider):
    name = "mock"

    def render_keyframes(
        self,
        job_id: str,
        entry_id: str,
        storyboard: dict[str, Any],
        storyboard_path: Path,
        session_factory: sessionmaker[Session],
    ) -> list[int]:
        _update_job_progress(session_factory, job_id, 30, "正在构思镜头构图与机位…")
        shots = storyboard.get("shots") or []
        keyframes_dir = storyboard_path.parent / "keyframes"
        generated: list[int] = []
        for idx, shot in enumerate(shots, 1):
            try:
                shot_id = int(shot.get("id", idx))
            except (TypeError, ValueError):
                shot_id = idx
            _write_mock_keyframe_png(keyframes_dir / f"shot_{shot_id:02d}.png", shot_id)
            generated.append(shot_id)
        _update_job_progress(session_factory, job_id, 85, "正在输出 9:16 分镜首帧预览…")
        return generated

    def render(
        self,
        job_id: str,
        entry_id: str,
        storyboard: dict[str, Any],
        storyboard_path: Path,
        session_factory: sessionmaker[Session],
    ) -> str:
        stages = [
            (25, "角色正在整理仪容与找手机机位…"),
            (60, "正在合成口语旁白与第一视角空镜…"),
            (90, "正在叠加手机镜头颗粒与软字幕…"),
        ]
        for progress, message in stages:
            _update_job_progress(session_factory, job_id, progress, message)

        # 若尚未提前生成首帧预览，则在模拟渲染时顺带补齐
        keyframes_dir = storyboard_path.parent / "keyframes"
        for idx, shot in enumerate(storyboard.get("shots") or [], 1):
            try:
                shot_id = int(shot.get("id", idx))
            except (TypeError, ValueError):
                shot_id = idx
            kf = keyframes_dir / f"shot_{shot_id:02d}.png"
            if not kf.is_file():
                _write_mock_keyframe_png(kf, shot_id)

        manifest_path = storyboard_path.parent / "mock_render_manifest.json"
        manifest_path.write_text(
            json.dumps(
                {
                    "entry_id": entry_id,
                    "title": storyboard.get("title"),
                    "shot_count": len(storyboard.get("shots") or []),
                    "aspect_ratio": "9:16",
                    "mode": "mock_preview",
                },
                ensure_ascii=False,
                indent=2,
            ),
            encoding="utf-8",
        )
        sample = Path(__file__).resolve().parents[1] / "assets" / "mock_preview.mp4"
        with tempfile.TemporaryDirectory(dir=storyboard_path.parent) as staging:
            staged = Path(staging) / "preview.mp4"
            shutil.copyfile(sample, staged)
            staged.replace(storyboard_path.parent / "preview.mp4")
        return f"/api/v1/entries/{entry_id}/preview.mp4"


class LocalAiStudioRenderProvider(BaseRenderProvider):
    name = "ai_studio"

    def __init__(self, engine_dir: str) -> None:
        self.engine_dir = Path(engine_dir)

    def render_keyframes(
        self,
        job_id: str,
        entry_id: str,
        storyboard: dict[str, Any],
        storyboard_path: Path,
        session_factory: sessionmaker[Session],
    ) -> list[int]:
        _update_job_progress(session_factory, job_id, 15, "正在连接本机 ComfyUI 绘制首帧…")
        from app.services.local_studio import render_keyframes

        return render_keyframes(
            self.engine_dir,
            storyboard,
            storyboard_path.parent,
            on_progress=lambda pct, msg: _update_job_progress(session_factory, job_id, pct, msg),
        )

    def render(
        self,
        job_id: str,
        entry_id: str,
        storyboard: dict[str, Any],
        storyboard_path: Path,
        session_factory: sessionmaker[Session],
    ) -> str:
        _update_job_progress(
            session_factory, job_id, 20, "正在调用本机 ai-studio 引擎执行出图与图生视频…"
        )
        from app.services.local_studio import render_preview

        render_preview(
            self.engine_dir,
            storyboard,
            storyboard_path.parent,
            on_progress=lambda pct, msg: _update_job_progress(session_factory, job_id, pct, msg),
        )
        return f"/api/v1/entries/{entry_id}/preview.mp4"


class RenderRouter:
    def __init__(self, settings: Settings) -> None:
        self.settings = settings

    def get_provider(self, backend_override: str | None = None) -> BaseRenderProvider:
        backend = backend_override or self.settings.render_backend
        if backend == "ai_studio":
            return LocalAiStudioRenderProvider(self.settings.ai_studio_engine_dir)
        return MockRenderProvider()

    def prepare_storyboard_file(
        self,
        entry: DiaryEntryRecord,
    ) -> tuple[dict[str, Any], Path]:
        director_output = {
            "day_index": entry.day_index,
            "vlog_title": entry.title,
            "selected_outfit_ids": entry.selected_outfit_ids_json,
            "shots": entry.shots_json,
        }
        voice = (
            entry.continuity_snapshot_json.get("core_profile", {})
            .get("voice_anchor", {})
            .get("voice_id")
            or "Vivian"
        )
        storyboard = export_to_ai_studio_storyboard(
            entry.continuity_snapshot_json,
            director_output,
            default_voice=voice,
            assets_dir=self.settings.assets_dir,
        )
        out_dir = self.settings.exports_dir / entry.id
        out_dir.mkdir(parents=True, exist_ok=True)
        storyboard_path = out_dir / "studio_storyboard.json"
        storyboard_path.write_text(
            json.dumps(storyboard, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        return storyboard, storyboard_path


def _attach_existing_keyframe_urls(entry: DiaryEntryRecord, export_dir: Path) -> None:
    keyframes_dir = export_dir / "keyframes"
    if not keyframes_dir.is_dir():
        return
    updated_shots = copy.deepcopy(entry.shots_json or [])
    changed = False
    for idx, shot in enumerate(updated_shots, 1):
        try:
            shot_id = int(shot.get("shot_index", idx))
        except (TypeError, ValueError):
            shot_id = idx
        if (keyframes_dir / f"shot_{shot_id:02d}.png").is_file():
            url = f"/api/v1/entries/{entry.id}/keyframes/{shot_id}.png"
            if shot.get("keyframe_url") != url:
                shot["keyframe_url"] = url
                changed = True
    if changed:
        entry.shots_json = updated_shots


def execute_keyframes_job(
    job_id: str,
    entry_id: str,
    backend_name: str,
    settings: Settings,
    session_factory: sessionmaker[Session],
) -> None:
    """后台任务：仅生成分镜首帧预览图并写回各镜头 keyframe_url。"""
    router = RenderRouter(settings)
    try:
        with session_factory() as db:
            entry = db.get(DiaryEntryRecord, entry_id)
            if not entry:
                raise ValueError(f"DiaryEntry {entry_id} 不存在")
            storyboard, storyboard_path = router.prepare_storyboard_file(entry)
            entry.storyboard_path = str(storyboard_path)
            db.commit()

        provider = router.get_provider(backend_name)
        provider.render_keyframes(job_id, entry_id, storyboard, storyboard_path, session_factory)

        with session_factory() as db:
            job = db.get(RenderJobRecord, job_id)
            entry = db.get(DiaryEntryRecord, entry_id)
            if entry:
                _attach_existing_keyframe_urls(entry, storyboard_path.parent)
            if job:
                job.status = "completed"
                job.progress = 100
                job.stage_message = "分镜首帧预览已生成"
            db.commit()
    except Exception as exc:  # pragma: no cover - defensive failure persistence
        with session_factory() as db:
            job = db.get(RenderJobRecord, job_id)
            if job:
                job.status = "failed"
                job.stage_message = "首帧预览生成异常"
                job.error_message = str(exc)
            db.commit()


def execute_render_job(
    job_id: str,
    entry_id: str,
    backend_name: str,
    settings: Settings,
    session_factory: sessionmaker[Session],
) -> None:
    """后台任务执行入口：导出分镜、调用对应渲染后端并更新任务/日记状态。"""
    router = RenderRouter(settings)
    try:
        with session_factory() as db:
            entry = db.get(DiaryEntryRecord, entry_id)
            if not entry:
                raise ValueError(f"DiaryEntry {entry_id} 不存在")
            storyboard, storyboard_path = router.prepare_storyboard_file(entry)
            entry.storyboard_path = str(storyboard_path)
            entry.status = "rendering"
            db.commit()

        provider = router.get_provider(backend_name)
        video_url = provider.render(job_id, entry_id, storyboard, storyboard_path, session_factory)

        with session_factory() as db:
            job = db.get(RenderJobRecord, job_id)
            entry = db.get(DiaryEntryRecord, entry_id)
            if job:
                job.status = "completed"
                job.progress = 100
                job.stage_message = "渲染完成，可以回看并确认写入角色日记"
                job.output_video_url = video_url
            if entry:
                _attach_existing_keyframe_urls(entry, storyboard_path.parent)
                entry.video_url = video_url
                if entry.status != "committed":
                    entry.status = "rendered"
            db.commit()
    except Exception as exc:  # pragma: no cover - defensive failure persistence
        with session_factory() as db:
            job = db.get(RenderJobRecord, job_id)
            entry = db.get(DiaryEntryRecord, entry_id)
            if job:
                job.status = "failed"
                job.stage_message = "渲染遇到异常"
                job.error_message = str(exc)
            if entry and entry.status == "rendering":
                entry.status = "draft"
            db.commit()
