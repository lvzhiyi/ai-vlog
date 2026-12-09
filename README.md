# AI Vlog 角色养成日记 APP

面向不想出镜但拥有表达欲与养成欲用户的 **「第一视角（POV）真人感 AI 虚拟主理人养成日记 APP」**。

## 仓库结构

```text
.
├── docs/       # 产品规划书（project_plan.md）
├── backend/    # FastAPI 业务与编排后端（Continuity Log 状态机、编剧、渲染路由、SQLite/PostgreSQL）
├── app/        # Flutter 跨端 APP（MVVM 分层、端侧 ncnn FFI 桥接预留、三核心 Tab）
├── schemas/    # Continuity Log JSON Schema 与样例状态（林小夏）
├── prompts/    # 每日 POV 编剧导演 System/User Prompt 原型
├── poc/        # Phase 0 连续性 PoC 模拟脚本与报告
└── tests/      # Phase 0 PoC 单元测试
```

## 快速启动与测试

### 1. FastAPI 后端 (`backend/`)

```bash
cd backend
cp .env.example .env            # 默认 DIRECTOR_MODE=mock、RENDER_BACKEND=mock，零外部依赖即可联调
uv sync --python 3.12
uv run uvicorn app.main:app --reload --port 8000
```

运行后端测试：

```bash
cd backend
uv run --offline pytest -v
```

> 若要连接本机 LM Studio 或 `ai-studio` 执行本地实验渲染，可在 `backend/.env` 中将 `DIRECTOR_MODE=llm`、`RENDER_BACKEND=ai_studio`。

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
