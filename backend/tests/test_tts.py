import io
import json
import wave
from pathlib import Path
from types import SimpleNamespace

from workers.config import Settings
from workers.services.tts_service import TTSService


def _tiny_wav_bytes() -> bytes:
    buf = io.BytesIO()
    with wave.open(buf, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(16000)
        wf.writeframes(b"\x01\x00" * 1600)
    return buf.getvalue()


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

    monkeypatch.setattr("workers.services.tts_service.httpx.Client", _FakeVolcClient)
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


def test_failed_preview_cannot_supply_cloud_narration(tmp_path: Path, monkeypatch) -> None:
    import pytest
    from workers.services.local_studio import _prepare_cloud_narration

    settings = Settings(assets_dir=tmp_path, tts_provider="volcengine", tts_fallback_to_mock=True)
    monkeypatch.setattr("workers.config.get_settings", lambda: settings)

    def unavailable(*args, **kwargs):
        raise RuntimeError("provider offline")

    monkeypatch.setattr(TTSService, "_call_cloud_provider", unavailable)
    result = TTSService(settings).synthesize_preview(text="新叶", voice_id="Vivian")
    assert result["fallback_used"] and result["provider_used"] == "mock"

    board = {"shots": [{"id": 1, "line": "新叶", "duration": 2}]}
    with pytest.raises(RuntimeError, match="provider offline"):
        _prepare_cloud_narration(board, tmp_path / "audio")
    assert not (tmp_path / "audio/01.wav").exists()
