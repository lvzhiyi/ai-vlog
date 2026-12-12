"""Inventory local media, or copy missing objects to a private S3 prefix."""
import argparse
from collections import Counter

from workers.config import get_settings
from workers.services import storage


def migrate(apply=False):
    settings = get_settings()
    if apply and settings.storage_provider != "s3":
        raise ValueError("上传前请配置 STORAGE_PROVIDER=s3")
    totals = Counter()
    groups = [
        ("assets", settings.assets_dir, ["characters/*/*", "voice_previews/*.wav"]),
        ("exports", settings.exports_dir, ["*/preview.mp4", "*/keyframes/shot_*.png", "*/studio_storyboard.json"]),
        ("shot-cache", settings.shot_cache_dir, ["*/*.mp4", "*/*.json"]),
    ]
    for scope, root, patterns in groups:
        for pattern in patterns:
            for path in root.glob(pattern):
                relative = path.relative_to(root)
                if any(part.startswith(".") for part in relative.parts) or not path.is_file():
                    continue
                if path.is_symlink() or any(parent.is_symlink() for parent in path.parents if parent != root and parent.is_relative_to(root)):
                    raise ValueError("迁移目录中存在符号链接")
                storage.object_key(scope, root, path)
                totals["files"] += 1
                totals["bytes"] += path.stat().st_size
                if apply:
                    created = storage.publish(scope, root, path, create_only=True)
                    totals["uploaded" if created else "skipped_existing"] += 1
    return dict(totals)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="Upload missing objects without replacing existing keys")
    print(migrate(parser.parse_args().apply))
