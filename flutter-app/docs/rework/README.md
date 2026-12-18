# MeiloX Flutter 返工验收证据（本轮）

## 本轮修复摘要

1. **在线数据（移除预设展示）**
   - 首页/发现顶部 Hero 卡改为在线数据：`/api/v3/discovery/recommend/songs` 第一首封面 + `/api/personalized/playlist` 第一张封面。
   - 首页「推荐歌单」改用 `/api/personalized/playlist` 真实推荐歌单（不再是固定榜单/本地数组）。
   - 搜索页热搜改为 `/api/search/hot?type=1111` 在线词条；歌单分类页改用 `/api/playlist/list?cat=...` 在线分类歌单。
   - 默认播放器曲目启动后自动替换为在线每日推荐第一首（不再展示本地 `Moon Halo` 预设）。
   - 修复封面 CDN 403：自定义 `ImageProvider` 用 `HttpHeaders.set` 设置 UA/Referer（`Image.network` 的 `headers.add` 会与默认 UA 合并且被 CDN 拒绝）。
   - 歌单页背景由封面平均色生成渐变（`coverAverageColor`，对缩略图逐像素平均）。

2. **官方玻璃组件与技能**
   - 已从依赖包安装官方技能：`.claude/skills/liquid-glass-widgets/SKILL.md`（与 `liquid_glass_widgets 1.29.0` 一致）。
   - 底部标签栏改用官方 `GlassTabBar.bottom`；搜索入口改为其 `extraButton: GlassTabBarExtraButton`（独立圆形玻璃搜索按钮，与 tab 胶囊分离）。
   - 横屏短窗底栏改用 `GlassTabBar.inline` + 独立 `GlassIconButton` 搜索。
   - 迷你播放器封面 30dp、内边距 10dp，解决 44dp 高度内封面顶到玻璃边的问题。
   - 宽屏（平板）恢复原版结构：顶部居中玻璃胶囊（侧边栏切换 + 标签 + 搜索）+ 默认隐藏的侧边栏抽屉（原实现常驻左侧边栏，已移除）；推送路由同样带顶部胶囊与底部宽屏迷你播放器。

3. **页面还原**
   - 歌单页（`playlist`）按原版 `PlaylistHeader.kt` 重做：竖屏封面居中（宽 80%，最大 300dp）、封面主色渐变背景、标题/作者/歌曲数与播放量、随机/播放/收藏三按钮行、纯序号曲目列表；宽屏为左封面（240dp）右信息 + 横向 54dp 按钮行 + 时长列。
   - 歌单分类页（`playlist_category`）按原版 `SourceFeedScreen(DISCOVER)` 结构：横向分类胶囊（选中红底白字，未选灰底）、2 列（平板自适应 2–5 列）歌单网格、封面右上播放量角标、标题 2 行。
   - 发现页 Hero 卡视口高度修正（`T.heroH + 16`），卡片底部文字不再被裁切。
   - 桌面端补充安全区（顶部 18 / 底部 14），避免玻璃顶栏与底栏贴住窗口边缘。

4. **截图**
   - 截图脚本改为轮询窗口出现 + 窗口调整后等待 11 秒（`MEILOX_WAIT`），等待在线接口、封面下载与玻璃渲染完成。
   - 按反馈改为抽样：浅色手机 25 页、深色手机 10 页、平板宽屏 8 页。

## 在线接口清单

| 页面/数据 | 接口 |
|---|---|
| 首页推荐歌单 / 心动模式卡 | `/api/personalized/playlist` |
| 每日推荐 / 首页精选 / 每日推荐页 / 每日推荐 Hero | `/api/v3/discovery/recommend/songs` |
| 热搜 | `/api/search/hot?type=1111` |
| 歌单分类 | `/api/playlist/list?cat=...` |
| 歌单详情（含曲目） | `/api/v3/playlist/detail` |
| 搜索 | `/api/cloudsearch/pc` |
| 专辑 / 歌手 | `/api/v1/album/{id}`、`/api/artist/{id}` |
| 歌词 / 评论等 | 既有 NeteaseClient 方法 |

## 截图抽样清单

- 浅色手机（390×844，25）：home, find_music, library, library_category, setting,
  setting/appearance, setting/content, setting/appearance/liquid-glass, setting/sources,
  playlist, playlist_category, search, search_result, album, artist, player,
  account/home, account/listening_stats, comment, song_wiki, local_music, cloud_music,
  download_manage, podcasts, everyday
- 深色手机（390×844，10）：home, find_music, library, setting, setting/appearance,
  playlist, search, search_result, player, account/home
- 平板（1280×800，8）：home, find_music, library, setting, setting/appearance,
  playlist, player, search_result

## 目录

- `matrix.md`：67 路由逐页矩阵（原版源码 → Flutter 页面 → 截图/参照）
- `acceptance.md`：逐页验收表（G1–G7，抽样截图以实际存在为准）
- `specs/`：67 张源码规格卡；`specs.md` 索引
- `ref/`：原版参照截图（17 张映射）；`compare/`：并排对比图（17 张）
- `contact/`：三组抽样联系表（light.png / dark.png / pad.png）

## 已知限制（如实记录）

- 未登录状态下账号/云盘/评论/播客/本地音乐等页面展示空状态；外部 `.meisource` 插件运行时、真实下载、本地扫描未实现。
- 沙箱无 GPU：玻璃折射/色散只能在真实设备验证；无 KVM，APK 未在真机/模拟器运行截图。
- 深浅色与平板为本轮抽样，未覆盖全部 67 页。


## 追加修复（底栏 / 播放条 / 设置生效）

- **底栏 Dock**：`GlassTabBar.bottom` 去掉全部自定义颜色/指示器覆盖，改用官方默认光学与选中玻璃指示；搜索仍为官方 `GlassTabBarExtraButton` 独立圆形玻璃按钮（开启「合并导航栏搜索」时并入胶囊）。
- **迷你播放器**：高度 44→52dp，封面 36dp（四周 8dp 留白）、水平内边距 12dp、按钮 40dp；底部浮层与导航栏共享 16dp 安全边距。
- **安全区**：桌面端顶部 18 / 底部 14 安全内边距；左右安全区开关可关闭。
- **设置实际生效**（`lib/state/settings_store.dart` 持久化，重启恢复导航配置与全部设置）：
  - 主题（跟随系统/浅色/深色）→ 全局亮度
  - 主题色（默认/跟随封面/自定义）→ `T.accentOf` 全局强调色
  - 多彩页面背景 → 歌单页封面主色渐变
  - 合并导航栏搜索 → 搜索并入 `GlassTabBar` / 取消独立圆钮
  - 固定底部标签栏 → 禁用上拉折叠 compact 底栏
  - 底部悬浮内容额外抬高 → 迷你播放器与底栏间距
  - 界面字间距 → `T` 文字样式 letterSpacing
  - 左右安全区 → 水平 padding 归零
  - 媒体库样式（Apple Music）→ 隐藏快捷操作区
  - 媒体库默认页 → 启动时定位到 歌曲/歌单/专辑/艺人 分类
  - 显示歌单表头 → 宽屏歌单页显示「歌曲 / 时长」表头
  - 进度条样式 → 播放器波浪/直线两种绘制
  - 液态玻璃总开关 / 降低透明度 → 切换 `GlassThemeData.minimal()`（无折射降级）
  - 内容设置：模块/导航显示开关 + 拖拽排序 → `navigationConfig` 实时更新并持久化
  - 验证：`test/settings_test.dart` 对主要设置项逐一切换并在 7 条路由上断言无异常且值已持久化。
- **已知仅持久化项**（需要音频引擎/系统能力，当前均安全写入并可回读，不影响页面）：
  播放音质/EQ/歌词样式/下载/本地 MCP/音源选择、播放页常亮、加载原图封面、预见式返回、歌单封面样式（第一首/组合）、源插件开关。
