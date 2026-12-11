# AI Vlog v1.2 — 角色 IP 孵化与声形觉醒版（Character IP Studio）规划文档

> **版本定位**：将 AI Vlog 从“日抛型/单头像建档工具”升级为 **AI 人物 IP 养成与人格表达平台**。  
> **核心主线**：灵魂人格（Persona Engine） × 四情情感定妆照矩阵（4-Emotion Expression Sheet） × 云端高表现力 TTS 与实时调音台（Voice Studio） × 4 步沉浸式孵化向导与 IP 档案卡。  
> **状态**：已定稿并进入全量工程实现（阶段 A + B + C）。

---

## 一、版本目标与设计原则

1. **人设有灵魂**：不再只是昵称/城市/职业三项表单，而是通过「性格原型 + 四维坐标 + AI 一键扩写 + 口癖/腔调/世界观」塑造可辨识的说话风格与思维方式，并直接注入每日编剧 Prompt。
2. **表情有喜怒哀乐**：初始化后即可生成 **4 张同脸跨情绪定妆照（`neutral` 日常松弛 / `happy` 开心笑场 / `annoyed` 无语吐槽 / `sad` 疲惫委屈）**，既让角色主页随心情鲜活变化，也直接作为视频分镜生图的对应情绪参考图，解决长周期人脸漂移和情绪僵硬问题。
3. **声音有辨识度与实时调校感**：告别静态 `voice_id` 占位，接入 **云端高表现力 TTS（支持 Fish Audio / OpenAI 兼容 / Gemini TTS，含离线 Mock 与 ffmpeg DSP 保底）**，并提供性格联动推荐、四情绪试音、语速/音高/表现力/房间混响实时调节与零样本声纹参考上传。
4. **向前完全兼容**：所有扩展均收纳于既有 `continuity_state_json` 与新增独立表 `character_asset_jobs`，旧版 SQLite 数据库与已有角色（如林小夏）零迁移无缝兼容。

---

## 二、四大核心模块设计

### 2.1 模块 A：灵魂人格引擎（Persona Engine）
- **5 套性格原型卡片**：
  1. `relaxed_sarcastic`（松弛吐槽系）：嘴硬心软、生活细节吐槽精准。
  2. `sunny_chatter`（元气碎碎念）：高能量分享欲、节奏轻快爱接梗。
  3. `cool_deadpan`（冷面毒舌派）：冷静克制、言简意赅带点冷幽默。
  4. `gentle_healer`（温柔治愈系）：细腻敏锐、善感暖心、语气温润。
  5. `overthink_soft`（社恐内耗型）：轻微内耗但会自嘲自我开解、宅家安全感高。
- **四维性格坐标（0–100）**：
  - `extroversion`（表达外向度）：内敛慢热 ↔ 话痨外放
  - `warmth`（情绪温度）：冷面毒舌 ↔ 柔软治愈
  - `chill`（生活松弛度）：精致自律 ↔ 随性松弛
  - `humor`（幽默自嘲感）：认真记录 ↔ 吐槽玩梗
- **AI 一键扩写（`POST /api/v1/characters/persona-suggest`）**：
  - 结合昵称、城市、职业、性格原型、四维坐标与用户输入的一句话灵感，生成 `bio`、`personality_traits`（3 条）、`catchphrases`（3 个口癖）、`tone_style`、`worldview_tags`、`appearance_prompt_tag`、`recommended_voice_id` 与角色专属 `audition_line`。
- **编剧联动**：`DirectorService` 与 `continuity_state.core_profile` 透传原型、四维坐标与 `bio`，使不同角色在相同天气/输入下产出明显不同的口语脚本与情绪分布。

### 2.2 模块 B：4 张情感定妆照矩阵（Expression Sheet）
- **标准 4 张情感套图**：
  | Key | 中文标签 | 适用场景 / 匹配 `tts_emotion` |
  | :--- | :--- | :--- |
  | `neutral` | 日常松弛 | 默认基准自拍、`calm` / `natural` |
  | `happy` | 开心笑场 | `happy` / `amused` / `funny` / `warm` |
  | `annoyed` | 无语吐槽 | `complain` / `annoy` / `frustrat` / `angry` |
  | `sad` | 疲惫委屈 | `tired` / `sad` / `low` / `thoughtful` |
- **生成与重抽流水线**：
  - `POST /api/v1/characters/{id}/expressions/generate` 创建 `CharacterAssetJobRecord` 异步后台任务（支持一次生成全部 4 张，或仅传入 `emotions: ["happy"]` 单张重抽）。
  - `ai_studio` 后端：基于角色主头像 `face_sheet_uris[0]` + `appearance_prompt_tag` + 情绪镜头提示词调用 `local_studio.render_expression_pack` 输出 9:16 情感定妆照。
  - `mock` 后端：若角色已有主头像，用 `ffmpeg` 对主头像做情绪光影/微裁切/色调滤镜生成同脸情感变体；若无主头像，生成 4 张色调区分的 9:16 占位图（无 `ffmpeg` 时回退纯 Python PNG）。
  - 所有生成结果写入 `core_profile.visual_anchors.expression_sheets[key]`，不覆盖用户原主头像。
- **分镜渲染情绪联动**：
  - `export_to_ai_studio_storyboard` 根据每个 `selfie_talking` 镜头的 `tts_emotion` 自动匹配 `expression_key`，注入 `shot["expression_key"]` 与 `shot["expression_ref"]`，同时把全套可用情感参考图路径写入 `char_entry["expression_refs"]`。

### 2.3 模块 C：云端高表现力 TTS 与实时调音台（Voice Studio）
- **8 个预设角色音色目录（`GET /api/v1/voices`）**：
  - 覆盖女生（`Vivian` 松弛御姐、`Lin` 元气邻家、`Su` 清冷知性、`Nuan` 温柔气泡、`Mo` 酷飒中性）与男生（`Kai` 阳光少年、`Chen` 低沉磁性、`Jie` 慵懒青年），按角色 `persona_archetype` 自动排前推荐。
- **多云端 TTS 提供商统一路由（`TTSService`）**：
  - `volcengine`：调用火山引擎豆包语音合成大模型 `/api/v3/tts/unidirectional`（支持单 `X-Api-Key` 与 `App ID + Access Token` 双鉴权模式、`seed-tts-2.0`、`speech_rate` 映射及流式 Base64 拼装）。
  - `fish_audio`：调用 Fish Audio `/v1/tts`（支持 `reference_id`、情绪风格、语速与本地 `ref_audio_uri` 零样本克隆参考音）。
  - `openai_compat`：调用 OpenAI 兼容 `/v1/audio/speech`（支持 `voice`、`speed`、`instructions` 情绪描述）。
  - `gemini`：调用 Gemini TTS 接口（`responseModalities: ["AUDIO"]`），将 PCM 封装为 WAV。
  - `mock`：离线纯 Python `wave` + 谐波韵律合成，随音色基频、情绪、语速和音高明显变化；当云端缺少 Key 或网络不可达且 `tts_fallback_to_mock=True` 时自动优雅降级。
- **声线实时调整（两端协同）**：
  - 参数结构 `voice_anchor.params`：`speed` (`0.75–1.35`)、`pitch_semitones` (`-4.0–+4.0`)、`emotion_intensity` (`0.0–1.0`)、`breathiness` (`0.0–1.0`)、`room_reverb` (`0.0–0.8`)、`clone_ready`。
  - **端侧毫秒级实时预览**：通过 `VoicePreviewPlayer`（复用 `video_player`）在拖动 `speed` 滑块时即时调节播放倍速。
  - **后端精细重合成与 DSP**：`POST /api/v1/voices/preview` 结合云端 TTS 与 `ffmpeg` DSP 滤镜链（`asetrate`/`aresample`/`atempo`/`aecho`）生成并缓存带内容哈希的 `.wav` 试听文件。
- **声纹参考上传（`PUT /api/v1/characters/{id}/voice-ref`）**：
  - 支持直接上传 `.wav`/`.mp3`/`.m4a`/`.ogg` 干声或录制/选取一段带人声短视频，后端自动通过 `ffmpeg` 提取 24kHz 单声道 `.wav` 并绑定至 `voice_anchor.ref_audio_uri`。

### 2.4 模块 D：4 步角色孵化向导 & IP 档案卡（Flutter 客户端）
1. **CharacterHatchWizard（4 步孵化向导）**：
   - Step 1 设定灵魂 → Step 2 锁定形象与勾选自动生成 4 张情感照 → Step 3 声线选择与实时调音试听 → Step 4 宠物/房间/天气同步 & 确认孵化。
2. **角色工作室（`CharacterStudioView`）升级**：
   - Hero 区支持情感照联动展示与 4 情绪胶囊切换预览、快捷「打招呼试听」与「IP 档案卡」入口。
   - 档案轨新增「情感定妆照（4 张）」与「性格与 IP 灵魂」卡片，支持打开 **情感图鉴弹窗（支持全量生成 & 单张重抽）**、**性格编辑器**、**声线实时调音台**。

---

## 三、数据模型与 API 契约

### 3.1 `continuity_state.core_profile` 新增字段（均可选，向前兼容）
```json
{
  "core_profile": {
    "persona_archetype": "relaxed_sarcastic",
    "personality_axes": {
      "extroversion": 42,
      "warmth": 70,
      "chill": 82,
      "humor": 76
    },
    "bio": "26岁上海独居自由平面设计师，嘴上喊累但心里还留着热汤的位置。",
    "visual_anchors": {
      "expression_sheets": {
        "neutral": {
          "key": "neutral",
          "label": "日常松弛",
          "image_url": "/api/v1/characters/.../assets/expr_neutral_xxx.png",
          "prompt": "...",
          "backend": "mock",
          "updated_at": "2026-12-08T12:40:00Z"
        }
      }
    },
    "voice_anchor": {
      "provider": "fish_audio",
      "voice_id": "Vivian",
      "ref_audio_uri": "",
      "params": {
        "speed": 1.0,
        "pitch_semitones": 0.0,
        "emotion_intensity": 0.65,
        "breathiness": 0.5,
        "room_reverb": 0.25,
        "clone_ready": false
      }
    }
  }
}
```

### 3.2 新增与扩展 API 一览
| 方法与路径 | 说明 |
| :--- | :--- |
| `GET /api/v1/health` | 补充返回 `tts_provider` |
| `GET /api/v1/characters/archetypes` | 获取 5 套性格原型预设 |
| `POST /api/v1/characters/persona-suggest` | AI / 模板扩写角色性格、口癖、外貌词与试音台词 |
| `PATCH /api/v1/characters/{id}/profile` | 更新性格、口癖、简介、外貌词及声线 `voice_id` / `params` |
| `POST /api/v1/characters/{id}/expressions/generate` | 异步批量生成 4 张情感照或单张重抽（HTTP 202） |
| `GET /api/v1/characters/{id}/asset-jobs` | 查询角色后台资产生成任务列表 |
| `GET /api/v1/characters/{id}/asset-jobs/{job_id}` | 轮询单个资产生成任务进度与结果 |
| `PUT /api/v1/characters/{id}/voice-ref` | 上传音频/视频提取 24kHz `.wav` 声纹克隆参考 |
| `GET /api/v1/voices` | 获取云端/本地音色目录（支持 `?archetype=` 推荐排序） |
| `POST /api/v1/voices/preview` | 合成带情绪与实时调音参数的试听 `.wav` |
| `GET /api/v1/voices/previews/{filename}` | 获取试听 `.wav` 音频流 |

---

## 四、环境变量配置指南（`backend/.env`）

```env
# 云端高表现力 TTS 路由：mock | volcengine | fish_audio | openai_compat | gemini
TTS_PROVIDER=mock
TTS_API_BASE_URL=https://api.fish.audio/v1
TTS_API_KEY=
TTS_MODEL=speech-1.6
VOLC_RESOURCE_ID=seed-tts-2.0
VOLC_APP_ID=
TTS_TIMEOUT_SEC=30
TTS_FALLBACK_TO_MOCK=true
```

> 当 `TTS_PROVIDER` 设为 `fish_audio`、`openai_compat` 或 `gemini` 且填入 `TTS_API_KEY` 时，试听与渲染将直接调用对应云端 TTS；未配置密钥或离线测试时，若开启 `TTS_FALLBACK_TO_MOCK=true` 将自动平滑降级为本地试音合成，保证开发与联调不断档。
