from workers.services.continuity import apply_continuity_diff, clean_dialogue_for_tts, map_tts_emotion


def test_continuity_regressions() -> None:
    # 1. TTS 清洗应去掉呼吸标签、括号舞台提示以及残余空括号
    raw = "（画外音，温暖）[breath] 今天雨下得好大，（[pause_short]）先这样吧。(voiceover) 晚安。"
    cleaned = clean_dialogue_for_tts(raw)
    assert cleaned == "今天雨下得好大，先这样吧。晚安。"

    # 2. 情绪词容错映射
    assert map_tts_emotion("resolved_warm") == "温柔治愈"
    assert map_tts_emotion("thoughtful_low") == "疲惫但松弛地小声倾诉"
    assert map_tts_emotion("amused") == "轻松好笑带点调侃"
    assert map_tts_emotion("unknown_mood") == "自然松弛"

    # 3. open_loops_updates 兼容 status="resolved_in_hand"
    state = {
        "current_day_index": 13,
        "environment_state": {"current_date": "2026-12-01", "weather": "阴", "temperature_c": 14, "physical_mood": "ok"},
        "pets": [],
        "wardrobe_and_inventory": [],
        "episodic_memory": {
            "recent_days": [],
            "open_loops": [
                {
                    "loop_id": "loop_lamp_delivery",
                    "title": "二手复古台灯快递",
                    "status": "active",
                    "created_day": 10,
                    "due_day_hint": 12,
                    "context": "待收货",
                }
            ],
            "milestones": [],
        },
    }
    next_state = apply_continuity_diff(
        state,
        {
            "vlog_title": "快递到了",
            "continuity_diff": {
                "new_day_summary": "台灯到货",
                "open_loops_updates": [
                    {"loop_id": "loop_lamp_delivery", "status": "resolved_in_hand", "note": "已签收"}
                ],
            },
        },
    )
    loops = {l["loop_id"]: l for l in next_state["episodic_memory"]["open_loops"]}
    assert loops["loop_lamp_delivery"]["status"] == "resolved"
    assert next_state["current_day_index"] == 14
