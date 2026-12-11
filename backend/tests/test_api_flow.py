"""FastAPI 后端闭环与 Continuity 状态机回归测试。"""
from __future__ import annotations

import json
from pathlib import Path

from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app.config import Settings
from app.db import get_db
from app.main import create_app
from app.services.continuity import (
    apply_continuity_diff,
    clean_dialogue_for_tts,
    export_to_ai_studio_storyboard,
    map_tts_emotion,
)
from app.services.render_router import _fallback_solid_png_bytes
from app.config import get_settings


def _build_test_client(
    tmp_path: Path,
    ai_studio_engine_dir: Path | None = None,
) -> tuple[TestClient, Settings]:
    db_file = tmp_path / "test_aivlog.db"
    exports_dir = tmp_path / "exports"
    assets_dir = tmp_path / "assets"
    test_engine = create_engine(
        f"sqlite:///{db_file.as_posix()}",
        connect_args={"check_same_thread": False},
        future=True,
    )
    TestingSession = sessionmaker(
        bind=test_engine, autoflush=False, autocommit=False, expire_on_commit=False
    )
    settings = Settings(
        database_url=f"sqlite:///{db_file.as_posix()}",
        director_mode="mock",
        render_backend="mock",
        exports_dir=exports_dir,
        assets_dir=assets_dir,
        ai_studio_engine_dir=str(ai_studio_engine_dir or (tmp_path / "fake_ai_studio")),
    )
    app = create_app(settings_override=settings, session_factory=TestingSession)

    def override_get_db():
        db = TestingSession()
        try:
            yield db
        finally:
            db.close()

    app.dependency_overrides[get_db] = override_get_db
    app.dependency_overrides[get_settings] = lambda: settings
    return TestClient(app), settings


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


def test_end_to_end_app_lifecycle(tmp_path: Path) -> None:
    client, settings = _build_test_client(tmp_path)
    with client:
        # 1. 健康检查 + 样例角色自动加载
        root_health = client.get("/health")
        assert root_health.status_code == 200
        health = client.get("/api/v1/health")
        assert health.status_code == 200
        assert health.json()["director_mode"] == "mock"

        chars = client.get("/api/v1/characters")
        assert chars.status_code == 200
        char_list = chars.json()
        assert len(char_list) == 1
        assert char_list[0]["id"] == "char_linxiaoxia_001"
        assert char_list[0]["current_day_index"] == 12

        # 2. 新建角色并读取其 Continuity Log
        created = client.post(
            "/api/v1/characters",
            json={
                "name": "陆野",
                "city": "杭州",
                "occupation": "独立摄影师",
                "pet_name": "芝麻",
                "weather": "晴",
                "temperature_c": 21,
            },
        )
        assert created.status_code == 201
        new_char = created.json()
        assert new_char["name"] == "陆野"
        assert new_char["continuity_state"]["current_day_index"] == 1
        assert len(new_char["continuity_state"]["wardrobe_and_inventory"]) == 3

        # 3. 为样例角色林小夏生成今日草稿（草稿不应直接推进角色天数）
        draft_resp = client.post(
            "/api/v1/characters/char_linxiaoxia_001/entries/draft",
            json={
                "mode": "manual",
                "user_input": "今天好想喝甜奶茶但忍住了，台灯快递也到了。",
                "selected_item_ids": ["cloth_knit_olive"],
                "target_duration_sec": 22,
            },
        )
        assert draft_resp.status_code == 201
        draft = draft_resp.json()
        assert draft["status"] == "draft"
        assert draft["day_index"] == 12
        assert len(draft["shots"]) == 3

        # 草稿阶段角色仍为 Day 12、diary_version 仍为 1
        lxx_before = client.get("/api/v1/characters/char_linxiaoxia_001").json()
        assert lxx_before["diary_version"] == 1
        assert lxx_before["continuity_state"]["current_day_index"] == 12

        # 4. 审阅微调第 1 镜台词
        edited_shots = draft["shots"]
        edited_shots[0]["dialogue_with_tags"] = "[breath] 讲真，今天终于忍住没点奶茶了。"
        put_resp = client.put(
            f"/api/v1/entries/{draft['id']}",
            json={"title": "忍住奶茶但收到台灯", "shots": edited_shots},
        )
        assert put_resp.status_code == 200
        assert put_resp.json()["title"] == "忍住奶茶但收到台灯"

        # 5. 触发 Mock 渲染并检查任务完成与 storyboard.json 导出
        render_resp = client.post(f"/api/v1/entries/{draft['id']}/render", json={})
        assert render_resp.status_code == 202
        job_id = render_resp.json()["id"]

        job_resp = client.get(f"/api/v1/jobs/{job_id}")
        assert job_resp.status_code == 200
        job_data = job_resp.json()
        assert job_data["status"] == "completed"
        assert job_data["progress"] == 100
        assert job_data["output_video_url"] == f"/api/v1/entries/{draft['id']}/preview.mp4"

        storyboard_file = settings.exports_dir / draft["id"] / "studio_storyboard.json"
        url = job_data["output_video_url"]
        whole = client.get(url)
        assert whole.status_code == 200 and whole.content[4:8] == b"ftyp"
        assert client.head(url).headers["accept-ranges"] == "bytes"
        for spec, expected in [("0-15", whole.content[:16]), ("-8", whole.content[-8:]), ("12-", whole.content[12:])]:
            part = client.get(url, headers={"Range": "bytes=" + spec})
            assert part.status_code == 206 and part.content == expected
        assert client.get(url, headers={"Range": f"bytes={len(whole.content)}-"}).status_code == 416
        assert client.get("/api/v1/entries/missing/preview.mp4").status_code == 404
        assert storyboard_file.exists()
        sb = json.loads(storyboard_file.read_text(encoding="utf-8"))
        assert sb["shots"][0]["line"] == "讲真，今天终于忍住没点奶茶了。"

        # 6. 手动确认写入日记：版本冲突应拒绝，正确版本应推进状态
        conflict_commit = client.post(
            f"/api/v1/entries/{draft['id']}/commit",
            json={"expected_diary_version": 99},
        )
        assert conflict_commit.status_code == 409

        commit_resp = client.post(
            f"/api/v1/entries/{draft['id']}/commit",
            json={"expected_diary_version": 1},
        )
        assert commit_resp.status_code == 200
        committed = commit_resp.json()
        assert committed["entry"]["status"] == "committed"
        assert committed["character"]["diary_version"] == 2
        next_state = committed["character"]["continuity_state"]
        assert next_state["current_day_index"] == 13
        assert next_state["environment_state"]["current_date"] == "2026-12-01"

        inv = {i["item_id"]: i for i in next_state["wardrobe_and_inventory"]}
        assert inv["cloth_knit_olive"]["wear_count"] == 2
        loops = {l["loop_id"]: l for l in next_state["episodic_memory"]["open_loops"]}
        assert loops["loop_lamp_delivery"]["status"] == "resolved"

        # 7. 重复提交同一条目应返回 409
        dup_commit = client.post(f"/api/v1/entries/{draft['id']}/commit", json={})
        assert dup_commit.status_code == 409

        # 8. 日记时间线可查到已提交记录
        entries_resp = client.get("/api/v1/characters/char_linxiaoxia_001/entries")
        assert entries_resp.status_code == 200
        assert len(entries_resp.json()) == 1
        assert entries_resp.json()[0]["status"] == "committed"


def test_assets_wardrobe_keyframes_and_weather_sync(tmp_path: Path, monkeypatch) -> None:
    png_bytes = _fallback_solid_png_bytes((140, 180, 210))
    engine_dir = tmp_path / "ai_studio_engine"
    face_dir = engine_dir / "output" / "_character_refs" / "face"
    styling_dir = engine_dir / "output" / "_character_refs" / "styling"
    outfit_autumn = engine_dir / "output" / "_outfits" / "秋"
    outfit_summer = engine_dir / "output" / "_outfits" / "夏"
    for d in (face_dir, styling_dir, outfit_autumn, outfit_summer):
        d.mkdir(parents=True, exist_ok=True)
    (face_dir / "001_face.png").write_bytes(png_bytes)
    (styling_dir / "002_style.png").write_bytes(png_bytes)
    (outfit_autumn / "knit_01.png").write_bytes(png_bytes)
    (outfit_summer / "tee_02.png").write_bytes(png_bytes)

    client, settings = _build_test_client(tmp_path, ai_studio_engine_dir=engine_dir)
    with client:
        # 1. 参考图与服装库检索、分页、缩略图与路径穿越防护
        refs_resp = client.get("/api/v1/assets/character-refs?category=face&limit=10")
        assert refs_resp.status_code == 200
        refs_data = refs_resp.json()
        assert refs_data["total"] == 1
        assert refs_data["items"][0]["id"] == "face/001_face.png"
        assert [c["name"] for c in refs_data["categories"]] == ["face", "styling"]

        ref_img = client.get(refs_data["items"][0]["thumb_url"])
        assert ref_img.status_code == 200
        assert ref_img.headers["content-type"].startswith("image/")
        assert client.get("/api/v1/assets/character-refs/image?id=../etc/passwd").status_code == 404

        outfits_resp = client.get("/api/v1/assets/outfits?q=knit")
        assert outfits_resp.status_code == 200
        outfits_data = outfits_resp.json()
        assert outfits_data["total"] == 1
        assert outfits_data["items"][0]["id"] == "秋/knit_01.png"
        assert outfits_data["items"][0]["season_fit"] == ["autumn"]
        assert client.get(outfits_data["items"][0]["image_url"]).status_code == 200

        # 2. 创建角色时绑定参考图库头像，并校验资产托管与导出本地路径解析
        created = client.post(
            "/api/v1/characters",
            json={
                "name": "苏晚",
                "city": "上海",
                "occupation": "插画师",
                "avatar_ref_id": "face/001_face.png",
            },
        )
        assert created.status_code == 201
        char = created.json()
        char_id = char["id"]
        assert char["avatar_url"].startswith(f"/api/v1/characters/{char_id}/assets/avatar_")
        assert client.get(char["avatar_url"]).content.startswith(b"\x89PNG")

        # 3. 校验无效 MIME/魔数拒绝，正常二进制上传头像、场景底图
        bad_upload = client.put(
            f"/api/v1/characters/{char_id}/avatar",
            content=b"not-a-png",
            headers={"Content-Type": "image/png"},
        )
        assert bad_upload.status_code == 400

        alt_png = _fallback_solid_png_bytes((220, 120, 90))
        avatar_up = client.put(
            f"/api/v1/characters/{char_id}/avatar",
            content=alt_png,
            headers={"Content-Type": "image/png"},
        )
        assert avatar_up.status_code == 200
        assert avatar_up.json()["diary_version"] == 2
        assert avatar_up.json()["avatar_url"] != char["avatar_url"]

        avatar_lib = client.put(
            f"/api/v1/characters/{char_id}/avatar",
            json={"ref_id": "styling/002_style.png"},
        )
        assert avatar_lib.status_code == 200
        updated_char = avatar_lib.json()
        assert updated_char["diary_version"] == 3

        scene_up = client.put(
            f"/api/v1/characters/{char_id}/scenes/scene_desk_01/image",
            content=png_bytes,
            headers={"Content-Type": "image/png"},
        )
        assert scene_up.status_code == 200
        scene_uri = scene_up.json()["continuity_state"]["core_profile"]["visual_anchors"]["home_scenes"][0]["ref_image_uri"]
        assert scene_uri.startswith(f"/api/v1/characters/{char_id}/assets/scene_scene_desk_01_")

        # 4. 衣橱添置、换图与删除
        add_wardrobe = client.post(
            f"/api/v1/characters/{char_id}/wardrobe",
            json={
                "name": "焦糖色粗针织毛衣",
                "category": "top",
                "outfit_ref_id": "秋/knit_01.png",
            },
        )
        assert add_wardrobe.status_code == 201
        wardrobe_items = add_wardrobe.json()["continuity_state"]["wardrobe_and_inventory"]
        added_item = next(i for i in wardrobe_items if i["name"] == "焦糖色粗针织毛衣")
        assert added_item["season_fit"] == ["autumn"]
        assert added_item["ref_image_uri"].startswith(f"/api/v1/characters/{char_id}/assets/wardrobe_")
        assert client.get(added_item["ref_image_uri"]).status_code == 200

        rebind = client.put(
            f"/api/v1/characters/{char_id}/wardrobe/{added_item['item_id']}/image",
            json={"outfit_ref_id": "夏/tee_02.png"},
        )
        assert rebind.status_code == 200

        # 验证 export_to_ai_studio_storyboard 能把头像 URL 解析为本地真实磁盘路径
        sb = export_to_ai_studio_storyboard(
            rebind.json()["continuity_state"],
            {"day_index": 1, "vlog_title": "试穿", "selected_outfit_ids": [added_item["item_id"]], "shots": []},
            assets_dir=settings.assets_dir,
        )
        char_key = next(iter(sb["characters"].keys()))
        assert Path(sb["characters"][char_key]["ref"]).is_file()
        assert len(sb["characters"][char_key]["outfit_refs"]) == 1
        assert Path(sb["characters"][char_key]["outfit_refs"][0]).is_file()

        deleted = client.delete(f"/api/v1/characters/{char_id}/wardrobe/{added_item['item_id']}")
        assert deleted.status_code == 200
        assert all(
            i["item_id"] != added_item["item_id"]
            for i in deleted.json()["continuity_state"]["wardrobe_and_inventory"]
        )

        # 5. 两段式分镜首帧预览生成与获取
        draft_resp = client.post(
            f"/api/v1/characters/{char_id}/entries/draft",
            json={"mode": "auto", "user_input": ""},
        )
        assert draft_resp.status_code == 201
        entry_id = draft_resp.json()["id"]

        kf_job_resp = client.post(f"/api/v1/entries/{entry_id}/keyframes", json={})
        assert kf_job_resp.status_code == 202
        kf_job = client.get(f"/api/v1/jobs/{kf_job_resp.json()['id']}").json()
        assert kf_job["status"] == "completed"
        assert kf_job["progress"] == 100

        entry_detail = client.get(f"/api/v1/entries/{entry_id}").json()
        assert entry_detail["status"] == "draft"
        assert entry_detail["shots"][0]["keyframe_url"] == f"/api/v1/entries/{entry_id}/keyframes/1.png"
        kf_img = client.get(entry_detail["shots"][0]["keyframe_url"])
        assert kf_img.status_code == 200
        assert kf_img.content.startswith(b"\x89PNG")

        # 6. 城市实时天气同步（monkeypatch 外部请求）
        monkeypatch.setattr(
            "app.routers.characters.fetch_city_weather",
            lambda city, timeout_sec=5.0: ("小雨", 13),
        )
        weather_resp = client.post(f"/api/v1/characters/{char_id}/weather/sync")
        assert weather_resp.status_code == 200
        env = weather_resp.json()["continuity_state"]["environment_state"]
        assert env["weather"] == "小雨"
        assert env["temperature_c"] == 13
