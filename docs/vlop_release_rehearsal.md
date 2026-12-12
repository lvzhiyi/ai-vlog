# VLop 美国区首发｜真实生成验收

本流程用于第 1–2 周的内部验收。目标是用一位有授权素材的虚构角色，在云端跑通 10 条英文日记，记录成本、失败阶段、耗时及成片质量。

## 准备环境

1. 为验收环境准备独立的 Linux GPU 主机、MySQL 数据库、Redis 和媒体目录。维持 API 的私网访问，通过 SSH 隧道或受保护的 HTTPS 入口连接。当前 API 仍处于账号隔离开发前的状态，验收环境保持仅团队可访问。
2. 先确认目标平台支持视频模型。当前本地 LTX-MLX 无法直接迁到 Linux NVIDIA，需先安装并验证[兼容的视频适配器](video_providers.md)。把本机验证过的 Studio 源码版本、工作流和有商用授权的权重放到 GPU 主机，按 Studio 项目锁文件重建 Linux 虚拟环境。将 ComfyUI 与 Studio 放在同一主机，使 Studio 配置通过回环地址访问 ComfyUI。确认所用工作流能找到模型与自定义节点。单独记录 Studio 版本、模型版本、每项商用授权及账单归属。
3. 按仓库的宿主机部署方式运行 NestJS，使 Studio 进程在 GPU 宿主机执行。使用 `AI_STUDIO_ENGINE_DIR` 指向 Studio 引擎，指定独立 `ASSETS_DIR` 和 `EXPORTS_DIR`。设置 `DIRECTOR_MODE=llm`、`DIRECTOR_LANGUAGE=en-US`、`RENDER_BACKEND=ai_studio`、`TTS_FALLBACK_TO_MOCK=false`，以及选定的真实模型和语音配置。生成与播放只用验收角色和合成素材。
4. 从角色素材库挑一个有商用授权的虚构参考图，从 `/api/v1/voices` 选择映射到供应商英文声线的目录 ID。先试听英文，确认读音、节奏与供应商返回状态。

## 生成并记录 10 条样片

在装有 Python 3.12 和 FFmpeg 的机器运行。以下地址使用 SSH 隧道暴露的本地端口，示例参考图 ID 需替换为已批准的目录 ID。

```bash
python3 backend/scripts/rehearse_release.py \
  --origin http://127.0.0.1:8000 \
  --avatar-ref 'face/approved-fictional-avatar.jpg' \
  --voice Vivian \
  --output /tmp/vlop-en-us-rehearsal
```

脚本检查真实编剧、AI Studio 与 TTS 配置，依次生成分镜、首帧、成片并写入记忆。它用 FFprobe 检查成片时长、画幅、音轨和英文字幕轨。每个样片输出脚本和视频，`report.json` 记录通过样本数、阶段耗时、任务 ID、失败阶段和成功样本的渲染 P95。失败会返回非零退出码。

逐条回看英文口播、字幕是否可见且同步、脸和场景是否延续、音画是否一致。用同一时段的供应商账单和 GPU 费用计算总成本，将失败、重试和首帧计入后再除以成功成片数。10 条全部通过后记录实测数据及预算校准结果。这批串行样片用于第 2 周验收，公测另按正式标准验证并发、成功率和留存。

## 并行准备 App Store

确认发布主体、App Store Connect 中的美国区名称、签名和 Bundle ID。准备英文截图、说明、客服网址、隐私政策和审核账号。用真实文字、视频和供应商数据流填写隐私披露与审核材料。签名、公测资格、外部审核和正式上线分别记录验收证据。 [Apple 提交流程](https://developer.apple.com/app-store/submitting/)
