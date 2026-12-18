# MeiloX 跨平台移植 · Flutter 客户端

按 **MeiloX**（Android 原版，GPL-3.0）一比一复刻的 Flutter 客户端。

| 项 | 来源 |
|---|---|
| 界面 | `liquid_glass_widgets` 1.28.0（MIT，Flutter ≥ 3.41） |
| 路由 | 原版 `ui/screen/Screen.kt` **一一对应**，共 66 个页面 |
| 文案 | 原版 `values-zh/strings.xml`（1328 条） |
| 尺寸 | 原版 `constants/Dimensions.kt` |
| 配色 | Glasmio `GlassTokens.kt` 的 `defaultGlassColors`（亮/暗两套） |
| 动效 | 原版 `meiloxLargeTitleMotion` + Glasmio `GlasmioHeaderCollapseDefaults` |
| 导航 | 原版 `NavigationLayout`（标签可显示/隐藏/排序）+ Glasmio `adaptiveNavigationLayout` |
| 接口 | MeloX `NeteaseDirectClient` 的 eapi 加密，已用独立实现交叉验证 |

---

## 一、构建产物

```bash
export PATH=/opt/flutter-3.50.3/bin:$PATH

flutter pub get
flutter build web --release        # → build/web  (46 MB)
flutter build linux --release      # → build/linux/x64/release/bundle/meilox (30 MB)
```

Linux 构建需要 `libgtk-3-dev`、`g++`；本机 clang 缺 C++ 标准库时用：

```bash
CXX=g++ CC=gcc CPLUS_INCLUDE_PATH=/usr/include/c++/12:/usr/include/x86_64-linux-gnu/c++/12 \
flutter build linux --release
```

**Web 端必须配代理**（网易云不返回 CORS 头）——见 [`docs/生产部署指南.md`](docs/生产部署指南.md)。

---

## 二、目录结构

```
lib/
  design_system/            ← 唯一允许 import 玻璃库的地方
    design_system.dart        统一出口（页面层只能 import 这个）
    tokens/tokens.dart        颜色 / 字体 / 尺寸（逐条标注原版出处）
    tokens/device_info.dart   宽屏判定（DeviceInfo.kt 的移植）
    tokens/page_specs.dart    每个页面的组件规格（读源码得出）
    surfaces/                 artwork · mini_player · account_pill · root_tab_bar
                              compact_bottom_bar
    containers/               media_cards · list_tile · section_title
    controls/                 filter_chips
    input/                    search_field
    navigation/               glass_route · navigation_presentation
                              navigation_config · bottom_bar_collapse
                              bottom_chrome_reservation · wide_top_navigation
    motion/                   collapsing
  domain/
    models.dart                Palette / Track / Playlist / HeroCard
    mock_data.dart             本地示例数据
  pages/                     每个页面的业务装配
  api/
    netease_crypto.dart        eapi 加密（对照 MeloX 的 NeteaseDirectClient）
    netease_client.dart        端点（GET + eapi 双通道）
    music_repository.dart       四态数据源（加载 / 数据 / 空 / 错误）
    session_store.dart          会话持久化
  routes.dart                66 个路由 + 真实文案
  router.dart                 路由表 → 页面
tools/proxy.py                Web 端的同源透传代理
```

**分类依据**与玻璃库一致：`surfaces`（导航与浮层）/ `containers`（内容容器）/ `controls`（交互控件）/ `input`（输入）/ `navigation`（路由与布局）/ `motion`（动效）/ `tokens`（设计变量）。

---

## 三、组件纪律

```bash
sh scripts/check_design_system.sh
```

页面层直接 import 玻璃库会被这条脚本拦下。原因：

1. 玻璃库是个人维护，可被替换 —— 换库时只改 `design_system/`。
2. 三档画质（premium / standard / minimal）的降级策略必须集中在一处。
3. 玻璃是「托盘」不是「包装纸」——只有导航与浮层该用玻璃，密集列表、卡片必须 `GlassSurfaceStyle.solid`。

**每个页面的组件构成**由 `tokens/page_specs.dart` 记录，来源是逐个阅读原版屏幕文件后统计的 Glasmio 组件用量（`GlasmioGroupedList`、`GlasmioSlider`、`GlasmioSegmentedControl` …）。该表驱动 `pages/spec_body.dart` 的渲染，因此「该有玻璃的地方有玻璃」是数据驱动的，不是逐页手写的。

---

## 四、脚本

### 截图（真实 Linux 桌面版）

**必须用编译出的桌面版截图**，它直连网易云端点，截出来的图带真实专辑封面与真实歌名。Web 版受 CORS 限制要走代理，且渲染路径不同。

```bash
# 构建
CXX=g++ CC=gcc flutter build linux --release

# 虚拟显示
Xvfb :98 -screen 0 1280x900x24 -nolisten tcp &

# 截单页
MEILOX_DISPLAY=:98 DISPLAY=:98 bash tools/shoot_linux.sh home 390 844

# 截全部 66 页
MEILOX_DISPLAY=:98 DISPLAY=:98 bash tools/shoot_linux.sh --all

# 深色
MEILOX_DISPLAY=:98 DISPLAY=:98 bash tools/shoot_linux.sh home 390 844 dark

# 联系表（一次看全）
python3 tools/contact_sheet.py shots/linux /tmp/sheet.png 9 110 238
```

启动选项通过**环境变量**传递（`MEILOX_ROUTE` / `MEILOX_TAB` / `MEILOX_PAGE` / `MEILOX_DARK`），因为 Flutter 的 Linux runner 不把 `argv` 传给 Dart 侧。

### 与原版对比

```bash
node scripts/compare.mjs <refsDir> shots/linux docs/comparison
```

### Web 版（开发用）

```bash
node scripts/shoot_all.mjs "http://127.0.0.1:8080" shots/pages
node scripts/shot.mjs "http://127.0.0.1:8080/?route=artist" shots/artist.png wait:900
```

页面直达参数：`?route=<路由>`、`?tab=0..3`、`?page=player`、`?dark=1`、`?proxy=<代理前缀>`。

---

## 五、测试

```bash
flutter test                  # 19 个用例
flutter test --tags network   # 8 个用例，真实访问网易云
```

| 用例 | 覆盖 |
|---|---|
| 首页渲染 | 大标题、折叠标题、推荐卡 |
| 导航配置 | 标签栏按 `navigationConfig` 渲染 |
| 切到媒体库 | 快捷入口卡片、chips |
| 搜索路由 | 搜索标签打开的是路由而非栈内页面 |
| 宽屏分支 | 1280×800 时无底栏、改为顶部胶囊 |
| 全部 66 个路由可构建 | 逐个 push，断言不抛异常 |
| 页面索引可用 | 全量页面可列举 |
| **eapi 密文交叉验证** | 与 `scripts/verify_eapi.py`（md5sum + openssl 独立复算）逐字节比对 |
| **网络契约** | 搜索 / 详情 / 歌词 / 榜单 / 歌单 / 取链鉴权 / 空响应 |

> 交叉验证确实抓到了 bug：签名串的拼接顺序错成了 `nobody{uri}{json}usemd5forencrypt`，正确应为 `nobody{uri}use{json}md5forencrypt`。没有独立实现比对，这个错误会一直藏着。

---

## 六、与原版对比

见 `docs/comparison/UI对比报告.md`（含并排对比图）。

对比用的是**编译出的 Linux 桌面版真实截图**（`shots/linux/`，66 页，
带真实专辑封面与真实歌名）。

基准映射经过核对：原版仓库没有「媒体库」页的截图，此前把 `11-55-37-127`
当成媒体库，实际它的标题是**首页**。现在全部基准用「标题区域拼图」
逐张确认，映射写在 `scripts/compare.mjs` 的注释里。

| 原版页面 | SSIM | 说明 |
|---|---|---|
| 账号主页 | 0.799 | 结构一致 |
| 播放器 | 0.784 | 结构一致 |
| 歌手 | 0.685 | 缺艺人信息卡 |
| 设置 | 0.679 | **底部形态不同**（见差异清单） |
| 首页 | 0.669 / 0.660 | 两张原版首页基准 |
| 搜索 | 0.667 | 缺搜索历史 |
| 本地音乐 | 0.616 | 缺文件夹列表 |
| 专辑 | 0.605 | 缺专辑头 |
| **歌单详情** | **0.460** | **缺封面头** |

SSIM 天然偏低的原因：原版每页都有真实专辑插画与真实数据，移植版虽已联网，
但部分页面仍是通用渲染器。三处确凿的结构差距（歌单封面头、设置页折叠底栏、
设置页分段控件）记在 `docs/UI复刻差异清单.md`。

其余页面没有原版截图可比，对照基准是源码（`Screen.kt` / `strings.xml` /
`Dimensions.kt` / `GlassTokens.kt`）。

---

## 七、三种导航形态

按窗口形状切换，与 Glasmio 的 `adaptiveNavigationLayout` 和原版 `topBarMode` 一致：

| 窗口 | 形态 |
|---|---|
| 竖屏手机 | 底部标签栏 + 浮动迷你播放器 |
| 横屏且高度 < 600dp | 横向底栏（图标与文字并排） |
| 横屏且高度 ≥ 600dp / 平板 | 顶部居中胶囊 + 底部浮动横条播放器 |

标签栏的内容可配置：`Home` 固定首位、`Search` 固定末位、中间页面可显示/隐藏/排序（对应原版 `NavigationLayout` 与设置页的「标签页显示开关与拖拽排序」）。

---

## 八、当前限制

| 项 | 说明 |
|---|---|
| 玻璃画质 | Web / 无 GPU 走 `standard` 单 Pass shader；premium 折射色散需移动端真机 |
| 封面素材 | 联网后为真实专辑插画；离线示例为程序生成 |
| 字体 | SF Pro 不可再分发，改用 Noto Sans SC（WOFF2 子集），字宽差 2–4% |
| 平台 | 已构建 web + linux；Android / iOS / macOS / Windows 未在本机构建（本机无 Android SDK 与 Xcode） |
| 播放 | 需登录态才能取到播放地址（未登录返回 `code: -110`） |
| 本地文件 | 解码器尚未接入，目前只覆盖网络流 |
