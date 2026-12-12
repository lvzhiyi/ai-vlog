"""Private media objects. Local paths remain usable by Studio and FFmpeg."""
from __future__ import annotations

import hashlib
import mimetypes
import re
import shutil
import tempfile
from contextlib import closing
from functools import lru_cache
from pathlib import Path

from workers.config import get_settings
from workers.errors import WorkerError


def checksum(path: Path) -> str:
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def object_key(scope: str, root: Path, path: Path) -> str:
    if scope not in {"assets", "exports", "shot-cache"}:
        raise ValueError("无效的媒体目录")
    relative = path.absolute().relative_to(root.absolute())
    if not relative.parts or ".." in relative.parts or not path.resolve().is_relative_to(root.resolve()):
        raise ValueError("无效的媒体路径")
    prefix = get_settings().s3_prefix.strip("/")
    parts = ([*prefix.split("/")] if prefix else []) + [scope, *relative.parts]
    if any(not re.fullmatch(r"[a-zA-Z0-9_.-]+", part) or part in {".", ".."} for part in parts):
        raise ValueError("无效的媒体对象键")
    return "/".join(parts)


@lru_cache(maxsize=4)
def _client(endpoint, region):
    import boto3
    from botocore.config import Config

    return boto3.client("s3", endpoint_url=endpoint or None, region_name=region,
                        config=Config(signature_version="s3v4", connect_timeout=5, read_timeout=60,
                                      retries={"mode": "standard", "max_attempts": 3}))


def _object(scope, root, path):
    settings = get_settings()
    if not settings.s3_bucket.strip():
        raise WorkerError(503, "未配置 S3_BUCKET")
    return _client(settings.s3_endpoint_url, settings.s3_region), {
        "Bucket": settings.s3_bucket, "Key": object_key(scope, root, path),
    }


def publish(scope: str, root: Path, path: Path, *, create_only=False) -> bool:
    """Upload before acknowledging success. Migration never overwrites objects."""
    if get_settings().storage_provider == "local":
        return True
    from botocore.exceptions import BotoCoreError, ClientError
    try:
        client, target = _object(scope, root, path)
        with path.open("rb") as stream:
            client.put_object(**target, Body=stream, Metadata={"sha256": checksum(path)},
                              ContentType=mimetypes.guess_type(path.name)[0] or "application/octet-stream",
                              **({"IfNoneMatch": "*"} if create_only else {}))
        return True
    except ClientError as exc:
        if create_only and exc.response["Error"]["Code"] in {"412", "PreconditionFailed"}:
            return False
        raise WorkerError(503, "媒体上传失败") from exc
    except BotoCoreError as exc:
        raise WorkerError(503, "对象存储连接失败") from exc


def fetch(scope: str, root: Path, path: Path) -> bool:
    """Refresh a cache atomically. A missing object never authorizes a stale file."""
    if get_settings().storage_provider == "local":
        return path.is_file()
    from botocore.exceptions import BotoCoreError, ClientError
    try:
        client, target = _object(scope, root, path)
        if path.is_file():
            head = client.head_object(**target)
            expected = head["Metadata"].get("sha256")
            if expected and path.stat().st_size == head["ContentLength"] and checksum(path) == expected:
                return True
        obj = client.get_object(**target)
        with closing(obj["Body"]) as stream:
            path.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.TemporaryDirectory(dir=path.parent) as tmp:
                staged = Path(tmp) / "object"
                with staged.open("wb") as output:
                    shutil.copyfileobj(stream, output)
                expected = obj["Metadata"].get("sha256")
                if staged.stat().st_size != obj["ContentLength"] or (expected and checksum(staged) != expected):
                    raise WorkerError(503, "媒体文件校验失败")
                staged.replace(path)
        return True
    except ClientError as exc:
        if exc.response["Error"]["Code"] in {"404", "NoSuchKey", "NotFound"}:
            return False
        raise WorkerError(503, "媒体读取失败") from exc
    except BotoCoreError as exc:
        raise WorkerError(503, "对象存储连接失败") from exc
