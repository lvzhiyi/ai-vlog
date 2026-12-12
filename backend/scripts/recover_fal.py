"""Recover one uncertain submission after checking the fal dashboard."""
import argparse
import re

from workers.config import get_settings
from workers.services.fal_kling import TASK
from workers.services.shot_video import LocalShotStore


def recover(entry, key, task_id=None, confirmed_absent=False):
    if not re.fullmatch(r"[a-zA-Z0-9_-]{1,64}", entry) or not re.fullmatch(r"[a-f0-9]{64}", key):
        raise ValueError("无效的日记 ID 或镜头缓存键")
    if bool(task_id) == confirmed_absent or (task_id and not TASK.fullmatch(task_id)):
        raise ValueError("请提供已核对的任务 ID 或确认未提交")
    store = LocalShotStore(get_settings().shot_cache_dir / entry)
    state = store.load(key)
    if state.get("provider") != "fal_kling" or state.get("status") != "submitting" or state.get("task_id"):
        raise ValueError("只允许恢复提交结果不明的可灵任务")
    if task_id:
        state.update(status="running", task_id=task_id)
    else:
        state.update(status="failed")
    store.save(key, state)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("entry")
    parser.add_argument("key")
    choice = parser.add_mutually_exclusive_group(required=True)
    choice.add_argument("--task-id")
    choice.add_argument("--confirmed-absent", action="store_true")
    recover(**vars(parser.parse_args()))
    print("镜头记录已更新，重新发起渲染后生效")
