# AI Vlog 角色工坊（Character Atelier）大模块 — UI/UX 与微交互设计规范

> **版本定位**：将原有单薄的「4 步弹窗孵化向导」升级为与 Plasma One 质感对齐的一级首页 Tab 大模块——**角色工坊（Character Atelier）**，同时将新建角色升级为独立全屏多页沉浸式 **角色孵化流程（Hatch Flow, C0–C6）**。  
> **设计基线**：严格沿用 [ui_foundation.md](file:///Users/lv/Desktop/AI%20Vlog/docs/ui_foundation.md) 风格 D v1.2 色彩、圆角、玻璃雾化、悬浮变形抽屉、骨架屏与 `L1 / L2 / L3` 触觉震动矩阵。  
> **可交互原型**：[index.html](file:///Users/lv/Desktop/AI%20Vlog/docs/prototype/index.html)（核心样式与逻辑拆分至 [atelier.css](file:///Users/lv/Desktop/AI%20Vlog/docs/prototype/character/atelier.css) 与 [atelier.js](file:///Users/lv/Desktop/AI%20Vlog/docs/prototype/character/atelier.js)）。

---

## 一、信息架构与导航升级

### 1.1 底部四列全宽渐进玻璃 Tab 栏
在保持 Plasma 全宽均分、渐进雾化底座与单枚激活态乳白胶囊的前提下，底部导航升级为 **4 列均分**：

| 序号 | Tab ID | 标签 | 几何图标语义 | 职责 |
| :---: | :--- | :--- | :--- | :--- |
| `0` | `#tab-studio` | `主页` | 实心屋檐 | 今日指标 `Day N`、双拍摄 CTA、今日档案、待续线索 |
| `1` | `#tab-character` | `角色` | 实心人像 + 闪光星 | **IP 角色工坊主页**：3D 展台、当前角色调校、完整度、Bento 档案与孵化入口 |
| `2` | `#tab-create` | `拍摄` | 实心摄影机 | 黑曜石天幕、3D 液态玻璃穿搭环、分镜草稿 |
| `3` | `#tab-diary` | `日记` | 实心手账本 | 连载时间线、拍立得成片回顾与 Commit |

### 1.2 全局入口收敛
所有历史「孵化新角色」入口统一收口至全屏沉浸式孵化流程 `openHatchFlow()`：
- 角色 Tab 顶栏右上角 `+` 黑曜石天蓝光晕圆钮
- 主页 / 角色 Tab「切换角色」抽屉底部 `+ 孵化新角色`
- P8 个人中心「孵化新角色」列表行

---

## 二、页面流程与状态流转图

```mermaid
flowchart LR
    Tab["角色 Tab 主页 (#tab-character)"] -->|"左右滑动 Coverflow"| Switch["切换当前角色 & 同步氛围雾"]
    Tab -->|"点击情绪四联拨盘"| Mood["主卡 3D 翻转换图 + 氛围染色"]
    Tab -->|"长按拨盘"| Audition["原地声线试听脉冲"]
    Tab -->|"点击 Bento 卡 (FLIP 展开)"| BPages["详情页外壳 (#atelier-page)"]
    BPages --> B1["B1 人格灵魂编辑"]
    BPages --> B2["B2 情感定妆照工坊"]
    BPages --> B3["B3 声线调音台 (暗场)"]
    BPages --> B4["B4 衣橱管理"]
    BPages --> B5["B5 生活世界"]
    BPages --> B6["B6 全息 IP 档案卡 (360° 拖转)"]
    Tab -->|"点击顶栏 ＋ / 继续草稿"| Hatch["全屏孵化流程 (#hatch-flow)"]
    Hatch --> C0["C0 暗场开场"] --> C1["C1 身份档案"] --> C2["C2 灵魂人格"] --> C3["C3 锁定形象"] --> C4["C4 声线选择"] --> C5["C5 世界与总览"] --> C6["C6 破壳仪式 (暗场)"]
    C6 -->|"去看看 TA"| Tab
    C6 -->|"拍第一条 Vlog"| Create["拍摄 Tab (#tab-create)"]
```

---

## 三、视觉与 3D 悬浮交互语言（Pure CSS / Hardware-Feel）

1. **视觉 Token 继承**：
   - 亮场画布 `#F5F7FA`，纯白无框柔影卡 `#FFFFFF`（`24pt` 圆角、`0 4px 20px rgba(15,28,46,0.045)`），墨色 `#111318`，淡蓝主 CTA `#8FD2FF → #6EC0FF`（深墨字 `#0D1520`），Ice `#E8F4FF`，Azure `#1E74D2`。
   - 暗场（`B3 声线调音台`、`B6 全息档案卡`、`C0 开场`、`C6 破壳仪式`）：黑曜石渐变 `#0D0F13 → #16181E → #3E434D`，搭配天蓝 `#8FD2FF` 光环与状态微标点缀。
2. **3D 悬浮与视差层级**：
   - 展台启用 `perspective: 900px` 与 `transform-style: preserve-3d`。
   - 指针移动（`pointermove`）、移动端陀螺仪（`deviceorientation`）及拖拽驱动最大 `±12°`（Bento 卡片悬停/按压为 `±6°`）3D 倾斜；高光反射层（Specular Glint）随倾斜角反向平移；松手后按弹簧曲线 `cubic-bezier(0.22, 1.18, 0.36, 1)`（`600ms`）回正。
   - **Z 轴多层视差**：主立卡处于 `translateZ(20px)`，三枚环绕玻璃悬浮胶囊分别置于 `translateZ(40px / 80px / 120px)`；待机时主卡与胶囊做错峰 `±6px` / `4.2s ease-in-out` 悬浮漂浮，台面阴影同步缩放 `0.92 ↔ 1.0`。
3. **Cards → Page FLIP 形变转场**：
   - 点击任意 Bento 模块卡时，测量卡片 `getBoundingClientRect()`，将 `#atelier-page` 从该矩形位置通过 `clip-path` / `transform` 弹性展开至全屏（`520ms, cubic-bezier(0.22, 1, 0.36, 1)`），同时底层 `#phone-viewport` 轻微缩放到 `0.955`；详情内容按 `80ms` 步长错峰显影；返回时反向缩放回原卡片。
4. **减弱动态效果降级（`prefers-reduced-motion: reduce`）**：
   - 自动停用待机漂浮、指针 3D 倾斜、粒子上升与旋转晶体，保留简洁淡入淡出。

---

## 四、角色 Tab 主页（`#tab-character`）组件清单

1. **固定顶栏（复用渐进玻璃模糊层 `.studio-top-glass`）**
   - 左侧：纯白磨砂胶囊「`角色 · 1/3`」，点击拉起「切换主理人」Floating Morphing Sheet。
   - 右侧：`40×40pt` 黑曜石圆钮 `＋`（天蓝外光晕），点击触发 `L2` 震动并打开全屏孵化流程 `C0`（若已有草稿则弹出继续/重开选择或直接高亮草稿卡）。
2. **A1 · 3D 展台 Hero（高 `400px`）**
   - 台座：拉丝钛金属圆柱 + 磨砂玻璃顶盘（[atelier_pedestal.svg](file:///Users/lv/Desktop/AI%20Vlog/docs/prototype/assets/character/atelier_pedestal.svg)），通过径向遮罩自然融入 `#F5F7FA`。
   - 主卡：`196px` 宽 `9:16` 玻璃边框立卡，根据 A2 当前情绪显示对应定妆照；若角色暂无实拍图（如陈默、苏晚），展示定制渐变 + 艺术首字母与光晕剪影卡兜底。
   - Coverflow 景深：左右各露出一张前后角色卡片，置于 `translateZ(-140px) rotateY(±32deg)`、`blur(2px)`、`opacity: 0.55`。横向滑动超过 `60px` 吸附切换至上一/下一角色（`460ms`），触发 `L1` 震动，同步切换顶部 `#ambient-mist`、全局 `state.activeCharId` 并刷新 `主页 / 拍摄 / 日记`。
   - 三枚 Z 轴环绕玻璃胶囊：情绪（点击→`B2`）、性格原型（点击→`B1`）、声线与跳动 CSS 波形（点击→`B3`）。
3. **A2 · 身份行与情绪四联拨盘**
   - `22px Bold` 角色名 + `SF Pro` `Day N` 徽章；城市与职业副标题；单行灰字 `bio`。
   - 四联情绪拨盘：`日常松弛 / 开心笑场 / 无语吐槽 / 疲惫委屈`，纯白弹性滑块滑动切换。切换后主卡执行 `rotateY(180deg)` 翻转换图（`420ms`），顶部氛围雾按情绪变色（`neutral` 淡蓝、`happy` 暖杏、`annoyed` 灰紫、`sad` 雾蓝），触发 `L1`。
   - 长按任意情绪按钮 `500ms` 原地试听该情绪声线：主卡底部亮起波形条并触发 `playClickTone` 拟真序列音。
4. **A3 · 灵魂完整度圆环（与草稿续孵卡）**
   - 若存在未完成孵化草稿，A3 上方出现蓝色描边续孵卡「`继续孵化 · 第 X/5 步`」，点击直达对应步骤。
   - 完整度白卡：左侧 `56px` SVG 圆环进度（进场从 `0` 动画至当前百分比，如 `78%`），右侧标题与「`补全声纹参考 +8% ›`」等动态建议胶囊，点击直达对应待补全板块。每次补全后圆环即时增长、弹出顶部掉落 Toast 并触发 `L3`。
5. **A4 · Bento 模块网格（2 列，`gap: 10px`）**
   - **人格灵魂（跨 2 列）**：左侧 4 轴 SVG 雷达图（进场从中心展开）+ 右侧原型名称与 3 枚口癖胶囊 → `B1`。
   - **情感定妆照**：`2×2` 四情小图拼贴 + 右上角「`4/4 已生成`」状态胶囊 → `B2`。
   - **声线**：黑曜石深色卡，流动音频波形 + 纯白圆形播放键（点播放键直接在原地试听，点卡片其它区域进入 `B3`）。
   - **衣橱**：`wardrobe_knit.png` 与 `wardrobe_mug.png` 倾斜叠放 + 「`5 件`」标注 → `B4`。
   - **生活世界**：`pet_cat_1.png` + 天气小胶囊「`11° 小雨`」+ 宠物名 → `B5`。
   - **IP 档案卡（跨 2 列）**：全息卡缩略预览，带随倾斜移动的 `conic-gradient` 镭射光带 → `B6`。
6. **A5 · 最近调整时间线**
   - 白卡列表展示最近 3 条调校记录（如「`口癖新增『先躺五分钟』· 2 分钟前 · 撤销`」）。在 B 系列详情页保存后实时头部插入新记录；点击「`撤销`」平滑收起该行、回滚数据并弹出 Toast。

---

## 五、详情页体系（`B1–B6`，统一 `#atelier-page` 外壳）

统一顶部 `<` 返回圆钮 + 居中标题 + 底部吸底保存胶囊（未修改时 `#E6ECF3` 禁用；修改后亮起黑曜石/淡蓝胶囊「`保存 · 已调整 N 项`」，点击经 `420ms` Spinner 加载后触发 `L3` 与 Toast，返回角色 Tab 时对应 Bento 卡闪现一次高亮脉冲）。

| 页面 | 核心组件与交互 | 触觉规则 |
| :--- | :--- | :--- |
| **B1 人格灵魂** | 顶部默认持续 3D 自转且支持手动拖拽旋转的「灵魂晶体」雷达（拖动时暂停自转并自由调整俯仰 `12°–78°` 与水平角度，松手继续自转，双击复位）；4 轴滑杆拖动时雷达实时变形；5 套性格原型 3D Coverflow（切换原型平滑动画重设 4 轴）；口癖增删；`bio` 文本框 + 「✦ AI 扩写」（`600ms` 骨架屏 → 逐字打出）；「她会这样说」实时气泡（停顿 `600ms` 后骨架屏 → 新台词）。 | 滑杆每跨过 `10` 刻度触发 1 次 `L1`（防逐帧震动） |
| **B2 情感定妆照** | 4 张 `9:16` 卡片 `220px` 宽 3D Coverflow；单张「重抽」翻至背面显示环形进度与扫光（`0%→100%` 约 `2.4s`）后翻回更新；顶部「全部重新生成」任务进度胶囊（`排队中 → 1/4 … 4/4 → 完成`）；点击卡片支持全屏倾斜大图预览。 | 单卡完成 `L1`；全量完成 `L3` |
| **B3 声线调音台** | 暗场黑曜石背景（`setStatusBarLight(true)`）；中央 `160px` 3 层脉冲声线球；8 款预设音色横向胶囊（带「推荐」徽章）；5 根竖向液态玻璃推子（语速/音高/表现力/气声/混响）；4 情绪试听键；声纹参考卡支持按住/点击 10s 环形计时录音并绑定 `24kHz`，完整度即时 `+8%`。 | 推子跨刻度触发 `L1`；录音绑定完成 `L3` |
| **B4 衣橱管理** | 3D 倾斜瓷砖网格，复用并同步 `state.wardrobe` 选品与染色状态，支持添加单品占位与试穿预览。 | 选品切换 `L1` |
| **B5 生活世界** | `mood_desk.png` 视差房间头图、伴侣动物改名卡片、城市设置与实时天气同步开关。 | 开关切换 `L1` |
| **B6 全息档案卡** | 全屏深色展柜，正反双面全息卡片（正面：定妆照/名字/原型/Day N；背面：4 轴雷达/口癖/声线参数），支持 `360°` 惯性拖拽旋转与点击翻面，叠加 `conic-gradient` + `color-dodge` 镭射随动光层；底部「保存图片」「分享」触发反馈 Toast。 | 翻面 `L1`；保存/分享 `L2` |

---

## 六、全屏多页孵化流程（`#hatch-flow`, `C0–C6` · Plasma 视频天幕版）

- **持久化电影取景天幕（`.hatch-cinema`）**：彻底抛弃早期迷你 SVG 玻璃罐占位，改为全流程共享同一个无边框 `9:16 / 3:4` 循环动态视频容器——`C0` 铺满全屏、`C1–C5` 弹性收拢为顶部电影感取景天幕（`224px` / `C3 268px`），`C6` 再度展回全屏，全程无黑屏闪断；顶部磨砂 `×` 钮与 5 段细白进度条悬浮于暗角遮罩之上，下方衔接 `28px` 顶圆角 `#F5F7FA` 瓷白面板。
- **关闭草稿保护**：点击 `×` 弹出原生 Floating Morphing Sheet 询问「`保存为孵化草稿？`」（`保存草稿并退出` / `放弃本次孵化` / `继续编辑`）。

| 步骤 | 页面名称 | 核心内容与镜头天幕联动 |
| :---: | :--- | :--- |
| **C0** | 全屏视频开场 | 1:1 对标 Plasma 极简摄影构图：全屏蓝调黄昏创作者循环视频 `hatch_ambient_hero.mp4`，下半部沉入 `#080A0E` 黑曜石渐变；居中极简光圈微标 + `AI Vlog`、两行标题「塑造一个有呼吸感的 TA / 住进你的日常镜头」、**纯白胶囊主按钮**「开始创建角色」与底部草稿继续入口。 |
| **C1** | 身份档案 | 视频天幕平滑收顶至 `224px`，左下角 HUD 实时显影角色大字昵称、城市与职业标签；昵称就地校验（`420ms` 出现 `✓ 「xx」可用，已同步至镜头预览`）。 |
| **C2** | 灵魂人格 | 切换 5 套性格原型时，视频天幕实时叠加对应情绪柔光滤镜并浮现一句角色内心独白；下方复用 `B1` 四维滑杆与「✦ AI 扩写」。 |
| **C3** | 锁定形象 | 顶部天幕展开至 `268px` 作为大画幅呼吸感动态人像预览窗（右上角 `● 9:16 LIVE` 微标）；下方 `AI 人物库` 全量使用真实人像预设（`自然邻家 / 咖啡主理人 / 暮色侧影`），点击切换顶部对应动态定妆视频。 |
| **C4** | 声线选择 | 复用 `B3` 音色胶囊 + 语速/音高精简推子，试听专属台词时顶部天幕底边浮现半透明音频律动波纹。 |
| **C5** | 世界与总览 | 伴侣动物设为**可选开关**（支持 2 款默认实景卡片或自定义上传宠物照片，也可关闭跳过）；常驻房间支持 **3 套实景示例图卡片**或**自定义上传房间照片**；底部附可点击「`修改 ›`」直跳回对应步骤的汇总确认卡，天幕同步显示生活世界缩略图摘要。 |
| **C6** | 全屏觉醒谢幕 | 回归 `100%` 全屏角色动态视频大片，底部以 `2px` 极简流光进度线 + 单行渐隐状态文案走完 4 步初始化（`~2.4s`），随后触发 `L3` 与顶部 Toast，呈现纯白主胶囊「进入角色工坊」（写入 `state.characters` 并切至 `#tab-character`）与玻璃次胶囊「拍第一条 Vlog」。 |

---

## 七、素材与兜底说明

1. **已生成 & 编码素材（位于 [assets/character](file:///Users/lv/Desktop/AI%20Vlog/docs/prototype/assets/character)）**：
   - `hatch_dusk_hero.jpg`、`char_preset_male.jpg`、`arch_overthink.jpg`：由图像生成模型产出的高质感摄影/3D 渲染素材。
   - `char_preset_dusk.jpg`：由于第三张人像生成触发临时 `HTTP 503` 容量受限，由 `hatch_dusk_hero.jpg` 经 3:4 胶片特写裁切而成，保证 `AI 人物库` 3 项均为真实人物定妆照。
   - `hatch_ambient_hero.mp4`、`hatch_portrait_lin.mp4`、`hatch_portrait_male.mp4`、`hatch_portrait_dusk.mp4`：由 `ffmpeg`（H.264 `yuv420p`）编码的无缝循环呼吸感动态视频，用于 C0–C6 全流程实时播放与预览。
   - `atelier_pedestal.svg` 及 4 枚性格原型物体 SVG：采用高精多层金属与磨砂玻璃 SVG 棚拍渲染。
2. **四情情感定妆照兜底**：
   - 原型阶段对 `linxiaoxia.jpg` 叠加情绪对应的摄影级 CSS 色调滤镜与微幅景别裁切；真实工程阶段对接后端 `POST /api/v1/characters/{id}/expressions/generate` 异步任务生成 4 张独立图像。

---

## 八、Stage 2 Flutter 工程模块映射（待设计确认后实施）

| 原型模块 | 目标 Flutter 目录 / 组件 | 复用的现有仓库接口 |
| :--- | :--- | :--- |
| `#tab-character` 展台主页 | `app/lib/pages/character_atelier/`（`view.dart`, `pedestal_stage.dart`, `bento_grid.dart`, `mood_dial.dart`） | `CharacterStudioController`, `CharacterRepository` |
| `B1–B6` 详情页体系 | `app/lib/pages/character_atelier/sheets/` 或子路由（`soul_page.dart`, `expression_page.dart`, `voice_page.dart`, `wardrobe_page.dart`, `world_page.dart`, `holo_card_page.dart`） | `updateProfile`, `generateExpressions`, `previewVoice`, `uploadVoiceRef` |
| `C0–C6` 全屏孵化流程 | `app/lib/pages/hatch_flow/`（`hatch_flow_page.dart` 基于 `PageView` 替换 `CharacterHatchWizard`） | `listArchetypes`, `suggestPersona`, `createCharacter`, `listCharacterRefs` |
| 4 Tab 导航栏 | `app/lib/pages/home/page.dart` + `app/lib/widgets/common/ambient_mist_scaffold.dart` | `HomeShell` (`主页 · 角色 · 拍摄 · 日记`) |
