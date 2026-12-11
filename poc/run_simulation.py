"""Phase 0 PoC 主运行脚本：连续模拟 5 天 Continuity 状态机 + POV 编剧生成。

用法示例：
1. 离线跑通状态机闭环（零依赖、不调用模型）：
   python3 poc/run_simulation.py --mock

2. 连接本机 LM Studio 实测（对应 ai-studio 默认配置）：
   python3 poc/run_simulation.py --base-url http://127.0.0.1:1234/v1 --model google/gemma-4-e4b
"""
from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path
from typing import Any

ROOT_DIR = Path(__file__).resolve().parent.parent
if str(ROOT_DIR) not in sys.path:
    sys.path.insert(0, str(ROOT_DIR))

from poc.continuity_engine import (
    apply_continuity_diff,
    clean_dialogue_for_tts,
    export_to_ai_studio_storyboard,
)
from poc.llm_client import (
    MockDirectorClient,
    OpenAICompatibleClient,
    build_user_prompt,
    load_director_system_prompt,
)


def run_simulation(
    initial_state_path: Path,
    scenarios_path: Path,
    prompt_md_path: Path,
    output_dir: Path,
    use_mock: bool,
    base_url: str,
    model: str,
    api_key: str,
) -> Path:
    state: dict[str, Any] = json.loads(initial_state_path.read_text(encoding="utf-8"))
    scenarios: list[dict[str, Any]] = json.loads(scenarios_path.read_text(encoding="utf-8"))
    system_prompt = load_director_system_prompt(prompt_md_path)

    output_dir.mkdir(parents=True, exist_ok=True)
    mock_client = MockDirectorClient()
    live_client = OpenAICompatibleClient(base_url=base_url, model=model, api_key=api_key)
    resolved_model = "mock" if use_mock else live_client.resolve_model()
    print(f"开始模拟 5 天连续日记，使用模型: {resolved_model}")

    report_lines = [
        "# Phase 0 Continuity PoC 连续模拟报告",
        "",
        f"- **运行模式**：`{'mock (离线状态机验证)' if use_mock else f'live ({base_url} / {resolved_model})'}`",
        f"- **起始角色**：{state['core_profile']['name']}（{state['core_profile']['city']}，宠物：{', '.join(p['name'] for p in state['pets'])}）",
        "",
    ]

    for i, scenario in enumerate(scenarios):
        # 同步当天场景的天气与生理状态（模拟真实世界输入）
        state["environment_state"]["weather"] = scenario["weather"]
        state["environment_state"]["temperature_c"] = scenario["temperature_c"]
        state["environment_state"]["physical_mood"] = scenario["physical_mood"]

        day_idx = int(state["current_day_index"])
        day_dir = output_dir / f"day_{day_idx:02d}"
        day_dir.mkdir(parents=True, exist_ok=True)

        t0 = time.monotonic()
        print(f"  [Day {day_idx} ({i + 1}/{len(scenarios)})] 正在生成分镜与记忆增量...", flush=True)
        if use_mock:
            director_output = mock_client.generate_from_state(state, scenario["user_input"])
        else:
            user_prompt = build_user_prompt(
                state=state,
                user_prompt_or_mood=scenario["user_input"],
                user_selected_item_ids=scenario.get("user_selected_item_ids") or [],
            )
            director_output = live_client.generate_json(system_prompt, user_prompt)
        elapsed = time.monotonic() - t0
        print(f"  [Day {day_idx}] 完成 ({elapsed:.1f}s) -> {director_output.get('vlog_title', '')}")

        storyboard = export_to_ai_studio_storyboard(state, director_output)

        next_scenario = scenarios[i + 1] if i + 1 < len(scenarios) else None
        next_state = apply_continuity_diff(
            state=state,
            director_output=director_output,
            next_weather=next_scenario["weather"] if next_scenario else None,
            next_temperature_c=next_scenario["temperature_c"] if next_scenario else None,
            next_physical_mood=next_scenario["physical_mood"] if next_scenario else None,
        )

        (day_dir / "director_output.json").write_text(
            json.dumps(director_output, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        (day_dir / "studio_storyboard.json").write_text(
            json.dumps(storyboard, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        (day_dir / "continuity_state_after.json").write_text(
            json.dumps(next_state, ensure_ascii=False, indent=2), encoding="utf-8"
        )

        # 汇总进 Markdown 报告
        diff = director_output.get("continuity_diff") or {}
        active_loops = [
            f"{l['title']} (due: D{l.get('due_day_hint') or '?'})"
            for l in next_state["episodic_memory"]["open_loops"]
            if l["status"] == "active"
        ]
        report_lines.extend(
            [
                f"## Day {day_idx}（{state['environment_state']['current_date']} · {scenario['weather']} {scenario['temperature_c']}℃）",
                f"- **用户投喂**：{scenario['user_input']}",
                f"- **成片标题**：{director_output.get('vlog_title')}",
                f"- **穿搭道具**：`{', '.join(diff.get('worn_item_ids') or [])}`",
                f"- **记忆摘要**：{diff.get('new_day_summary')}",
                f"- **今日结束时未完结 Open Loops**：{', '.join(active_loops) if active_loops else '无'}",
                "",
                "| 镜头 | 类型 | 机位 | 带控制标签台词 | 导出 TTS 纯台词 |",
                "| :--- | :--- | :--- | :--- | :--- |",
            ]
        )
        for shot in director_output.get("shots") or []:
            tagged = shot.get("dialogue_with_tags", "").replace("|", "\\|")
            clean = clean_dialogue_for_tts(tagged).replace("|", "\\|")
            report_lines.append(
                f"| #{shot.get('shot_index')} ({shot.get('duration_sec')}s) | `{shot.get('shot_type')}` | `{shot.get('camera_rig')}` | {tagged} | {clean} |"
            )
        report_lines.append("")

        state = next_state

    report_path = output_dir / "simulation_report.md"
    report_path.write_text("\n".join(report_lines), encoding="utf-8")
    return report_path


def main() -> None:
    parser = argparse.ArgumentParser(description="AI Vlog Phase 0 Continuity PoC Runner")
    parser.add_argument("--mock", action="store_true", help="使用离线 Mock 跑通状态机闭环")
    parser.add_argument("--base-url", default="http://127.0.0.1:1234/v1", help="OpenAI 兼容接口地址")
    parser.add_argument("--model", default="auto", help="本地或云端模型 ID（默认 auto 自动读取已加载模型）")
    parser.add_argument("--api-key", default="lm-studio", help="API Key（本机 LM Studio 可任意填写）")
    parser.add_argument(
        "--initial-state",
        default=str(ROOT_DIR / "schemas" / "sample_continuity_state.json"),
        help="初始 Continuity Log JSON 路径",
    )
    parser.add_argument(
        "--scenarios",
        default=str(ROOT_DIR / "poc" / "scenarios_5days.json"),
        help="多日模拟场景配置路径",
    )
    parser.add_argument(
        "--output-dir",
        default=str(ROOT_DIR / "poc" / "output"),
        help="输出目录",
    )
    args = parser.parse_args()

    report_path = run_simulation(
        initial_state_path=Path(args.initial_state),
        scenarios_path=Path(args.scenarios),
        prompt_md_path=ROOT_DIR / "prompts" / "daily_vlog_director.md",
        output_dir=Path(args.output_dir),
        use_mock=args.mock,
        base_url=args.base_url,
        model=args.model,
        api_key=args.api_key,
    )
    print(f"模拟完成！报告已生成: {report_path}")


if __name__ == "__main__":
    main()
