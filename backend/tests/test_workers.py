"""Exercise the JSON boundary used by NestJS without an HTTP server."""
import json
import os
import subprocess
import sys
from pathlib import Path

import pytest


@pytest.fixture
def call(tmp_path):
    def invoke(operation, body):
        result = subprocess.run(
            [sys.executable, "workers/run.py", operation], cwd=Path(__file__).resolve().parents[1],
            env=dict(os.environ, ASSETS_DIR=str(tmp_path), EXPORTS_DIR=str(tmp_path / "exports"),
                     DIRECTOR_MODE="mock", RENDER_BACKEND="mock", TTS_PROVIDER="mock"),
            input=json.dumps(body), capture_output=True, text=True, check=True,
        )
        return json.loads(result.stdout)
    return invoke


@pytest.mark.parametrize("operation,payload,status", [
    ("media.voice_file", {"filename": "../missing.wav"}, 404),
    ("character.create", {"id": "test", "body": {"name": ""}}, 422),
    ("entry.unknown", {}, 400),
])
def test_worker_error_contract(call, operation, payload, status):
    response = call(operation, payload)
    assert response["status"] == status
    assert response["detail"]


def test_character_portraits_and_reroll(call):
    state = call("character.create", {"id": "test", "body": {"name": "林夏"}})["result"]
    request = call("character.expression_request", {})["result"]
    payload = dict(request, id="test", job_id="test", state=state["continuity_state_json"])
    sheets = call("character.render_expressions", payload)["result"]
    assert set(sheets) == {"neutral", "happy", "annoyed", "sad"}
    assert all(sheet["image_url"].endswith(".png") for sheet in sheets.values())
    payload["emotions"] = ["happy"]
    assert list(call("character.render_expressions", payload)["result"]) == ["happy"]


def test_character_profile_and_wardrobe(call):
    assert call("character.archetypes", {})["result"]
    profile = call("character.profile", {"core": {}, "body": {"voice_params": {"speed": 0.94}}})
    assert profile["result"]["voice_params"]["speed"] == 0.94
    outfit = call("character.wardrobe", {"body": {"name": "白毛衣"}})["result"]
    assert outfit["visual_prompt_tag"] == "白毛衣"
    assert outfit["season_fit"] == ["all"]
