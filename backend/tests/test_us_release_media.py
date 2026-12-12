import json
import shutil
import subprocess
from unittest.mock import patch

import pytest

from workers.config import Settings
from workers.services.director import DirectorService
from workers.services.local_studio import _mux_english_subtitles
from scripts.rehearse_release import verify_video


def test_english_director_sends_language_and_auto_topic_to_model():
    settings = Settings(director_mode="llm", director_language="en-US", llm_model="test")
    director = DirectorService(settings)
    state = {
        "current_day_index": 3,
        "environment_state": {"weather": "Overcast", "temperature_c": 18},
        "episodic_memory": {},
    }
    with patch("workers.services.director.httpx.Client") as client:
        post = client.return_value.__enter__.return_value.post
        post.return_value.status_code = 200
        post.return_value.json.return_value = {"choices": [{"message": {"content": '{"vlog_title": "One small moment"}'}}]}
        result = director.generate_draft(state, "auto", "", [], 22)

    system, user = post.call_args.kwargs["json"]["messages"]
    assert "natural US English" in system["content"]
    assert "For Day 3, film one small moment from an ordinary day." in user["content"]
    assert result["vlog_title"] == "One small moment"


@pytest.mark.skipif(not shutil.which("ffmpeg") or not shutil.which("ffprobe"), reason="FFmpeg tools unavailable")
def test_english_subtitle_mux_preserves_audio_video_and_timing(tmp_path):
    preview = tmp_path / "preview.mp4"
    subprocess.run([
        "ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i", "color=size=90x160:rate=4",
        "-f", "lavfi", "-i", "sine=frequency=440", "-t", "16", "-c:v", "mpeg4", str(preview),
    ], check=True)
    timeline = [{"start": 0.5, "speech": 2, "duration": 4, "line": "I turned on the desk lamp."}]
    (tmp_path / "timeline.json").write_text(json.dumps(timeline), encoding="utf-8")

    finished = _mux_english_subtitles(tmp_path, [{"subtitle_text": "I turned on the lamp."}])

    assert verify_video(finished) == {"duration_sec": 16, "width": 90, "height": 160}
    captions = subprocess.check_output([
        "ffmpeg", "-nostdin", "-v", "error", "-i", str(finished), "-map", "0:s:0", "-f", "srt", "-",
    ], text=True)
    assert "00:00:00,500 --> 00:00:02,500" in captions
    assert "I turned on the lamp." in captions
