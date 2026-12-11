"""Continuity 状态机、分镜导出与 5 天模拟闭环的单元测试。"""
from __future__ import annotations

import json
import re
import tempfile
import unittest
from pathlib import Path

from poc.continuity_engine import (
    apply_continuity_diff,
    clean_dialogue_for_tts,
    export_to_ai_studio_storyboard,
)
from poc.llm_client import MockDirectorClient, extract_json_object, load_director_system_prompt
from poc.run_simulation import run_simulation

ROOT_DIR = Path(__file__).resolve().parent.parent
_PLACEHOLDER_RE = re.compile(r"\{([A-Za-z_][\w-]*)\}")


class ContinuityEngineTest(unittest.TestCase):
    def setUp(self) -> None:
        self.sample_state = json.loads(
            (ROOT_DIR / "schemas" / "sample_continuity_state.json").read_text(encoding="utf-8")
        )
        self.mock = MockDirectorClient()

    def test_apply_diff_updates_wardrobe_pet_loops_and_window(self) -> None:
        state = self.sample_state
        # 人造 7 条历史，验证追加后仍严格截断为 7 天滑动窗口
        state["episodic_memory"]["recent_days"] = [
            {
                "day_index": d,
                "date": f"2026-11-{10 + d:02d}",
                "summary": f"day {d}",
                "worn_item_ids": [],
                "scene_ids": [],
                "mood_tag": "ok",
            }
            for d in range(5, 12)
        ]
        out = self.mock.generate_from_state(state, "今天想喝奶茶忍住了")
        next_state = apply_continuity_diff(state, out, next_weather="多云", next_temperature_c=14)

        self.assertEqual(next_state["current_day_index"], 13)
        self.assertEqual(next_state["environment_state"]["current_date"], "2026-12-01")
        self.assertEqual(next_state["environment_state"]["weather"], "多云")
        self.assertEqual(len(next_state["episodic_memory"]["recent_days"]), 7)
        self.assertEqual(next_state["episodic_memory"]["recent_days"][-1]["day_index"], 12)

        inv = {i["item_id"]: i for i in next_state["wardrobe_and_inventory"]}
        self.assertEqual(inv["cloth_knit_olive"]["wear_count"], 2)
        self.assertEqual(inv["cloth_knit_olive"]["last_worn_day"], 12)
        self.assertEqual(inv["prop_ceramic_mug"]["wear_count"], 8)

        loops = {l["loop_id"]: l for l in next_state["episodic_memory"]["open_loops"]}
        self.assertEqual(loops["loop_lamp_delivery"]["status"], "resolved")
        self.assertTrue(any(l["title"] == "用冻干哄好冷战中的煤球" and l["status"] == "active" for l in loops.values()))

    def test_clean_dialogue_and_storyboard_compatibility(self) -> None:
        cleaned = clean_dialogue_for_tts("[breath] 讲真，今天有点累。[pause_short] 先这样吧。")
        self.assertEqual(cleaned, "讲真，今天有点累。先这样吧。")

        out = self.mock.generate_from_state(self.sample_state, "测试台词")
        sb = export_to_ai_studio_storyboard(self.sample_state, out)

        # 验证与 ai-studio/engine/studio/storyboard.py 相同的约束
        self.assertIn("characters", sb)
        self.assertIn("shots", sb)
        chars = sb["characters"]
        for cid, c in chars.items():
            self.assertTrue(c.get("look"))
        for shot in sb["shots"]:
            self.assertTrue(shot.get("image"))
            used = _PLACEHOLDER_RE.findall(shot["image"])
            for u in used:
                self.assertIn(u, chars)
            for c in shot.get("characters", []):
                self.assertIn(c, chars)

    def test_prompt_loader_and_json_extractor(self) -> None:
        sys_prompt = load_director_system_prompt(ROOT_DIR / "prompts" / "daily_vlog_director.md")
        self.assertIn("Daily POV Vlog", sys_prompt)
        parsed = extract_json_object("<think>先思考一下 {draft}</think>\n分析如下：\n```json\n{\"day_index\": 12}\n```")
        self.assertEqual(parsed["day_index"], 12)

    def test_end_to_end_5day_mock_simulation(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp) / "sim_out"
            report = run_simulation(
                initial_state_path=ROOT_DIR / "schemas" / "sample_continuity_state.json",
                scenarios_path=ROOT_DIR / "poc" / "scenarios_5days.json",
                prompt_md_path=ROOT_DIR / "prompts" / "daily_vlog_director.md",
                output_dir=out_dir,
                use_mock=True,
                base_url="http://127.0.0.1:1234/v1",
                model="google/gemma-4-e4b",
                api_key="lm-studio",
            )
            self.assertTrue(report.exists())
            for d in range(12, 17):
                day_dir = out_dir / f"day_{d:02d}"
                self.assertTrue((day_dir / "director_output.json").exists())
                self.assertTrue((day_dir / "studio_storyboard.json").exists())
                self.assertTrue((day_dir / "continuity_state_after.json").exists())

            final_state = json.loads((out_dir / "day_16" / "continuity_state_after.json").read_text(encoding="utf-8"))
            self.assertEqual(final_state["current_day_index"], 17)
            self.assertEqual(final_state["environment_state"]["current_date"], "2026-12-05")


if __name__ == "__main__":
    unittest.main()
