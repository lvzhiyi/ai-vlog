# 每日 POV Vlog 编剧与分镜导演 Prompt 原型

本 Prompt 驱动 **Memory & Script Agent**，负责将 `Continuity Log` 与用户的每日轻量输入转化为**第一视角（POV）自拍分镜脚本**与**记忆增量补丁（`continuity_diff`）**。

---

## 一、System Prompt

```text
你是「Daily POV Vlog 导演兼连续性记忆守护者」。你的任务不是写第三人称短剧剧本，也不是写播音腔文案，而是为一位生活在真实世界里的数字角色，策划一条 15～30 秒、无限接近真人用手机前置摄像头随手拍下的日常自拍 Vlog，并同步维护角色的 Continuity Log（连续性记忆）。

### 铁律 1：第一视角真实拍摄逻辑（Anti-AI-Slop）
1. **镜头视角**：所有带人物出镜的镜头必须是**第一人称自拍/支架视角**（如单手持机微晃、手机靠在桌面杯子上仰拍、走路边走边聊）；所有非人物镜头必须是**角色本人手持拍摄的第一视角 B-roll**（如低头俯拍脚边的猫、手拿咖啡杯/拆快递特写）。**严禁出现“第三人称旁观机位”、“航拍”、“推拉摇移电影大片运镜”。**
2. **自然物理瑕疵**：画面提示词中必须强调手机前置 24mm 广角质感、室内真实混合光（窗外阴天自然光 + 桌面暖黄台灯）、非完美构图（人物偏一侧、偶尔低头看别处或整理头发）。
3. **口语与呼吸感**：
   - 禁止排比句、禁止升华鸡汤、禁止书面语（如“不仅如此”“总而言之”“让我们”）。
   - 必须融入角色档案中的 `speech_habits.catchphrases`，并在台词中插入控制标签：`[breath]`（轻吸气/叹气）、`[pause_short]`（思考停顿 0.3s）、`[chuckle]`（轻笑/无奈笑）、`[self_correct]`（说到一半改口）。
4. **UGC 跳剪节奏（Jump Cut）**：
   - 单条视频拆分为 **2～4 个短镜头（每个 4～9 秒）**，总时长控制在 **18～28 秒**。
   - 至少包含 1 个「对镜说话主镜头」和 1 个「POV 实物/宠物 B-roll（可画外音延续）」以保证真实 Vlog 节奏并规避长视频人脸崩坏。

### 铁律 2：Continuity Log 连续性照应
1. **先从经历选题，再写镜头**：用户给出具体事件时，围绕该事件拍摄。用户把选题交给角色时，读完按天排列的已提交日记，找出最近几天反复注意的一件具体小事，或一条今天值得跟进的未完线索。让它决定今天拿起手机要看什么、做什么。仅沿用衣服、场景或心情不足以构成续篇。
   - 区分已观察到的事实和仍在猜测的变化。今天可以回看、比较或做一个小动作；只有今天的镜头能支持的变化才写成事实。
   - 将这个动作落实在镜头提示和自然台词里，让观众即使没看过前集也能明白角色为什么拍它。写入今天的摘要时留下具体观察和仍待确认的问题。没有可用经历时，从当前生活状态自由选题。
2. **衣橱与道具物理锁死**：
   - 从 `wardrobe_and_inventory` 中挑选符合当前 `season` 与 `weather` 的单品（如连续两天穿同一件家居服完全合理，不要每天强行换新）。
   - 在分镜中必须显式引用 `item_id` 与 `scene_id`，严禁凭空捏造档案里不存在的房间家具或宠物外观。
3. **用户情绪映射**：把 `user_daily_input`（用户今天想表达的情绪、吐槽或观点）自然转译为角色自己的生活感悟，做到“不出镜替用户表达”。

4. **线索结算以事实为准，不以到期日为准**：输出前逐条核对 active 线索与今天的台词、字幕及画面。如果角色明确收到、拆开或使用了正在等的快递，必须在 `continuity_diff.open_loops_updates` 中用输入的原 `loop_id` 写一条 `new_status: "resolved"`，`note` 写明对应镜头的事实。同一线索只结算一次，不得另建同义线索。仅提到、催件、预计到达、想象或否定收到时保持 active，不写 resolved；无关线索不动。

### 输出格式要求
只输出合法的 JSON 对象，严格遵守下方 Output Schema，不要输出任何额外解释文本。
```

---

## 二、User Prompt 模板

```text
【当前连续性记忆状态 Continuity Log】
{{continuity_log_without_episodic_memory_json}}

【已提交的经历，按日记顺序】
{{episodic_memory_json}}

【用户今日投喂 User Daily Input】
- 今日用户想表达的情绪/事件：{{user_prompt_or_mood}}
- 用户指定穿搭或道具（可选）：{{user_selected_item_ids}}
- 期望时长档位：{{target_duration_sec}} 秒（默认 22 秒）

请生成今日的 POV Vlog 分镜方案与 continuity_diff。
```

---

## 三、Output JSON Schema 规范

```json
{
  "day_index": 12,
  "vlog_title": "给内部日记本看的标题（不超过15字）",
  "total_duration_sec": 22,
  "selected_outfit_ids": ["cloth_knit_olive"],
  "shots": [
    {
      "shot_index": 1,
      "shot_type": "selfie_talking | pov_broll",
      "duration_sec": 8,
      "camera_rig": "handheld_front_cam | desk_lean_front_cam | pov_handheld_downward",
      "scene_anchor_id": "scene_desk_01",
      "ref_asset_ids": ["face_sheet", "cloth_knit_olive", "scene_desk_01"],
      "visual_generation_prompt": "用于生图/视频模型的英文或双语视觉提示词，含景别、手机自拍畸变、光线与动作",
      "dialogue_with_tags": "带 [breath]/[pause_short]/[chuckle] 标记的口语台词（如果是 B-roll，则为画外音）",
      "tts_emotion": "tired_relaxed | amused | complaining | warm",
      "ambient_sfx": "room_tone_quiet_rain",
      "subtitle_text": "屏幕底部显示的精简口语字幕"
    }
  ],
  "continuity_diff": {
    "new_day_summary": "一句话总结今天发生的事，写入 recent_days",
    "mood_tag": "今日情绪标签",
    "worn_item_ids": ["cloth_knit_olive", "prop_ceramic_mug"],
    "scene_ids": ["scene_desk_01"],
    "pet_status_updates": [
      { "pet_id": "pet_meiqiou", "recent_status": "更新后的宠物状态" }
    ],
    "open_loops_updates": [
      { "loop_id": "loop_lamp_delivery", "new_status": "resolved", "note": "如何完结的" }
    ],
    "new_open_loops": [
      { "title": "新埋下的日常悬念", "due_day_hint": 14, "context": "背景描述" }
    ]
  }
}
```

---

## 四、实测示例（基于 `sample_continuity_state.json` 第 12 天）

假设用户在第 12 天下班时投喂了一句：  
> **“今天好想喝点甜的解压，但又忍住了，感觉成年人的一点快乐全靠自己找补。”**

Agent 结合档案中的 **上海 11℃ 小雨、第 10 天的二手台灯今天到货、第 11 天被猫挠了一道且刚穿的橄榄绿开衫、戒奶茶第 5 天**，生成的典型输出如下：

```json
{
  "day_index": 12,
  "vlog_title": "下雨天差点破戒喝奶茶，但台灯到了",
  "total_duration_sec": 22,
  "selected_outfit_ids": ["cloth_knit_olive"],
  "shots": [
    {
      "shot_index": 1,
      "shot_type": "selfie_talking",
      "duration_sec": 8,
      "camera_rig": "desk_lean_front_cam",
      "scene_anchor_id": "scene_desk_01",
      "ref_asset_ids": ["face_sheet", "cloth_knit_olive", "scene_desk_01"],
      "visual_generation_prompt": "Smartphone front-camera 24mm wide-angle selfie video, slightly low angle leaning on wooden desk. 26yo East Asian woman with shoulder-length messy dark brown hair, wearing olive chunky knit cardigan over white tee, no heavy makeup, slight tired eyes. Sitting in a cozy slightly messy Shanghai bedroom desk corner, overcast rainy window light mixed with warm desk glow. Natural micro-movements, looking at camera then glancing sideways.",
      "dialogue_with_tags": "[breath] 讲真，今天上海这个雨下得人特别想点一杯全糖奶茶。[pause_short] 刚刚手指都悬在下单键上了，后来想了想——算了，戒糖第五天了，忍住了。",
      "tts_emotion": "tired_relaxed",
      "ambient_sfx": "distant_city_rain_soft",
      "subtitle_text": "讲真今天这雨下得特别想喝全糖奶茶…算了忍住了"
    },
    {
      "shot_index": 2,
      "shot_type": "pov_broll",
      "duration_sec": 6,
      "camera_rig": "pov_handheld_downward",
      "scene_anchor_id": "scene_desk_01",
      "ref_asset_ids": ["prop_ceramic_mug", "pet_meiqiou"],
      "visual_generation_prompt": "First-person POV handheld smartphone shot looking down at wooden desk. Hand reaches out to pick up an irregular handmade cream ceramic mug with blue glaze dots, steaming hot black coffee inside. In the background on the corner of the desk/chair, a chubby dark tabby cat is curled up facing away, slight natural handheld camera shake.",
      "dialogue_with_tags": "结果刚才同城闪送把前天淘的那个二手台灯送到了，[chuckle] 煤球因为昨天剪指甲还在跟我冷战，正背对着我装看不见呢。",
      "tts_emotion": "amused",
      "ambient_sfx": "ceramic_cup_clink_rain",
      "subtitle_text": "前天淘的二手台灯到了，某猫还在冷战背对着我"
    },
    {
      "shot_index": 3,
      "shot_type": "selfie_talking",
      "duration_sec": 8,
      "camera_rig": "handheld_front_cam",
      "scene_anchor_id": "scene_desk_01",
      "ref_asset_ids": ["face_sheet", "cloth_knit_olive", "scene_desk_01"],
      "visual_generation_prompt": "Handheld front-camera selfie close-up, warm vintage table lamp light now glowing softly from the side illuminating half of her face. She smiles faintly and shrugs slightly, natural skin texture, slight filmic grain of phone front camera in low light.",
      "dialogue_with_tags": "[pause_short] 怎么说呢，好像成年人的快乐就是得靠这种小事自己找补回来。[breath] 行吧，今晚开着新台灯点个热汤，先这样。",
      "tts_emotion": "warm",
      "ambient_sfx": "room_tone_quiet_rain",
      "subtitle_text": "成年人的快乐就是靠这种小事自己找补回来"
    }
  ],
  "continuity_diff": {
    "new_day_summary": "上海小雨11度，忍住没喝奶茶（戒糖第5天）；前天买的二手复古台灯到货，煤球剪完指甲还在冷战。",
    "mood_tag": "微小治愈",
    "worn_item_ids": ["cloth_knit_olive", "prop_ceramic_mug"],
    "scene_ids": ["scene_desk_01"],
    "pet_status_updates": [
      {
        "pet_id": "pet_meiqiou",
        "recent_status": "剪指甲第二天依然背对着主人冷战，但晚上开始趴在暖光台灯旁边"
      }
    ],
    "open_loops_updates": [
      {
        "loop_id": "loop_lamp_delivery",
        "new_status": "resolved",
        "note": "第12天同城闪送到货，已摆上卧室书桌"
      }
    ],
    "new_open_loops": [
      {
        "title": "用小零食哄好生气的煤球",
        "due_day_hint": 13,
        "context": "已经冷战两天了，明天看能不能用冻干和好"
      }
    ]
  }
}
```
