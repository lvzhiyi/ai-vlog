# AI Vlog 角色养成日记 APP

面向不想出镜但拥有表达欲与养成欲用户的 **「第一视角（POV）真人感 AI 虚拟主理人养成日记 APP」**。

## 仓库结构

```text
.
├── docs/       # 产品规划书（project_plan.md）
├── backend/    # NestJS 业务 API、MySQL 迁移、Redis 缓存与媒体工作进程
├── app/        # Flutter 跨端 APP（MVVM 分层、端侧 ncnn FFI 桥接预留、三核心 Tab）
├── schemas/    # Continuity Log JSON Schema 与样例状态（林小夏）
├── prompts/    # 每日 POV 编剧导演 System/User Prompt 原型
├── poc/        # Phase 0 连续性 PoC 模拟脚本与报告
└── tests/      # Phase 0 PoC 单元测试
```

## 快速启动与测试

### 1. NestJS 后端

在仓库根目录运行。首次部署生成独立的数据库密码，后续启动复用同一文件。

```bash
test -f backend/.deploy.env || (umask 077 && openssl rand -hex 32 | sed 's/^/MYSQL_PASSWORD=/' > backend/.deploy.env)
docker compose --env-file backend/.deploy.env up -d --build --wait
curl -fsS http://127.0.0.1:8000/health
```

Flutter 继续访问 `/api/v1`。MySQL 8.4 保存角色、日记与任务，Redis 缓存音色目录。NestJS 在启动时执行版本化迁移。首次启动遇到空库时，从只读挂载的 `backend/data/aivlog.db` 导入旧数据；没有旧库时加载样例角色。切换前先停止旧服务写入，备份 SQLite、`backend/data/assets` 和 `backend/data/exports`。媒体文件继续从这两个宿主机目录提供。MySQL 和 Redis 分别使用命名卷。

**目录**

| 位置 | 职责 |
| --- | --- |
| `backend/src/character`、`entry`、`asset`、`voice` | 按业务域组织 Nest 模块、控制器、服务、DTO 和实体 |
| `backend/src/config`、`database` | MySQL 连接、版本迁移、样例数据与 SQLite 导入 |
| `backend/src/core` | 健康检查、Redis 客户端与 Python 进程通信 |
| `backend/workers`、`backend/app/services` | 编剧、连续性计算、语音与渲染。NestJS 管理 HTTP、持久化和任务恢复 |

**生成模式与本地开发**

Compose 默认使用 mock 编剧、渲染和 TTS。需要真实服务时，在 `backend/.deploy.env` 设置 `DIRECTOR_MODE`、`RENDER_BACKEND`、`TTS_PROVIDER` 及 `LLM_BASE_URL`。供应商密钥从 `backend/.env` 读取。可设置 `STUDIO_ENGINE_DIR` 将素材库只读挂载到容器的 `/studio`。运行真实 Studio 还需要兼容当前系统的引擎虚拟环境，以及该引擎可访问的本地 ComfyUI。

要复用 macOS 上已安装的 Studio，在宿主机运行 NestJS，MySQL 和 Redis 仍由容器提供。以下命令使用 Node.js 24.15+、uv、Python 3.12 和 ffmpeg。

```bash
docker compose --env-file backend/.deploy.env stop api
docker compose --env-file backend/.deploy.env -f compose.yaml -f compose.host.yaml up -d --wait mysql redis
cd backend
test -f .env || cp .env.example .env
uv sync --frozen --python 3.12
npm ci && npm run build
node --env-file=.env --env-file=.deploy.env dist/main.js
```

真实渲染时，云端 TTS 会按分镜生成台词音轨，AI Studio 将这些音轨与动态镜头合成，云端合成失败时任务会报告失败。无台词的镜头保留环境音或静音。

本机模式在 `backend/.env` 中设置 `AI_STUDIO_ENGINE_DIR`、模型服务地址和生成模式。黑盒测试会创建角色与日记，请将 `TEST_API_URL` 指向独立的 mock 测试部署，然后在 `backend/` 下运行 `npm test`。

### 2. Flutter 客户端 (`app/`)

```bash
cd app
flutter pub get
flutter run                     # 默认连接 http://127.0.0.1:8000
# 或指定后端地址：
# flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

运行 Flutter 静态分析与测试：

```bash
cd app
flutter analyze
flutter test
```

### 3. Phase 0 PoC 回归测试

```bash
python3 -m unittest discover -s tests
```
# ai-vlog
