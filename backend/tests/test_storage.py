from pathlib import Path

import boto3
import pytest
from moto import mock_aws

from scripts.migrate_media import migrate
from workers.config import get_settings
from workers.errors import WorkerError
from workers.services import storage
from workers.services.asset_library import save_character_asset_bytes, resolve_character_asset_url_to_path
from workers.services.mock_frames import _fallback_solid_png_bytes
from workers.services.shot_video import LocalShotStore, portable_refs


@pytest.fixture
def bucket(monkeypatch, tmp_path):
    for key, value in {
        "STORAGE_PROVIDER": "s3", "S3_BUCKET": "vlog-test", "S3_REGION": "us-east-1",
        "S3_PREFIX": "test", "S3_ENDPOINT_URL": "", "ASSETS_DIR": str(tmp_path / "assets"),
        "EXPORTS_DIR": str(tmp_path / "exports"), "SHOT_CACHE_DIR": str(tmp_path / "cache"),
    }.items():
        monkeypatch.setenv(key, value)
    get_settings.cache_clear()
    storage._client.cache_clear()
    with mock_aws():
        client = boto3.client("s3", region_name="us-east-1")
        client.create_bucket(Bucket="vlog-test")
        yield client
    get_settings.cache_clear()
    storage._client.cache_clear()


def test_character_asset_on_another_host(bucket, tmp_path):
    data = _fallback_solid_png_bytes((1, 2, 3))
    original, url = save_character_asset_bytes(get_settings().assets_dir, "actor", "avatar", data, "image/png")
    other = tmp_path / "other"
    restored = resolve_character_asset_url_to_path(other, url)
    assert restored.read_bytes() == data
    assert portable_refs([str(original)], get_settings().assets_dir) == portable_refs([str(restored)], other)
    restored.write_bytes(b"bad")
    assert resolve_character_asset_url_to_path(other, url).read_bytes() == data


def test_cross_host_shot_resume(bucket, tmp_path):
    source = LocalShotStore(tmp_path / "first" / "entry")
    dest = LocalShotStore(tmp_path / "second" / "entry")
    source.save("shot", {"status": "running", "task_id": "remote"})
    assert dest.load("shot")["task_id"] == "remote"
    source.save("shot", {"status": "succeeded", "cost": 1})
    assert dest.load("shot")["status"] == "succeeded"
    source.publish("shot", Path(__file__).resolve().parents[1] / "workers/assets/mock_preview.mp4")
    assert dest.restore("shot", tmp_path / "restored.mp4")


def test_migration_inventory_no_overwrite_and_stale_cache(bucket):
    root = get_settings().exports_dir
    clip = root / "entry" / "preview.mp4"
    clip.parent.mkdir(parents=True)
    clip.write_bytes(b"original")
    (clip.parent / "unrelated.txt").write_bytes(b"ignore")
    assert migrate() == {"files": 1, "bytes": 8}
    assert bucket.list_objects_v2(Bucket="vlog-test")["KeyCount"] == 0
    assert migrate(True)["uploaded"] == 1
    clip.write_bytes(b"modified")
    assert migrate(True)["skipped_existing"] == 1
    assert storage.fetch("exports", root, clip)
    assert clip.read_bytes() == b"original"
    bucket.delete_object(Bucket="vlog-test", Key="test/exports/entry/preview.mp4")
    assert not storage.fetch("exports", root, clip)


def test_fail_closed_and_reject_unsafe_paths(bucket, tmp_path):
    with pytest.raises(ValueError):
        storage.object_key("assets", tmp_path, tmp_path / ".." / "outside")
    bucket.delete_bucket(Bucket="vlog-test")
    file = tmp_path / "preview.mp4"
    file.write_bytes(b"data")
    with pytest.raises(WorkerError) as exc:
        storage.publish("exports", tmp_path, file)
    assert exc.value.status_code == 503
