"""Generate and check real US-English VLogs against an isolated deployment."""

import argparse
from datetime import datetime, timezone
from functools import partial
import json
import math
from pathlib import Path
import re
import shutil
import subprocess
import time
from urllib.error import HTTPError
from urllib.parse import urlsplit
from urllib.request import Request, urlopen
from uuid import uuid4


TOPICS = (
    "I moved my little desk lamp closer to the window and made a cup of tea.",
    "The basil I planted last week finally has a second pair of leaves.",
    "It rained all morning, so I repaired the cover on my notebook.",
    "I tried a new pour-over coffee recipe before opening my sketchbook.",
    "I finally found a place for the postcards I've been saving.",
    "I packed a simple lunch and walked to the park near my place.",
    "I spent ten minutes decluttering my desk before calling it a day.",
    "My library hold came in, and I made a small reading corner at home.",
    "I took a break from work to repot the plant on my windowsill.",
    "I hung yesterday's sketch beside the desk and opened the window for fresh air.",
)


def request_json(origin, path, body=None, *, timeout=210):
    payload = json.dumps(body).encode() if body is not None else None
    request = Request(origin + path, data=payload, headers={"Content-Type": "application/json"})
    try:
        with urlopen(request, timeout=timeout) as response:
            return json.load(response)
    except HTTPError as exc:
        raise RuntimeError(f"{request.method} {path} returned HTTP {exc.code}") from exc


def wait_for_job(api, job, timeout):
    deadline = time.monotonic() + timeout
    observed = {}
    started = time.monotonic()
    while (remaining := deadline - time.monotonic()) > 0:
        current = api(f"/api/v1/jobs/{job['id']}", timeout=min(remaining, 20))
        status = current["status"]
        observed.setdefault(status, round(time.monotonic() - started, 2))
        if status == "completed":
            return current, observed
        if status == "failed":
            raise RuntimeError(f"Job {job['id']} failed at progress {current['progress']}")
        time.sleep(min(2, max(0, deadline - time.monotonic())))
    raise RuntimeError(f"Job {job['id']} timed out")


def verify_video(path):
    output = subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries",
        "stream=codec_type,width,height:stream_tags=language:format=duration", "-of", "json", str(path),
    ], timeout=30)
    media = json.loads(output)
    video = next((s for s in media["streams"] if s["codec_type"] == "video"), {})
    width, height = video.get("width", 0), video.get("height", 0)
    duration = float(media["format"]["duration"])
    if not height or abs(width / height - 9 / 16) > 0.01 or not 15 <= duration <= 30:
        raise RuntimeError(f"Expected 15–30 s of 9:16 video, got {width}x{height}, {duration:.2f} s")
    if not any(s["codec_type"] == "audio" for s in media["streams"]):
        raise RuntimeError("The rendered video is missing its audio track")
    if not any(s["codec_type"] == "subtitle" and s.get("tags", {}).get("language") == "eng" for s in media["streams"]):
        raise RuntimeError("The rendered video is missing its English subtitle track")
    return {"duration_sec": duration, "width": width, "height": height}


def run_sample(api, origin, character, topic, output, record, timeout):
    elapsed = record["seconds"]
    start = time.monotonic()
    record["stage"] = "draft"
    entry = api(f"/api/v1/characters/{character['id']}/entries/draft", {
        "mode": "manual" if topic else "auto", "user_input": topic, "target_duration_sec": 22,
    })
    record["entry_id"] = entry["id"]
    elapsed["draft"] = round(time.monotonic() - start, 2)
    shots = entry["shots"]
    lines = [shot["dialogue_with_tags"] for shot in shots if shot.get("dialogue_with_tags")]
    subtitles = [shot.get("subtitle_text", "") for shot in shots if shot.get("dialogue_with_tags")]
    if not lines or not all(subtitles) or re.search(r"[\u3400-\u9fff]", " ".join([entry["title"], *lines, *subtitles])):
        raise RuntimeError("Draft did not contain US-English narration and subtitle text")
    if not 15 <= sum(shot["duration_sec"] for shot in shots) <= 30:
        raise RuntimeError("Draft duration is outside 15–30 seconds")
    (output / f"{record['sample']:03d}.draft.json").write_text(
        json.dumps({"title": entry["title"], "dialogue": lines, "subtitles": subtitles}, indent=2) + "\n",
        encoding="utf-8",
    )
    path = f"/api/v1/entries/{entry['id']}"
    for operation in ("keyframes", "render"):
        record["stage"] = operation
        start = time.monotonic()
        job = api(f"{path}/{operation}", {"request_id": str(uuid4())})
        record[f"{operation}_job_id"] = job["id"]
        if job.get("backend") != "ai_studio":
            raise RuntimeError(f"{operation} selected an unexpected backend")
        _, observed = wait_for_job(api, job, timeout)
        elapsed[operation] = round(time.monotonic() - start, 2)
        record[f"{operation}_status_observed_sec"] = observed

    record["stage"] = "media"
    video = output / f"{record['sample']:03d}.mp4"
    with urlopen(f"{origin}{path}/preview.mp4", timeout=60) as response, video.open("wb") as target:
        shutil.copyfileobj(response, target)
    record["video"] = verify_video(video)

    record["stage"] = "commit"
    result = api(f"{path}/commit", {"expected_diary_version": character["diary_version"]})
    if (result["entry"]["status"] != "committed"
            or result["character"]["continuity_state"]["current_day_index"] != entry["day_index"] + 1):
        raise RuntimeError("Commit did not advance the character by one day")
    record["status"] = "passed"
    return result["character"]


def rehearsal(args):
    if not shutil.which("ffprobe"):
        raise RuntimeError("ffprobe is required")
    url = urlsplit(args.origin)
    loopback = url.hostname in {"127.0.0.1", "localhost", "::1"}
    if (not url.hostname or url.username or url.password or url.path not in {"", "/"}
            or url.query or url.fragment or not (url.scheme == "https" or (loopback and url.scheme == "http"))):
        raise RuntimeError("Use an HTTPS origin or a loopback HTTP origin")
    origin = args.origin.rstrip("/")
    api = partial(request_json, origin)
    health = api("/health", timeout=15)
    voices = api("/api/v1/voices", timeout=15)
    if (health.get("director_mode") != "llm" or health.get("director_language") != "en-US"
            or health.get("render_backend") != "ai_studio" or health.get("tts_provider") in {None, "mock"}
            or voices.get("provider") != health["tts_provider"] or not voices.get("cloud_configured")
            or voices.get("fallback_enabled") is not False):
        raise RuntimeError("Rehearsal requires the en-US LLM director, AI Studio, and real TTS with fallback disabled")
    if args.voice not in {item["voice_id"] for item in voices["voices"]}:
        raise RuntimeError("The chosen voice ID is missing from the deployment catalog")
    args.output.mkdir(parents=True, exist_ok=False)
    run_id = uuid4().hex[:8]
    character = api("/api/v1/characters", {
        "name": f"Avery ({run_id})", "age_display": "28", "city": "Seattle",
        "occupation": "Freelance illustrator", "appearance_prompt_tag": "Adult illustrator, freckles, short brown hair",
        "personality_traits": ["observant", "lighthearted"], "catchphrases": ["Honestly", "One little thing"],
        "tone_style": "Casual spoken English with short sentences and natural pauses",
        "worldview_tags": ["Make time for ordinary joys"], "initial_scene_name": "Desk by the window",
        "initial_scene_prompt": "Small oak drawing desk beside a window, warm desk lamp, potted basil",
        "weather": "Overcast", "voice_id": args.voice, "avatar_ref_id": args.avatar_ref,
    })
    report = {
        "started_at_utc": datetime.now(timezone.utc).isoformat(), "character_id": character["id"],
        "voice_id": args.voice, "requested_samples": args.samples, "samples": [],
    }
    for sample in range(1, args.samples + 1):
        topic = "" if sample % 5 == 0 else TOPICS[(sample - 1) % len(TOPICS)]
        record = {"sample": sample, "mode": "manual" if topic else "auto", "seconds": {}}
        report["samples"].append(record)
        try:
            character = run_sample(api, origin, character, topic, args.output, record, args.job_timeout)
        except (OSError, RuntimeError, ValueError, KeyError, TypeError, subprocess.SubprocessError) as exc:
            record.update(status="failed", error=str(exc))
            # A failed commit can be ambiguous if the server processed the write before losing the response.
            if record["stage"] == "commit":
                break
        finally:
            total = sum(row["status"] == "passed" for row in report["samples"] if "status" in row)
            durations = sorted(row["seconds"]["render"] for row in report["samples"] if row.get("status") == "passed")
            report["passed"] = total
            report["p95_render_sec"] = durations[math.ceil(0.95 * len(durations)) - 1] if durations else None
            (args.output / "report.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"{report['passed']}/{args.samples} samples passed. Report: {args.output / 'report.json'}")
    return 0 if report["passed"] == args.samples else 1


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--origin", required=True, help="Isolated rehearsal API origin, without /api/v1")
    parser.add_argument("--output", required=True, type=Path, help="New directory for the report and sample videos")
    parser.add_argument("--avatar-ref", required=True, help="Approved fictional avatar reference ID in the deployment")
    parser.add_argument("--voice", required=True, help="Catalog ID for an approved US-English voice")
    parser.add_argument("--samples", type=int, default=10)
    parser.add_argument("--job-timeout", type=int, default=900, help="Maximum wait per job in seconds")
    args = parser.parse_args()
    if args.samples < 1 or args.job_timeout < 1:
        parser.error("--samples and --job-timeout must be positive")
    try:
        return rehearsal(args)
    except (OSError, RuntimeError, ValueError, KeyError) as exc:
        parser.exit(1, f"Rehearsal blocked: {exc}\n")


if __name__ == "__main__":
    raise SystemExit(main())
