"""fal.ai Kling image-to-video. The queue key never reaches the media CDN."""
import base64
import math
import re
import tempfile
from pathlib import Path
from urllib.parse import urlsplit

import httpx

MODEL = "fal-ai/kling-video/v2.6/pro/image-to-video"
QUEUE = "https://queue.fal.run/"
TASK = re.compile(r"[A-Za-z0-9_-]{1,80}")


class Rejected(RuntimeError):
    """The provider explicitly rejected submission before returning a job."""


def check_config(settings):
    if settings.video_model and settings.video_model != MODEL:
        raise ValueError("fal_kling 仅支持 " + MODEL)
    if not settings.fal_key.get_secret_value().strip():
        raise ValueError("请为渲染 Worker 配置 FAL_KEY")


def duration(seconds):
    if not math.isfinite(seconds) or not 0 < seconds <= 10:
        raise ValueError("可灵单镜头时长需大于 0 且不超过 10 秒")
    return "5" if seconds <= 5 else "10"


def prepare(request):
    image = Path(request["image"])
    if image.stat().st_size > 5 * 1024 * 1024:
        raise ValueError("可灵首帧超过 5 MiB，请先压缩")
    raw = image.read_bytes()
    if not raw.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError("可灵需要 PNG 首帧")
    prompt = " ".join((request["motion"], request["prompt"])).strip()
    prompt = re.sub(r"\{[A-Za-z0-9_-]+\}", "the person in the image", prompt)
    if not prompt:
        raise ValueError("可灵镜头提示词不能为空")
    return {"start_image_url": "data:image/png;base64," + base64.b64encode(raw).decode(),
            "prompt": prompt, "duration": duration(request["duration"]), "generate_audio": False}


def submit(client, key, payload):
    response = client.post(QUEUE + MODEL, headers={"Authorization": "Key " + key}, json=payload)
    if response.status_code in {400, 401, 402, 403, 404, 413, 422, 429}:
        raise Rejected(f"可灵拒绝提交，HTTP {response.status_code}")
    response.raise_for_status()
    task = response.json().get("request_id")
    if not isinstance(task, str) or not TASK.fullmatch(task):
        raise RuntimeError("可灵返回了无效任务 ID")
    return task


def download(client, url, output):
    parsed = urlsplit(url)
    if (parsed.scheme != "https" or not (parsed.hostname or "").endswith(".fal.media")
            or parsed.username is not None or parsed.password is not None or parsed.port is not None):
        raise RuntimeError("可灵视频下载地址无效")
    limit = 256 * 1024 * 1024
    with client.stream("GET", url, follow_redirects=False) as response:
        response.raise_for_status()
        with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
            staged = Path(tmp) / "clip.mp4"
            with staged.open("wb") as stream:
                for chunk in response.iter_bytes(65536):
                    if stream.tell() + len(chunk) > limit:
                        raise RuntimeError("可灵视频超过下载上限")
                    stream.write(chunk)
            with staged.open("rb") as stream:
                if stream.read(8)[4:] != b"ftyp":
                    raise RuntimeError("可灵未返回 MP4")
            staged.replace(output)


def query(client, key, task, output):
    if not TASK.fullmatch(task):
        raise ValueError("无效的可灵任务 ID")
    url = QUEUE + "fal-ai/kling-video/requests/" + task
    headers = {"Authorization": "Key " + key}
    info = client.get(url + "/status", headers=headers).raise_for_status().json()
    phase = info.get("status")
    if phase in ("IN_QUEUE", "IN_PROGRESS"):
        return {"status": "queued" if phase == "IN_QUEUE" else "running"}
    if phase != "COMPLETED":
        raise RuntimeError("无法确认可灵任务状态")
    if info.get("error") or info.get("error_type"):
        return {"status": "failed"}
    result = client.get(url, headers=headers)
    if result.status_code == 422:
        return {"status": "failed"}
    video = result.raise_for_status().json()["video"]
    download(client, video["url"], Path(output))
    return {"status": "succeeded"}


def call(settings, request, payload=None):
    key = settings.fal_key.get_secret_value().strip()
    try:
        with httpx.Client(timeout=60, follow_redirects=False, trust_env=False) as client:
            if request["action"] == "submit":
                return {"task_id": submit(client, key, payload)}
            return query(client, key, request["task_id"], request["output"])
    except (httpx.HTTPError, KeyError, TypeError, ValueError, AttributeError):
        raise RuntimeError("可灵请求异常，请核对任务状态") from None
