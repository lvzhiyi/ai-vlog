# Vlog 媒体存储

默认 STORAGE_PROVIDER=local。单机继续使用现有 data 目录。多主机可以选择私有 S3 桶，API 和 Worker 各用自己的可写工作目录。App 继续通过原有 Vlog 接口访问媒体。

## 范围

| 对象前缀 | 内容 |
| --- | --- |
| assets/characters | 用户头像、角色定妆、衣服、场景、宠物、音色参考 |
| assets/voice_previews | 试听及合成音频 |
| exports | 分镜 JSON、首帧、成片 |
| shot-cache | 镜头视频、第三方任务状态及费用记录 |

Studio 模型、工作流、原始参考图库和缩略图不在同步范围。使用参考图库的 API 主机仍需挂载图库。Studio Engine、ComfyUI 和视频适配器需要在执行相应操作的主机上可用。

## 配置

在 API 与 Worker 的 backend/.env 中配置相同的值。以下桶名为示例，桶需预先创建。S3_ENDPOINT_URL 留空使用 AWS 默认地址，兼容服务填写服务地址，桶名另填。

```dotenv
STORAGE_PROVIDER=s3
S3_BUCKET=example-private-bucket
S3_PREFIX=vlog-production
S3_REGION=us-east-1
S3_ENDPOINT_URL=
```

通过运行环境提供桶访问身份，迁移脚本也需要能读取该身份。可使用 AWS 凭据配置或进程环境变量 AWS_ACCESS_KEY_ID、AWS_SECRET_ACCESS_KEY 和临时凭据的 AWS_SESSION_TOKEN。不要将密钥写入仓库。每个环境使用不同前缀。需要读写该前缀并能区分对象不存在与权限不足，兼容服务应支持 HEAD、GET、PUT、自定义元数据以及迁移使用的条件写入。权限错误会中止请求。

## 迁移已有本地媒体

1. 停止新增任务并等现有任务结束，特别是仍在计费的第三方任务。旧版缓存键可能含本机路径，切换后可能需要重新生成。备份本地数据，选择新桶或空前缀。
2. 在有完整本地数据的 backend 目录运行以下命令。确认 ASSETS_DIR、EXPORTS_DIR 和 SHOT_CACHE_DIR 指向实际目录。第一条只盘点。第二条需要完成上面的 S3 配置，只上传缺失对象，不覆盖同名对象，不删除本地文件。

```bash
uv run --frozen python -m scripts.migrate_media
uv run --frozen python -m scripts.migrate_media --apply
```

3. 核对文件数、字节数和跳过数量。若使用已有前缀，跳过不代表文件内容相同。中断后可以重复执行。重新构建并启动 API 和 Worker，在独立缓存目录验证旧日记播放、新日记生成、头像和试听。
4. 切回 local 前先同步切换后新增和更新的对象。脚本只支持本地向桶迁移。

## 运行限制

S3 模式先上传成片，再把任务标为完成。写入以单个文件为单位，失败时可能留下已上传的中间文件。私有目录需要磁盘空间，首次读取会下载完整文件，之后通过对象元数据和 SHA-256 校验缓存，由 API 处理 Range。当前没有自动清理缓存或删除桶中历史对象。避免清理未结束的镜头任务记录，以免重试时重新计费。使用独立的本地缓存目录，避免和生产本地模式的数据混用。
