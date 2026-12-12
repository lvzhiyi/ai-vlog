# Vlog 视频生成与重试

Vlog Worker 调用 Studio Engine 的 images、audio、i2v、subtitle、video 阶段。设置 RENDER_BACKEND=ai_studio 才启用。首帧由本地 ComfyUI 提供，已有分镜首帧优先复用。两种视频模式都需要可用的 Studio Engine、FFmpeg 和本地素材。无需启动 Studio Server。

## 本地模式

默认 VIDEO_PROVIDER=studio。AI_STUDIO_ENGINE_DIR 指向含有 .venv、config.toml、studio 和 workflows 的 engine 目录。实际视频模型由 config.toml 的 [i2v] 决定。当前安装版本的本地实现是 ltx_mlx，适用于 Apple Silicon。Linux NVIDIA 主机仅安装 ComfyUI 不能运行这套本地视频配置。需要另接兼容的图生视频适配器或在引擎中增加对应实现。

## fal.ai 可灵 2.6 Pro

确认有素材外发授权和可用的 fal API 余额后，在 Worker 配置下列变量并重启。API 端同样要设置 RENDER_BACKEND=ai_studio（Compose 在 backend/.deploy.env 设置）。密钥仅在运行环境中提供，不要写入仓库。

    RENDER_BACKEND=ai_studio
    VIDEO_PROVIDER=fal_kling
    VIDEO_MODEL=fal-ai/kling-video/v2.6/pro/image-to-video
    FAL_KEY=<运行时密钥>

VIDEO_MODEL 留空也会使用上述模型。无需 VIDEO_ADAPTER 或 Studio Server。仍需 Studio Engine 和本地出图能力。仅向 fal 上传单镜头 PNG 首帧、画面与动作提示词及生成参数。使用原有 TTS 和字幕，关闭模型原生音频。首帧上限 5 MiB，输出 MP4 下载上限 256 MiB。镜头不超过 5 秒请求 5 秒，超过 5 秒请求 10 秒，超过 10 秒需拆分。费用按供应商实际账单核对，未回传金额时数据库记录为未知。

已取得任务 ID 时，重新生成会查询原任务。若请求已发出但没有拿到 ID，自动重提会被阻止。管理员在 fal 控制台核对记录，确认该日记没有正在执行的任务后，在 backend 目录执行以下命令之一。镜头键是 shot-cache 下对应日记目录中状态为 submitting 的 64 位文件名（去掉 .json）。使用与 Worker 相同的存储配置。

    uv run --frozen python -m scripts.recover_fal ENTRY_ID KEY --task-id FAL_REQUEST_ID

仅当确认 fal 未创建该任务时才允许下一次重新提交，可能产生费用。

    uv run --frozen python -m scripts.recover_fal ENTRY_ID KEY --confirmed-absent

命令只更新记录。再从 App 发起一次生成。切回本地时将 VIDEO_PROVIDER 恢复为 studio。

参考 [Kling 模型接口](https://fal.ai/models/fal-ai/kling-video/v2.6/pro/image-to-video/api) 和 [fal 队列](https://docs.fal.ai/model-apis/model-endpoints/queue)。

## 外部适配器

在 backend/.env 设置以下值并重启后端。下面是接入其他供应商的占位示例。

    VIDEO_PROVIDER=adapter
    VIDEO_MODEL=provider/model-version
    VIDEO_ADAPTER=/opt/vlog/bin/video-adapter

只允许管理员安装可信可执行文件。容器部署时需将适配器及其依赖安装到容器内。可通过进程环境 VLOG_VIDEO_* 传入适配器密钥，禁止记录密钥、首帧、提示词和签名 URL。切换前确认素材外发授权和供应商计费规则。不会自动切到其他供应商。

每次调用从 stdin 读取一个 JSON 对象，stdout 只输出一个 JSON 对象。每次调用限时 90 秒。适配器负责鉴权、上传和下载。

- submit 接收 request_id、model、shot、image（本地 PNG 绝对路径）、duration（秒）、motion、prompt 和 aspect_ratio。返回 {"task_id":"..."}。提交结果不确定时会重用 request_id，适配器必须据此去重或查询原任务。
- query 接收 task_id、model 和 output（本地 MP4 目标绝对路径）。返回 {"status":"queued"} 或 {"status":"running"}。完成时先将视频写到 output，再返回 {"status":"succeeded","cost":0.12,"currency":"USD"}。费用可省略。重复查询成功任务时应能重新下载。
- 只有供应商确认终止失败才返回 {"status":"failed"}。下次渲染会重新提交，可能再次计费。网络故障应以非零退出码结束，保留原任务以便恢复。

每镜头轮询约 10 分钟，整条任务还受 WORKER_TIMEOUT_MS 限制，默认 15 分钟。超时后需重新发起渲染。相同输入会继续查原任务。修改供应商、模型、首帧或分镜等会产生新缓存键。替换同路径适配器时应同步更新 VIDEO_MODEL 版本。

## 数据与验证

SHOT_CACHE_DIR 默认在 backend/data/shot-cache，按日记隔离。请放在私有持久卷，禁止公开提供下载。保留任务状态和费用记录，清理时先确认没有待恢复任务。费用来自适配器，不能作为结算凭据。每篇日记由一个 Worker 写入。启用[对象存储](media_storage.md)后会同步镜头状态和片段。常规本地失败会保存可解码的已完成镜头，强制终止本地进程可能丢失本批进度。

在 backend 下使用 TEST_STUDIO_ENGINE_DIR=/path/to/engine .venv/bin/python -m pytest tests/test_shot_video.py -q 可运行真实 CLI 合成测试。测试提供预制首帧和视频片段，不调用外部模型。
