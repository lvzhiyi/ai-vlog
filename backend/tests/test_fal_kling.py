import json
from pathlib import Path

import httpx
import pytest

from workers.config import Settings
from workers.services import fal_kling as fal, shot_video
from workers.services.mock_frames import _write_mock_keyframe_png

HTTP_CLIENT = httpx.Client
SAMPLE = Path(__file__).resolve().parents[1] / "workers/assets/mock_preview.mp4"


@pytest.fixture
def settings(tmp_path):
    return Settings(video_provider="fal_kling", video_model="", fal_key="test-only", tts_provider="mock",
                    shot_cache_dir=tmp_path / "cache")


@pytest.fixture
def adapter(tmp_path, settings):
    image = tmp_path / "frame.png"
    _write_mock_keyframe_png(image, 1)
    request = dict(image=str(image), model=fal.MODEL, shot="01", duration=6,
                   motion="{actor} turns", prompt="in a park")
    store = shot_video.LocalShotStore(settings.shot_cache_dir / "entry")

    def run():
        shot_video.adapter_render("", request, store, "abc", tmp_path / "out.mp4", fal=settings)
    return run, store


def mock_http(monkeypatch, handler):
    monkeypatch.setattr(httpx, "Client", lambda **kw: HTTP_CLIENT(transport=httpx.MockTransport(handler), **kw))


def test_poll_resume_and_private_download(adapter, monkeypatch):
    run, store = adapter
    phases = iter([None, "IN_QUEUE", "IN_PROGRESS", "COMPLETED"])
    posts = []

    def handle(req):
        if req.url.host == "v3.fal.media":
            assert "authorization" not in req.headers
            return httpx.Response(200, content=SAMPLE.read_bytes())
        assert req.headers["authorization"] == "Key test-only"
        if req.method == "POST":
            assert str(req.url) == fal.QUEUE + fal.MODEL
            body = json.loads(req.content)
            assert body["duration"] == "10" and body["generate_audio"] is False
            assert body["start_image_url"].startswith("data:image/png;base64,")
            assert "{actor}" not in body["prompt"]
            posts.append(body)
            return httpx.Response(200, json={"request_id": "job-1"})
        if req.url.path.endswith("/status"):
            phase = next(phases)
            if not phase:
                raise httpx.ReadTimeout("network")
            return httpx.Response(200, json={"status": phase})
        assert req.url.path == "/fal-ai/kling-video/requests/job-1"
        return httpx.Response(200, json={"video": {"url": "https://v3.fal.media/test.mp4"}})

    mock_http(monkeypatch, handle)
    monkeypatch.setattr(shot_video.time, "sleep", lambda _: None)
    with pytest.raises(RuntimeError):
        run()
    assert store.load("abc")["task_id"] == "job-1"
    run()
    assert len(posts) == 1 and store.load("abc")["status"] == "succeeded"
    assert store.load("abc")["cost"] is None


def test_lost_response_blocks_rebilling(adapter, monkeypatch):
    run, store = adapter
    def timeout(req):
        raise httpx.ReadTimeout("unknown")
    mock_http(monkeypatch, timeout)
    with pytest.raises(RuntimeError):
        run()
    assert store.load("abc")["status"] == "submitting"
    mock_http(monkeypatch, lambda _: pytest.fail("duplicate submission"))
    with pytest.raises(RuntimeError, match="结果不明"):
        run()


def test_rejected_and_failed(adapter, monkeypatch):
    run, store = adapter
    mock_http(monkeypatch, lambda _: httpx.Response(401))
    with pytest.raises(fal.Rejected):
        run()
    assert store.load("abc")["status"] == "failed"
    mock_http(monkeypatch, lambda req: httpx.Response(200, json=(
        {"request_id": "job"} if req.method == "POST" else {"status": "COMPLETED", "error": "failed"})))
    with pytest.raises(RuntimeError, match="生成失败"):
        run()
    assert store.load("abc")["attempt"] == 2


def test_validation(tmp_path):
    assert [fal.duration(n) for n in [1, 5, 5.1, 10]] == ["5", "5", "10", "10"]
    with pytest.raises(ValueError):
        fal.duration(11)
    with pytest.raises(ValueError, match="FAL_KEY"):
        fal.check_config(Settings(fal_key="", video_model=""))
    for url in ["https://fal.media.example.org/file", "http://v3.fal.media/file", "https://a@v3.fal.media/file"]:
        with pytest.raises(RuntimeError):
            fal.download(None, url, tmp_path / "test.mp4")


def test_studio_fal_roundtrip(tmp_path, settings, monkeypatch):
    import os
    from workers import config
    from workers.services.local_studio import render_preview
    if not os.getenv("TEST_STUDIO_ENGINE_DIR"):
        pytest.skip("requires Studio Engine")
    monkeypatch.setattr(config, "get_settings", lambda: settings)
    def handle(req):
        if req.method == "POST":
            return httpx.Response(200, json={"request_id": "test"})
        if req.url.host == "v3.fal.media":
            return httpx.Response(200, content=SAMPLE.read_bytes())
        if req.url.path.endswith("/status"):
            return httpx.Response(200, json={"status": "COMPLETED"})
        return httpx.Response(200, json={"video": {"url": "https://v3.fal.media/file.mp4"}})
    mock_http(monkeypatch, handle)
    destination = tmp_path / "entry"
    _write_mock_keyframe_png(destination / "keyframes/shot_01.png", 1)
    board = {"title": "test", "shots": [{"id": 1, "image": "sky", "line": "", "duration": 1}]}
    engine = Path(os.environ["TEST_STUDIO_ENGINE_DIR"])
    assert render_preview(engine, board, destination) == [1]
    assert shot_video.valid_clip(destination / "preview.mp4")
    mock_http(monkeypatch, lambda _: pytest.fail("cache miss"))
    assert render_preview(engine, board, destination) == [1]


def test_recover_uncertain_job(settings, monkeypatch):
    from scripts import recover_fal
    monkeypatch.setattr(recover_fal, "get_settings", lambda: settings)
    store = shot_video.LocalShotStore(settings.shot_cache_dir / "entry")
    key = "a" * 64
    store.save(key, {"provider": "fal_kling", "status": "submitting"})
    recover_fal.recover("entry", key, "job-1")
    assert store.load(key)["task_id"] == "job-1"
    with pytest.raises(ValueError):
        recover_fal.recover("entry", key, confirmed_absent=True)
