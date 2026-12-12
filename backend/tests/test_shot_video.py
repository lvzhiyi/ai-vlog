import json
import shutil
from pathlib import Path

import pytest

from workers.config import Settings
from workers.services import shot_video as video

SAMPLE = Path(__file__).resolve().parents[1] / "workers/assets/mock_preview.mp4"
pytestmark = pytest.mark.skipif(not shutil.which("ffmpeg"), reason="requires ffmpeg")


@pytest.fixture
def stage(tmp_path):
    store = video.LocalShotStore(tmp_path / "cache")
    (tmp_path / "config.toml").write_text("[i2v]")
    board = {"shots": [{"id": i, "image": "sky"} for i in [1, 2]]}
    settings = Settings(video_provider="studio", ai_studio_engine_dir=str(tmp_path), video_model="test")

    def run(name, callback=None):
        out = tmp_path / name
        (out / "images").mkdir(parents=True)
        rows = []
        for i in ("01", "02"):
            (out / "images" / f"{i}.png").write_bytes(b"test")
            rows.append({"name": i, "duration": 1})
        (out / "timeline.json").write_text(json.dumps(rows))
        video.generate_clips(board, out, settings, store, callback)
        return out / "clips"

    return run, settings, store


def test_local_retry_and_invalidation(stage, tmp_path):
    run, settings, store = stage

    def interrupted(stage):
        assert stage == "i2v"
        shutil.copyfile(SAMPLE, tmp_path / "first/clips/01.mp4")
        raise RuntimeError("interrupted")

    with pytest.raises(RuntimeError, match="interrupted"):
        run("first", interrupted)

    def finish(stage):
        assert (tmp_path / "retry/clips/01.mp4").is_file()
        shutil.copyfile(SAMPLE, tmp_path / "retry/clips/02.mp4")

    run("retry", finish)
    run("cached")
    next(store.root.glob("*.mp4")).write_bytes(b"broken")
    with pytest.raises(RuntimeError, match="片段"):
        run("broken", lambda stage: None)
    (tmp_path / "config.toml").write_text("[i2v]\nseed=3")
    with pytest.raises(RuntimeError, match="片段"):
        run("changed", lambda stage: None)
    assert not list((tmp_path / "changed/clips").glob("*.mp4"))


def test_adapter_resume_and_cost(stage, monkeypatch):
    run, settings, store = stage
    settings.video_provider = "adapter"
    submitted = []
    polls = []

    def adapter(command, request):
        if request["action"] == "submit":
            submitted.append(request["shot"])
            assert request["prompt"] == "sky"
            return {"task_id": request["shot"]}
        polls.append(request["task_id"])
        if len(polls) == 1:
            raise TimeoutError()
        shutil.copyfile(SAMPLE, request["output"])
        return {"status": "succeeded", "cost": 0.25, "currency": "USD"}

    monkeypatch.setattr(video, "invoke", adapter)
    with pytest.raises(TimeoutError):
        run("first")
    run("retry")
    run("cached")
    assert submitted == ["01", "02"]
    assert polls == ["01", "01", "02"]
    assert sum(json.loads(p.read_text())["cost"] for p in store.root.glob("*.json")) == 0.5
    settings.video_model = "new"
    run("changed")
    assert submitted == ["01", "02"] * 2


def test_lost_submit_response_reuses_request_id(stage, monkeypatch):
    run, settings, _ = stage
    settings.video_provider = "adapter"
    ids = []

    def lost(command, request):
        ids.append(request["request_id"])
        raise TimeoutError()

    monkeypatch.setattr(video, "invoke", lost)
    for name in ["first", "retry"]:
        with pytest.raises(TimeoutError):
            run(name)
    assert ids[0] == ids[1]


def test_real_studio_silent_round_trip(tmp_path, monkeypatch):
    """Opt in with an installed Studio. No GPU, accounts or network needed."""
    import os
    from workers import config
    from workers.services.local_studio import render_preview
    from workers.services.mock_frames import _write_mock_keyframe_png

    if not os.getenv("TEST_STUDIO_ENGINE_DIR"):
        pytest.skip("set TEST_STUDIO_ENGINE_DIR to exercise Studio CLI")
    engine = Path(os.environ["TEST_STUDIO_ENGINE_DIR"])
    adapter = tmp_path / "adapter"
    adapter.write_text("""#!/usr/bin/env python3
import json, os, shutil, sys
request = json.load(sys.stdin)
if request['action'] == 'submit':
    print(json.dumps({'task_id': 'fixture'}))
else:
    shutil.copyfile(os.environ['VLOG_VIDEO_FIXTURE'], request['output'])
    print(json.dumps({'status': 'succeeded'}))
""")
    adapter.chmod(0o700)
    monkeypatch.setenv("VLOG_VIDEO_FIXTURE", str(SAMPLE))
    settings = Settings(video_provider="adapter", video_adapter=str(adapter), video_model="fixture",
                        shot_cache_dir=tmp_path / "cache", tts_provider="mock")
    monkeypatch.setattr(config, "get_settings", lambda: settings)
    destination = tmp_path / "entry"
    _write_mock_keyframe_png(destination / "keyframes/shot_01.png", 1)
    board = {"title": "test", "shots": [{"id": 1, "image": "sky", "line": "", "duration": 1}]}
    assert render_preview(engine, board, destination) == [1]
    assert video.valid_clip(destination / "preview.mp4")
    monkeypatch.setattr(video, "invoke", lambda *_: pytest.fail("cache miss"))
    assert render_preview(engine, board, destination) == [1]
