# AI Vlog Flutter 工程对照和验收

参考工程：`/Users/lv/work/randian/course_student_app`（只读）；下表路径分别相对两个工程。两边的 `pubspec.yaml`、`pubspec.lock` 和生产代码均已核对。只修改 AI Vlog/app；没有接入 SpecLock，没有改后端、提交或发布。

| 范围 | 班期课实际调用点 | AI Vlog 实现 |
|---|---|---|
| 入口与依赖 | `lib/main.dart`、`lib/bootstrap/bootstrap.dart`、`lib/app.dart` | `main → bootstrap → AiVlogApp`；启动创建并注入仓库，根组件持有路由并在卸载时释放网络客户端。测试可替换仓库。 |
| 路由 | `lib/router/app_routes.dart`、`lib/router/app_router.dart` | 同路径。go_router 17.5.0 + go_router_builder 4.5.3 生成首页、个人中心、渲染、播放器路由。三个主标签保留在同一页面，保留滚动位置、草稿与渲染任务。依赖临时状态的页面从外部直接打开时回主页。档案和抽屉保留局部转场。 |
| 状态 | `lib/pages/home/controller.dart`、`lib/pages/home/state.dart` | `lib/pages/{character_studio,daily_create,diary_timeline}/{controller,state}.dart`，flutter_bloc 9.1.1、equatable 2.1.0。主页控制器协调切换角色、清理上一角色草稿和写入后的时间线刷新。异步晚到的请求不能覆盖已切换的角色。 |
| 请求、接口模型 | `lib/net/net_manager.dart`、`lib/pages/learn/models/upcoming_lives_response.dart` | `lib/net/api_client.dart` 只处理传输/状态；`lib/data/{character,diary_entry}/` 内的仓库负责协议及模型解码。Dio 5.9.0；Freezed 4.0.3、freezed_annotation 3.1.0、json_serializable 6.15.2、json_annotation 4.12.0、build_runner 2.17.1。保留 snake_case 字段、旧的默认值、未知记忆字典和嵌套写回。视频保存也用 Dio 流式下载。 |
| 普通偏好 | `lib/global/storage/preferences_store.dart` | 同路径，shared_preferences 2.5.3；头像仍使用原 `creatorAvatar` 键，保留颜色、预设和本地文件路径。path_provider 2.1.6 用于本地文件。 |
| 骨架屏 | `lib/pages/learn/widgets/learn_skeleton.dart` | `lib/widgets/common/app_skeleton.dart` + `lib/pages/daily_create/view.dart` 等真实页面。skeletonizer 3.0.0 的 `Skeletonizer.zone` 与 `Bone` 驱动，减少动态效果时改为实色。草稿卡每张保留 9:16 缩略图、长短双行和 180 毫秒交替；没有旧的自绘闪动组件。 |
| 图片、刷新、主题与组件 | `lib/widgets/common/app_network_image.dart`、`app_refresh_view.dart`、`lib/resources/theme.dart` | 公共图片使用 cached_network_image 4.0.7，角色和日记下拉刷新使用 easy_refresh 3.5.1；主题和触感在 `lib/resources/`，磨砂、按压、弹层等在 `lib/widgets/common/`，跨页面的记忆账本在 `lib/widgets/business/`。 |

**保留的差异：**Vlog 接口直接返回对象/列表，以 HTTP 状态和 `detail` 表示错误；没有引入班期课响应包装、登录守卫、令牌存储、加密、私有地址或凭据。Retrofit 在参考工程有依赖声明，未发现 `lib/` 内的实际调用；此处沿用 Dio。普通日记 MP4 使用 `video_player`，头像选择用 `image_picker`、保存相册用 `gal`，不引入直播授权。保留原型的相机天幕、渐隐磨砂、穿搭和头像轮盘、抽屉弹簧、顶部提示。没有额外引入日志面板、渠道构建或启动屏。

## 验证

- `flutter analyze --no-pub` 无问题；`flutter test --no-pub` 13 项通过。包含旧头像文件路径和颜色复读、旧 JSON 往返、角色切换晚到响应、改词、渲染、写入、快速抽屉和连续提示。草稿测试在正常入口挂起请求，测量 9 块骨架的布局，验证文字双行有宽度、9:16 比例，以及转换中和结束后的状态。
- `flutter build apk --debug --no-pub --target-platform android-arm64` 成功。[安装包](build/app/outputs/flutter-apk/app-debug.apk)；[摘要](build/architecture/apk.sha256)。
- 最终包覆盖安装在 Android API 37 只读模拟器，逻辑画布 390 × 844；覆盖安装前后本机的橙色头像偏好一致。读取上一版联调 SQLite 的独立副本（2 位角色），通过未修改的 FastAPI 服务生成分镜、渲染、预览、返回、写入。林小夏从 Day 15 到 Day 16，日记列表新条目为「已写入记忆」；个人中心仍显示 2 位角色。编剧/渲染为 mock。只在测试代理延迟草稿回复，以便截取加载中间态。
- [最终包八个状态截图](build/architecture/regression.jpg) · [草稿骨架原图](build/architecture/loading.png) · [草稿成稿原图](build/architecture/draft.png) · [静态检查](build/architecture/analyze.log) · [测试](build/architecture/test.log) · [构建](build/architecture/build.log)。模拟器、测试代理与隔离后端已关闭。
- 本轮未验真实 AI 成片、真机性能、iOS 构建和真机触感；未重做六项动效逐帧比对。调试包保留既有默认本地接口配置，独立手机运行仍需能连上 AI Vlog 后端。
