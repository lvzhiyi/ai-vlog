"""v1.2 角色 IP 孵化、4 张情感定妆照与云端 TTS 试听全链路测试。"""
from __future__ import annotations

import io
import json
import sys
import time
import wave
from pathlib import Path
from types import SimpleNamespace

from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from app.config import Settings, get_settings  # noqa: E402
from app.db import get_db  # noqa: E402
from app.main import create_app  # noqa: E402
from app.services.continuity import export_to_ai_studio_storyboard  # noqa: E402
from app.services.tts_service import TTSService  # noqa: E402


def _make_client(tmp_path: Path, **setting_overrides) -> TestClient:
    db_file = tmp_path / "test_char_ip.db"
    db_url = f"sqlite:///{db_file.as_posix()}"
    engine = create_engine(
        db_url,
        connect_args={"check_same_thread": False},
        future=True,
    )
    session_factory = sessionmaker(
        bind=engine, autoflush=False, autocommit=False, expire_on_commit=False
    )
    settings = Settings(
        database_url=db_url,
        director_mode="mock",
        render_backend="mock",
        tts_provider="mock",
        exports_dir=tmp_path / "exports",
        assets_dir=tmp_path / "assets",
        weather_sync_enabled=False,
        **setting_overrides,
    )
    app = create_app(settings_override=settings, session_factory=session_factory)

    def override_get_db():
        db = session_factory()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db
    app.dependency_overrides[get_settings] = lambda: settings
    return TestClient(app)


def _tiny_wav_bytes() -> bytes:
    buf = io.BytesIO()
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(16000)
        wf.writeframes(b"\x01\x00" * 1600)
    return buf.getvalue()


def test_persona_archetypes_suggest_and_profile_update(tmp_path: Path) -> None:
    with _make_client(tmp_path) as client:
        health = client.get("/api/v1/health")
        assert health.status_code == 200
        assert health.json()["tts_provider"] == "mock"

        archetypes = client.get("/api/v1/characters/archetypes")
        assert archetypes.status_code == 200
        ids = [a["id"] for a in archetypes.json()]
        assert "relaxed_sarcastic" in ids
        assert "sunny_chatter" in ids

        suggest_resp = client.post(
            "/api/v1/characters/persona-suggest",
            json={
                "name": "陆晚星",
                "city": "杭州",
                "occupation": "独立甜品师",
                "persona_archetype": "sunny_chatter",
                "personality_axes": {"extroversion": 90, "warmth": 88, "chill": 60, "humor": 75},
                "inspiration": "总想把刚出炉的可颂拍给朋友看",
            },
        )
        assert suggest_resp.status_code == 200
        sug = suggest_resp.json()
        assert sug["persona_archetype"] == "sunny_chatter"
        assert "陆晚星" in sug["audition_line"]
        assert len(sug["catchphrases"]) >= 2

        create_resp = client.post(
            "/api/v1/characters",
            json={
                "name": "陆晚星",
                "city": "杭州",
                "occupation": "独立甜品师",
                "persona_archetype": sug["persona_archetype"],
                "personality_axes": sug["personality_axes"],
                "bio": sug["bio"],
                "personality_traits": sug["personality_traits"],
                "catchphrases": sug["catchphrases"],
                "tone_style": sug["tone_style"],
                "worldview_tags": sug["worldview_tags"],
                "appearance_prompt_tag": sug["appearance_prompt_tag"],
                "voice_id": sug["recommended_voice_id"],
                "voice_provider": "fish_audio",
                "voice_params": {"speed": 1.08, "pitch_semitones": 0.5, "emotion_intensity": 0.8},
            },
        )
        assert create_resp.status_code == 201
        created = create_resp.json()
        char_id = created["id"]
        prev_ver = created["diary_version"]
        core = created["continuity_state"]["core_profile"]
        assert core["persona_archetype"] == "sunny_chatter"
        assert core["personality_axes"]["extroversion"] == 90
        assert core["voice_anchor"]["params"]["speed"] == 1.08

        patch_resp = client.patch(
            f"/api/v1/characters/{char_id}/profile",
            json={
                "bio": "每天早上五点揉面团的可颂主理人",
                "catchphrases": ["出炉啦", "真的绝", "快来看"],
                "voice_id": "Nuan",
                "voice_params": {"speed": 0.94, "room_reverb": 0.35},
            },
        )
        assert patch_resp.status_code == 200
        patched = patch_resp.json()
        assert patched["diary_version"] == prev_ver + 1
        assert patched["voice_id"] == "Nuan"
        assert patched["continuity_state"]["core_profile"]["bio"] == "每天早上五点揉面团的可颂主理人"
        assert patched["continuity_state"]["core_profile"]["voice_anchor"]["params"]["speed"] == 0.94


def test_four_expression_sheets_generation_reroll_and_storyboard_match(tmp_path: Path) -> None:
    with _make_client(tmp_path) as client:
        create_resp = client.post(
            "/api/v1/characters",
            json={"name": "沈知意", "city": "成都", "occupation": "摄影师"},
        )
        assert create_resp.status_code == 201
        char_id = create_resp.json()["id"]

        # 上传一张合法 1x1 PNG 作为主头像，验证滤镜生成 4 张情绪照
        tiny_png = (
            b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01"
            b"\x08\x02\x00\x00\x00\x90wS\xde\x00\x00\x00\x0cIDATx\x9cc`\xf8\xcf\xc0\x00\x00\x03\x01\x01\x00"
            b"\x18\xdd\x8d\xb0\x00\x00\x00\x00IEND\xaeB`\x82"
        )
        up = client.put(
            f"/api/v1/characters/{char_id}/avatar",
            content=tiny_png,
            headers={"Content-Type": "image/png"},
        )
        assert up.status_code == 200

        gen_resp = client.post(f"/api/v1/characters/{char_id}/expressions/generate", json={})
        assert gen_resp.status_code == 202
        job_id = gen_resp.json()["id"]

        job_state = None
        for _ in range(30):
            poll = client.get(f"/api/v1/characters/{char_id}/asset-jobs/{job_id}")
            assert poll.status_code == 200
            job_state = poll.json()
            if job_state["status"] in {"completed", "failed"}:
                break
            time.sleep(0.05)

        assert job_state is not None
        assert job_state["status"] == "completed"
        detail = client.get(f"/api/v1/characters/{char_id}").json()
        sheets = detail["continuity_state"]["core_profile"]["visual_anchors"]["expression_sheets"]
        assert set(sheets.keys()) == {"neutral", "happy", "annoyed", "sad"}

        for key, item in sheets.items():
            img_resp = client.get(item["image_url"])
            assert img_resp.status_code == 200, f"{key} image not accessible"
            assert img_resp.content.startswith(b"\x89PNG")

        # 单张重抽 happy，保留其他 3 张不变
        old_neutral_url = sheets["neutral"]["image_url"]
        reroll_resp = client.post(
            f"/api/v1/characters/{char_id}/expressions/generate",
            json={"emotions": ["happy"]},
        )
        assert reroll_resp.status_code == 202
        reroll_job = client.get(
            f"/api/v1/characters/{char_id}/asset-jobs/{reroll_resp.json()['id']}"
        ).json()
        assert reroll_job["status"] == "completed"
        after_sheets = client.get(f"/api/v1/characters/{char_id}").json()["continuity_state"][
            "core_profile"
        ]["visual_anchors"]["expression_sheets"]
        assert set(after_sheets.keys()) == {"neutral", "happy", "annoyed", "sad"}
        assert after_sheets["neutral"]["image_url"] == old_neutral_url

        # 验证分镜导出按镜头 tts_emotion 匹配对应情感定妆照
        draft_resp = client.post(
            f"/api/v1/characters/{char_id}/entries/draft",
            json={"mode": "manual", "user_input": "今天拍完片超级开心"},
        )
        assert draft_resp.status_code == 201
        draft = draft_resp.json()
        storyboard = export_to_ai_studio_storyboard(
            detail["continuity_state"],
            {
                "day_index": draft["day_index"],
                "vlog_title": draft["title"],
                "selected_outfit_ids": draft["selected_outfit_ids"],
                "shots": [
                    {**draft["shots"][0], "tts_emotion": "happy"},
                    {**draft["shots"][1]},
                    {**draft["shots"][2], "tts_emotion": "complain_amused"},
                ],
            },
            default_voice=detail["voice_id"],
            assets_dir=tmp_path / "assets",
        )
        assert storyboard["shots"][0]["expression_key"] == "happy"
        assert "expr_happy_" in storyboard["shots"][0]["expression_ref"]
        assert storyboard["shots"][2]["expression_key"] == "annoyed"
        assert "expr_annoyed_" in storyboard["shots"][2]["expression_ref"]


def test_cloud_tts_catalog_preview_dsp_and_voice_ref_upload(
    tmp_path: Path, monkeypatch
) -> None:
    with _make_client(tmp_path) as client:
        catalog_resp = client.get("/api/v1/voices", params={"archetype": "sunny_chatter"})
        assert catalog_resp.status_code == 200
        catalog = catalog_resp.json()
        assert catalog["provider"] == "mock"
        assert catalog["voices"][0]["recommended"] is True

        p1 = client.post(
            "/api/v1/voices/preview",
            json={
                "voice_id": "Vivian",
                "text": "讲真，今天终于收工啦",
                "emotion": "happy",
                "params": {"speed": 1.0, "pitch_semitones": 0.0, "room_reverb": 0.1},
            },
        )
        assert p1.status_code == 200
        data1 = p1.json()
        assert data1["provider_used"] == "mock"
        wav1 = client.get(data1["audio_url"])
        assert wav1.status_code == 200
        assert wav1.content.startswith(b"RIFF")

        # 修改语速与音高应产出不同音频文件
        p2 = client.post(
            "/api/v1/voices/preview",
            json={
                "voice_id": "Vivian",
                "text": "讲真，今天终于收工啦",
                "emotion": "sad",
                "params": {"speed": 1.2, "pitch_semitones": 2.0, "room_reverb": 0.4},
            },
        )
        assert p2.status_code == 200
        assert p2.json()["audio_url"] != data1["audio_url"]

        # 上传声纹参考音频并验证 clone_ready 标记
        char_id = client.get("/api/v1/characters").json()[0]["id"]
        vref = client.put(
            f"/api/v1/characters/{char_id}/voice-ref",
            content=_tiny_wav_bytes(),
            headers={"Content-Type": "audio/wav"},
        )
        assert vref.status_code == 200
        anchor = vref.json()["continuity_state"]["core_profile"]["voice_anchor"]
        assert anchor["ref_audio_uri"].endswith(".wav")
        assert anchor["params"]["clone_ready"] is True

    # 验证云端提供商（Fish Audio）HTTP 路由调度与无 Key 时优雅降级
    cloud_settings = Settings(
        tts_provider="fish_audio",
        tts_api_base_url="https://api.fish.audio/v1",
        tts_api_key="test-secret-key",
        assets_dir=tmp_path / "cloud_assets",
    )
    captured: dict = {}

    class _FakeClient:
        def __init__(self, *args, **kwargs):
            pass

        def __enter__(self):
            return self

        def __exit__(self, *args):
            return False

        def post(self, url, json=None, headers=None, params=None):
            captured["url"] = url
            captured["json"] = json
            captured["headers"] = headers
            return SimpleNamespace(
                content=_tiny_wav_bytes(),
                raise_for_status=lambda: None,
            )

    monkeypatch.setattr("app.services.tts_service.httpx.Client", _FakeClient)
    tts = TTSService(cloud_settings)
    cloud_res = tts.synthesize_preview(
        text="云端音色测试",
        voice_id="Vivian",
        emotion="warm",
        params={"speed": 1.05, "pitch_semitones": 0.0, "room_reverb": 0.0},
    )
    assert cloud_res["provider_used"] == "fish_audio"
    assert cloud_res["fallback_used"] is False
    assert captured["url"] == "https://api.fish.audio/v1/tts"
    assert captured["headers"]["Authorization"] == "Bearer test-secret-key"
    assert json.loads(json.dumps(captured["json"]))["prosody"]["speed"] == 1.05


def test_volcengine_tts_v3_streaming_and_headers(tmp_path: Path, monkeypatch) -> None:
    import base64

    volc_settings = Settings(
        tts_provider="volcengine",
        tts_api_base_url="https://openspeech.bytedance.com/api/v3",
        tts_api_key="volc-speech-key",
        volc_resource_id="seed-tts-2.0",
        assets_dir=tmp_path / "volc_assets",
    )
    captured: dict = {}
    wav_raw = _tiny_wav_bytes()
    mid = len(wav_raw) // 2
    chunked_lines = "\n".join(
        [
            json.dumps({"code": 0, "data": base64.b64encode(wav_raw[:mid]).decode("ascii")}),
            json.dumps({"code": 0, "data": base64.b64encode(wav_raw[mid:]).decode("ascii")}),
            json.dumps({"code": 20000000, "message": "ok"}),
        ]
    )

    class _FakeVolcClient:
        def __init__(self, *args, **kwargs):
            pass

        def __enter__(self):
            return self

        def __exit__(self, *args):
            return False

        def post(self, url, json=None, headers=None, params=None):
            captured["url"] = url
            captured["json"] = json
            captured["headers"] = headers
            return SimpleNamespace(
                text=chunked_lines,
                content=chunked_lines.encode("utf-8"),
                raise_for_status=lambda: None,
            )

    monkeypatch.setattr("app.services.tts_service.httpx.Client", _FakeVolcClient)
    tts = TTSService(volc_settings)
    res = tts.synthesize_preview(
        text="讲真，火山引擎豆包音色测试",
        voice_id="Vivian",
        emotion="happy",
        params={"speed": 1.15, "pitch_semitones": 0.0, "room_reverb": 0.0},
    )
    assert res["provider_used"] == "volcengine"
    assert res["fallback_used"] is False
    assert captured["url"] == "https://openspeech.bytedance.com/api/v3/tts/unidirectional"
    assert captured["headers"]["X-Api-Key"] == "volc-speech-key"
    assert captured["headers"]["X-Api-Resource-Id"] == "seed-tts-2.0"
    assert captured["json"]["req_params"]["speaker"] == "zh_female_vv_uranus_bigtts"
    assert captured["json"]["req_params"]["audio_params"]["speech_rate"] == 15

    # 验证 App ID + Access Token 模式请求头
    app_settings = Settings(
        tts_provider="volcengine",
        tts_api_base_url="https://openspeech.bytedance.com/api/v3",
        tts_api_key="access-token-123",
        volc_app_id="app-id-456",
        volc_resource_id="seed-tts-2.0",
        assets_dir=tmp_path / "volc_assets_2",
    )
    tts2 = TTSService(app_settings)
    res2 = tts2.synthesize_preview(text="双鉴权测试", voice_id="Kai")
    assert res2["provider_used"] == "volcengine"
    assert captured["headers"]["X-Api-App-Id"] == "app-id-456"
    assert captured["headers"]["X-Api-Access-Key"] == "access-token-123"
    assert "X-Api-Key" not in captured["headers"]


def test_world_pet_and_scene_image_updates(tmp_path: Path) -> None:
    tiny_png = (
        b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01"
        b"\x08\x02\x00\x00\x00\x90wS\xde\x00\x00\x00\x0cIDATx\x9cc`\xf8\xcf\xc0\x00\x00\x03\x01\x01\x00"
        b"\x18\xdd\x8d\xb0\x00\x00\x00\x00IEND\xaeB`\x82"
    )
    with _make_client(tmp_path) as client:
        created = client.post(
            "/api/v1/characters",
            json={"name": "苏晚", "city": "杭州", "occupation": "花艺师"},
        ).json()
        char_id = created["id"]

        # room_main 兼容首条常驻场景上传
        scene_resp = client.put(
            f"/api/v1/characters/{char_id}/scenes/room_main/image",
            content=tiny_png,
            headers={"Content-Type": "image/png"},
        )
        assert scene_resp.status_code == 200
        scenes = scene_resp.json()["continuity_state"]["core_profile"]["visual_anchors"]["home_scenes"]
        assert scenes[0]["ref_image_uri"].startswith(f"/api/v1/characters/{char_id}/assets/")

        # 开启并命名宠物，再上传宠物照片
        pet_patch = client.patch(
            f"/api/v1/characters/{char_id}/profile",
            json={"has_pet": True, "pet_name": "年糕", "pet_species": "胖狸花猫"},
        )
        assert pet_patch.status_code == 200
        pets = pet_patch.json()["continuity_state"]["pets"]
        assert len(pets) == 1
        assert pets[0]["name"] == "年糕"
        assert pets[0]["species"] == "胖狸花猫"

        pet_img = client.put(
            f"/api/v1/characters/{char_id}/pet/image",
            content=tiny_png,
            headers={"Content-Type": "image/png"},
        )
        assert pet_img.status_code == 200
        assert pet_img.json()["continuity_state"]["pets"][0]["ref_image_uri"].startswith(
            f"/api/v1/characters/{char_id}/assets/"
        )

        # 关闭伴侣动物
        disable_pet = client.patch(
            f"/api/v1/characters/{char_id}/profile",
            json={"has_pet": False},
        )
        assert disable_pet.status_code == 200
        assert disable_pet.json()["continuity_state"]["pets"] == []


def test_failed_preview_cannot_supply_cloud_narration(tmp_path: Path, monkeypatch) -> None:
    import pytest
    from app.services.local_studio import _prepare_cloud_narration

    settings = Settings(assets_dir=tmp_path, tts_provider="volcengine", tts_fallback_to_mock=True)
    monkeypatch.setattr("app.config.get_settings", lambda: settings)

    def unavailable(*args, **kwargs):
        raise RuntimeError("provider offline")

    monkeypatch.setattr(TTSService, "_call_cloud_provider", unavailable)
    result = TTSService(settings).synthesize_preview(text="新叶", voice_id="Vivian")
    assert result["fallback_used"] and result["provider_used"] == "mock"

    board = {"shots": [{"id": 1, "line": "新叶", "duration": 2}]}
    with pytest.raises(RuntimeError, match="provider offline"):
        _prepare_cloud_narration(board, tmp_path / "audio")
    assert not (tmp_path / "audio/01.wav").exists()
