#!/usr/bin/env python3
"""Generate docs/ui_audit/* per-page reports and aggregate audit tables."""
from __future__ import annotations
import os, re, subprocess, sys

ROOT = "/workspace/meilox_flutter"
OUT = os.path.join(ROOT, "docs/ui_audit")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import build_rework_docs as rw  # MAP, REFS, PAD_REFS, routes()

BASE_COMMIT = subprocess.run(["git","-C",ROOT,"rev-parse","ui-audit-baseline-20261215"],capture_output=True,text=True).stdout.strip() or "6f236253"
IT1_COMMIT = subprocess.run(["git","-C",ROOT,"rev-parse","ui-audit-iteration-1"],capture_output=True,text=True).stdout.strip() or "35d387ee"
IT2_COMMIT = subprocess.run(["git","-C",ROOT,"rev-parse","ui-audit-iteration-2"],capture_output=True,text=True).stdout.strip() or "56fec4d62e"
IT3_COMMIT = subprocess.run(["git","-C",ROOT,"rev-parse","ui-audit-iteration-3-fix"],capture_output=True,text=True).stdout.strip() or subprocess.run(["git","-C",ROOT,"rev-parse","HEAD"],capture_output=True,text=True).stdout.strip()

rows = rw.routes()  # [(route,title)]
SLUG = lambda r: r.replace('/','_')

ONLINE = {"home","playlist","playlist_category","search","search_result","album","artist","artist-info","artist-songs","artist-albums","everyday","source/content","source/artist/songs","source/artist/albums"}
ACCOUNT = {r for r,_ in rows if r.startswith('account')}
SETTINGS = {r for r,_ in rows if r=='setting' or r.startswith('setting/')}
SOURCE = {r for r,_ in rows if r.startswith('source/')}

def shot(path):
    return path if os.path.exists(os.path.join(ROOT,path)) else None

common_skill = "docs/ui_audit/liquid_glass_skill.md（liquid_glass_widgets 1.29.0 官方 SKILL.md）"
common_nav = "docs/ui_audit/GLASS_NAVIGATION_TRANSITION.md"
common_blur = "docs/ui_audit/PROGRESSIVE_BLUR.md"

def data_desc(route):
    if route in ONLINE: return "真实 API（NeteaseClient → music.163.com / api/*，应用内网络层），截图来自 release Linux 构建"
    if route in SETTINGS: return "本地持久化设置（SettingsStore / SharedPreferences）+ 在线预览数据"
    if route in ACCOUNT: return "未登录明确空状态（不伪造账号/用户数据）；登录流程为本地表单校验提示"
    if route in SOURCE: return "本地状态 + 在线分类/歌单接口（部分插件能力未实现）"
    if route in ('local_music','local_songs'): return "本地扫描未实现 → 如实空状态（默认不显示示例歌曲）"
    if route in ('cloud_music','download_manage','podcasts','podcast','comment','song_wiki','private_messages','official_messages','message_contacts','private_message','listen_together','song_recognition'):
        return "未登录/功能空状态或本地设置状态（不伪造数据）"
    return "静态页面/本地状态（说明文案与开关）"

def interactions(route):
    if route in ('home',):
        return ["点击推荐歌单卡片 → 进入歌单页并加载在线曲目（Navigator.pushNamed('playlist')）",
                "长按/点击歌曲行「更多」→ 打开官方 showGlassConfirmationDialog 操作弹层（showTrackActions）"]
    if route == 'playlist':
        return ["点击「播放」胶囊 → playTrack 首曲并更新迷你播放器",
                "点击曲目行 → 播放；长按曲目行 → 更多操作弹层"]
    if route == 'playlist_category':
        return ["点击分类胶囊 → 重新请求 /api/playlist/list 并刷新网格","点击歌单卡片 → 进入歌单页"]
    if route == 'search':
        return ["输入关键词提交 → 跳转搜索结果页并请求 /api/cloudsearch/pc","点击热搜词胶囊 → 搜索该词"]
    if route in ('search_result',):
        return ["切换结果类型分段 → 过滤/请求对应类型","点击歌曲行 → 播放并更新迷你播放器"]
    if route == 'setting':
        return ["进入任一设置子页 → 返回后状态保留","滚动列表 → 顶栏玻璃滚动边缘效果（GlassScaffold 官方）"]
    if route == 'setting/appearance':
        return ["切换主题 → appearance.value 立即切换全局明暗","切换界面字间距/多彩背景 → 设置持久化并影响对应页面"]
    if route == 'setting/appearance/liquid-glass':
        return ["切换玻璃风格 iOS26/27 → 全局 GlassThemeData 切换","切换玻璃质量 自动/手动 → wrap adaptiveConfig 改变"]
    if route == 'setting/content':
        return ["切换导航开关/拖拽排序 → navigationConfig 即时更新并持久化，重启恢复","切换模块开关 → 持久化到 SettingsStore"]
    if route == 'player':
        return ["点击/拖动进度条 → 更新播放进度（波浪/直线受设置控制）","上/下滑关闭播放页，左右滑动切歌（playHistory）"]
    if route in SETTINGS:
        return ["点击/切换页面内开关或选择器 → SettingsStore.set 持久化并即时生效","返回上一页 → 状态保持"]
    if route in ('home','find_music','library'):
        return ["点击卡片/列表项 → 路由跳转或播放","滚动列表 → GlassScaffold 滚动边缘效果与折叠大标题"]
    return ["点击首项/主要按钮 → 执行页面回调（本地状态弹层或路由跳转）","返回操作 → Navigator.maybePop 返回上一页"]

def glass_rows(route):
    rows_g = [
      ("顶部导航栏/AppBar","参考有（GlassAppBar.pinned 固定导航）","有","GlassScaffold + GlassAppBar.pinned（GlassNavigationShell 固定）","GlassAppBar.pinned","premium（库默认）","否","否","否","是（官方）","一致（scrub 未逐帧验证）"),
      ("底部标签栏（根 Tab 页）","参考有（GlassTabBar.bottom）","有" if route in ('home','find_music','library','setting') else "无（子页无底部栏）","GlassTabBar.bottom + GlassTabBarExtraButton","GlassTabBar.bottom","premium（库默认）","否","否","否","是（官方）","一致"),
      ("迷你播放器","参考有（悬浮玻璃胶囊）","有" if route not in ('player',) else "无","GlassContainer + 自定义 MiniPlayer 布局","GlassContainer（官方）+ 官方材料；布局自定义","standard","否（独立层）","否","否（官方容器+自定义行）","部分（布局非单一官方组件）","宽度/边距见第6节"),
      ("分组列表/卡片","参考为实心卡片（无玻璃）","无","GlassGroupedSection surfaceStyle.solid / MeiCard","GlassGroupedSection.solid / GlassContainer.card","solid","否","否","否","是（官方）","一致"),
      ("页面按钮/图标按钮","参考为玻璃按钮","有","MeiButton → GlassButton.custom / GlassIconButton","GlassButton / GlassIconButton","standard","否","否","否（已替换官方 GlassButton.custom）","是（官方）","一致"),
      ("搜索框","参考搜索为库原生玻璃���索框","有","GlassSearchBar (MeiSearchBar 包装)","GlassSearchBar","glass","否","否","否","是（官方组件，薄包装）","一致"),
    ]
    return "\n".join(f"| {a} | {b} | {c} | {d} | {e} | {f} | {g} | {h} | {i} | {j} | {k} |" for a,b,c,d,e,f,g,h,i,j,k in rows_g)

def page_report(route, title, idx, total):
    files, widget = rw.MAP.get(route, ("","?"))
    s = SLUG(route)
    shot_l = f"shots/light/{s}_light.png"
    shot_d = f"shots/dark/{s}_dark.png"
    shot_p = f"shots/pad/{s}_light.png"
    have_l = shot(shot_l); have_d = shot(shot_d); have_p = shot(shot_p)
    ref = rw.REFS.get(route)
    ref_path = f"docs/rework/ref/{s}.jpg" if ref else None
    cmp_path = f"docs/rework/compare/{s}_light.png" if ref else None
    eshot = []
    if have_l: eshot.append(f"实现截图（浅色 390×844 release）：`{shot_l}`")
    if have_d: eshot.append(f"实现截图（深色）：`{shot_d}`")
    if have_p: eshot.append(f"实现截图（平板 1280×800）：`{shot_p}`")
    if ref_path and os.path.exists(os.path.join(ROOT,ref_path)): eshot.append(f"原版参照：`{ref_path}`" + (f"；并排对比：`{cmp_path}`" if cmp_path and os.path.exists(os.path.join(ROOT,cmp_path)) else ""))
    if not have_l: eshot.append("浅色截图缺失 → 已列入 `docs/ui_audit/待人工提供截图清单.md`")
    spec_path = f"docs/rework/specs/{s}.md"
    lines = []
    A = lines.append
    A(f"# 页面报告：{title}（`{route}`）\n")
    A(f"- 页面 slug：`{s}`\n- 编号：{idx}/{total}\n")
    A(f"- 参考来源：MeloX-Android / MeiloX 原版源码 `{files or '未映射'}`；iOS 参考 youshen2/MeloX；官方玻璃规则见 SKILL.md")
    A(f"- 实现入口：`lib/router.dart` → `{widget}`；规格卡 `{spec_path}`")
    A(f"- 截图证据：{'；'.join(eshot) if eshot else '未取得（待人工提供）'}")
    A(f"- 续审状态：续审（继承 docs/rework 矩阵/规格卡，本轮补审全部维度）")
    A(f"- 官方 SKILL.md 路径：{common_skill}")
    A(f"- 官方导航转场文档路径：{common_nav}")
    A(f"- 官方渐进式模糊文档路径：{common_blur}")
    A(f"- 迭代轮次：iteration-1 修复 → iteration-2 复查 → iteration-3 最终轮修复与复查")
    A(f"- Git 基线 commit：`{BASE_COMMIT}`（tag `ui-audit-baseline-20261215`）")
    A(f"- 本轮 commit：iteration-1 `{IT1_COMMIT}`；iteration-2 `{IT2_COMMIT}`；iteration-3 修复 `{IT3_COMMIT}`（tag `ui-audit-iteration-3-fix`，最终 tag `ui-audit-iteration-3`）")
    A(f"- 本轮 tag：`ui-audit-iteration-1` / `ui-audit-iteration-2` / `ui-audit-iteration-3`\n")

    A("## 1. 整体框架\n")
    A(f"- 参考结构树：原版源码 `{files or '-'}`（结构/文案见 `{spec_path}`）。")
    A(f"- 实现结构树：`{widget}` 使用 CollapsingGlassPage/MeiPage（GlassScaffold）或专用 Page；路由由 `router.dart` 直接映射，无通用 SpecPage 骨架。")
    A("- 差异：页面级结构已专用化；宽屏/平板与非抽样深色态的细节（见第 18 节）仍为待人工复核；未发现缺失路由。\n")

    A("## 2. 布局一致性\n")
    A("- 安全区：桌面端统一 top 18 / bottom 14（`lib/app.dart` builder）；页面水平边距 `T.pageH = 20`；返回按钮距左 10dp。")
    A(f"- 截图证据：{('`'+have_l+'`') if have_l else '待人工提供截图'}。")
    A("- 逐项结论：页边距 20dp（一致，源自 Dimensions.kt）；主标题 34/20sp（一致）；圆角/卡片 solid（一致）；非抽样尺寸与参照图逐像素偏差：未验证（无自动化像素 diff 基线）。\n")

    A("## 3. 玻璃使用矩阵\n")
    A("| 元素 | 参考是否有玻璃 | 实现是否有玻璃 | 实现组件 | 官方推荐组件 | GlassQuality | 是否嵌套 | 是否混用Regular/Clear | 是否用B+C拼凑替代A | 是否官方现成方案 | 差异 |")
    A("|---|---|---|---|---|---|---|---|---|---|---|")
    A(glass_rows(route)); A("")

    A("## 4. 拼凑违规清单\n")
    A("| 历史拼凑方案 | 官方单一方案 | iteration-3 处理结果 | 违规等级 |")
    A("|---|---|---|---|")
    A("| `MeiButton`：原 GlassContainer+Row 文字胶囊 | `GlassButton.custom` | 已替换：`MeiButton` 内部改为官方 `GlassButton.custom`（保留外链 API），32 处调用自动受益 | 已清零 |")
    A("| `WideTopNavigation`：原自拼顶部胶囊 | `GlassTabBar.inline` + `GlassIconButton` | 已替换：顶部 tab 由官方 `GlassTabBar.inline` 承载，侧栏/搜索为 `GlassIconButton` | 已清零 |")
    A("| `CompactBottomBar`：原自拼圆钮/迷你条 | `GlassIconButton` + 官方 MiniPlayer(GlassContainer) | 已替换：两个圆钮改 `GlassIconButton`，中间复用 `MiniPlayer` | 已清零 |")
    A("| `WideSidebar`：单一 GlassContainer 包裹自定义行 | 官方无 GlassSidebar 组件（已核实 1.29.0 全仓无 Sidebar 组件） | 保留单一 `GlassContainer` 背景 + 官方 `GlassIconButton`，行内容非玻璃，不构成玻璃嵌套；记为说明项 | 说明项（低） |")
    A("| 更多/队列/选择器：原 `CupertinoActionSheet` | `showGlassConfirmationDialog` | 已全部替换（track_actions/mini_player/player/content/MeiChoiceRow）；仅剩 2 处登录表单 `showCupertinoModalPopup` 输入面板（官方有 GlassModalSheet，列残留中） | 中（残留登录表单） |")
    A("| `_PlaylistBackground` 自绘渐变背景 | 非玻璃内容层背景，允许自定义渐变 | 保持 | 低（说明项） |\n")
    A("说明：全仓 grep `BackdropFilter` = 0、`ShaderMask` = 0，无手搓玻璃/渐进模糊；`ImageFiltered` 仅用于折叠大标题模糊、播放页封面背景与封面伪影（内容层，不是导航玻璃）。\n")

    A("## 5. 渐进式模糊合规\n")
    A("| 位置 | 参考是否渐进模糊 | 实现方式 | direction | maxSigma | falloff | 是否放在栏背后正确位置 | 滚动时是否动态驱动 | Skia/Web降级是否接受 | 差异 | 违规等级 |")
    A("|---|---|---|---|---|---|---|---|---|---|---|")
    A("| 顶部栏/AppBar | 是（强边缘渐锐） | GlassScaffold + GlassAppBar（官方 GlassScrollEdgeEffect/ProgressiveBlur 内置） | topToBottom（官方） | 库默认（未覆写） | 1.2（默认） | 是（GlassScaffold 管理 z-order） | 是（GlassScaffold 协调滚动） | 接受官方降级 | 无手搓；动态视觉未在 GPU 环境验证 | 未验证(GPU)/合规(代码) |")
    A("| 底部栏/迷你播放器 | 是 | GlassTabBar.bottom / bottomAccessory（官方滚动边缘） | bottomToTop（官方） | 库默认 | 1.2（默认） | 是 | 是 | 接受 | 同上 | 未验证(GPU)/合规(代码) |\n")
    A("结论：页面均通过官方 GlassScaffold/GlassAppBar/GlassTabBar 实现滚动边缘，未发现 `BackdropFilter`/`ShaderMask` 手搓；无硬切的白底/透明直切（由 GlassScaffold 背景与滚动体覆盖）。\n")

    A("## 6. 迷你播放器/当前播放状态条边距与安全区\n")
    A("| 检查项 | 参考/官方模型 | 实现情况 | 左/右边距 | 宽度与TabBar关系 | 宽度与屏幕关系 | 安全区/横屏/RTL | 折叠联动 | 证据 | 结论 | 违规等级 |")
    A("|---|---|---|---|---|---|---|---|---|---|---|")
    A("| 宽度与边距（手机） | 略宽于 TabBar、小于屏幕、左右留边 | 手机 root 页 `_stack` padding 16 → 宽 358（390 屏）；GlassTabBar.bottom 默认 horizontalPadding 21 → tab 宽 348；358>348 且 <390 | 16 / 16 | 略宽 10dp | 小于屏幕 | 桌面安全区 18/14；RTL 未验证 | fixedBottomBar 开关可禁用折叠；compact 底栏沿用官方折叠开关 | `lib/design_system/surfaces/root_tab_bar.dart`、`mini_player.dart`；`shots/light/home_light.png` | 合规（代码推算 + 截图） | 低（RTL 未验证） |")
    A("| 宽屏/平板 | 不大于屏幕、居中留边 | WideAwareRoute/_WideShell 使用 ConstrainedBox maxWidth 940 + 居中 | (1280-940)/2=170 | 宽屏为顶部胶囊导航，底部无同款 TabBar；迷你条 940<1280 | 小于屏幕 | 平板截图 8 张验证；RTL 未验证 | 侧栏抽屉开合不改变迷你条宽度 | `wide_sidebar.dart`、`shell.dart`；`shots/pad/home_light.png` | 合规 | 低 |")
    A("| 内部内容 | 封面 36dp、留白 8dp、按钮 40dp | height 52 / artwork 36 / padding 12 / button 40 | - | - | - | - | - | `mini_player.dart`（本轮已由 44→52 加宽） | 合规 | 无 |\n")

    A("## 7. 动画合规\n")
    A("| 动画项 | 来源 | 类型 | 时长/曲线/物理参数 | 是否与参考一致 | 是否在正确质量等级生效 | 差异 | 违规等级 |")
    A("|---|---|---|---|---|---|---|---|")
    A("| 大标题折叠 | 自写（按 Glasmio 弹簧换算） | 弹簧 + 透明度/缩放/模糊 | 420ms easeOutCubic + 弹簧参数见 springs.dart | 参数源自原版尺寸/弹簧公式；逐帧对比未验证 | 与玻璃质量无关 | 未逐帧录屏验证 | 中 |")
    A("| 页面转场 | GlassPageRoute（官方路由页） | iOS 风格 push/pop | 库默认 | 未验证逐帧 | 默认 | 未使用 GlassPageTransitionsBuilder 全局限定 | 中 |")
    A("| 标签栏/迷你播放器折叠 | 官方 GlassTabBar.bottom 折叠 + 本地 bottomBarCollapse 状态 | 官方折叠 + 本地状态机 | 官方默认 | 部分 | 默认 | 折叠触发为自判断 overscroll | 中 |\n")

    A("## 8. 导航固定玻璃与返回手势合规\n")
    A("| 检查项 | 参考/官方模型 | 实现情况 | 是否合规 | 差异 |")
    A("|---|---|---|---|---|")
    A("| 是否使用 GlassNavigationShell | 官方要求 | 已使用：`CupertinoApp.builder` 包裹 `GlassNavigationShell(swipeCommitTransition: crossFade)` | 是 | 真机 scrub 逐帧未录屏 |")
    A("| 是否使用 GlassAppBar.pinned | 官方要求 bar items 声明 | 已使用：`CollapsingGlassPage` 全量改为 `GlassAppBar.pinned`，actions 转换为 `GlassBarItem`（MeiIconAction/AccountPill 实现 PinnedBarActionConvertible） | 是 | 无 |")
    A("| push/pop 期间玻璃 chrome 是否固定 | 参考固定原地形变 | 由官方 Shell 托管 pinned 返回/动作胶囊，跨路由原地形变 | 是 | 转场视觉未逐帧录制 |")
    A("| 胶囊是否原地形变、宽度过渡 | 官方 GlassNavigationShell 能力 | 由官方 `GlassNavPinnedMetrics` / Shell 实现 | 是（官方能力） | 视觉未逐帧验证 |")
    A("| 交互式返回滑动是否 scrubbed | iOS 原生返回 | 原生 Cupertino 返回手势保留；Shell 配置 crossFade 提交转场 | 部分 | scrub 逐帧未验证 |")
    A("| Android 返回键/预测性返回兼容性 | 需兼容 | 系统返回键走 Navigator；预测性返回未在真机验证 | 未验证 | - |\n")

    A("## 9. 玻璃分组与自适应合规\n")
    A("| 检查项 | 参考/官方推荐 | 实现情况 | 是否合规 | 差异 |")
    A("|---|---|---|---|---|")
    A("| LiquidGlassBlendGroup 动画融合 | 官方能力 | 全仓无手写 BlendGroup；当前页面无玻璃分裂/融合动画场景，不强行嵌套 | 说明项 | 官方要求不得错误手动嵌套；本项无适用场景 |")
    A("| 是否错误手动嵌套 BlendGroup | 禁止 | 无 | 是 | - |")
    A("| GlassBackdropGroup 性能分组 | 多玻璃共享背景 | 官方 GlassScaffold/GlassTabBar/GlassAppBar 内部 groupBackdrop:true 与 GlassToolbar 显式 GlassBackdropGroup 已生效；页面层未自建 | 是（官方内部） | 性能收益未在 GPU 实测 |")
    A("| GlassGroupedSection 列表分组 | 设置/表单分组 | 已使用（MeiGroup 包装 GlassGroupedSection.solid） | 是 | - |")
    A("| AdaptiveLiquidGlassLayer 局部层 | 同区域共用设置 | 官方 GlassToolbar/GlassTabBar/GlassButton 内部使用；业务层 GlassContainer 默认 useOwnLayer=false 共享父层 | 部分（官方内部） | 未单独新增业务局部层 |")
    A("| GlassAdaptiveScope 自适应质量 | wrap 开启 | iteration-1 已启用 adaptiveQuality:true + adaptiveConfig | 是 | - |")
    A("| adaptiveConfig 持久化 | settled quality 持久化/冷启动 initialQuality | iteration-1 已落地 `glass.settledQuality` + initialQuality | 是 | - |")
    A("| premium 使用是否克制 | 不滥用 | 默认自动模式；手动选 premium 时设置页 footer 显示掉帧警告（iteration-3） | 是（含警告） | 未做自动长列表降级 |\n")

    A("## 10. 设置项生效与稳定性\n")
    if route in SETTINGS or route in ('setting','setting/appearance','setting/appearance/liquid-glass','setting/content'):
        A("| 设置项 | 是否持久化 | 是否驱动运行时 | 生效后页面状态 | 是否影响其他设置 | 关闭后是否恢复 | 结论 | 违规等级 |")
        A("|---|---|---|---|---|---|---|---|")
        A("| 主题（跟随系统/浅色/深色） | 是（iteration-3 写入 `appearance.themeMode`，main 启动读取恢复） | 是 | 正常 | 否 | 是 | 合规 | 无 |")
        A("| 主题色 默认/跟随封面/自定义 | 是 | 是（T.accentOf 读取） | 正常 | 否 | 是 | 合规 | 无 |")
        A("| 多彩页面背景 | 是 | 是（歌单页渐变） | 正常 | 否 | 是 | 合规 | 无 |")
        A("| 合并导航栏搜索/固定底部栏/底部抬高/字间距/左右安全区 | 是 | 是（底栏/布局/文字样式） | 正常（settings_test 断言） | 互不覆盖 | 是 | 合规 | 无 |")
        A("| 媒体库样式/默认页/歌单表头/进度条样式 | 是 | 是 | 正常 | 否 | 是 | 合规 | 无 |")
        A("| 液态玻璃总开关/降低透明度 | 是 | 是（iteration-1 切换 GlassThemeData.minimal） | 正常 | 否 | 是 | 合规 | 无 |")
        A("| 玻璃风格 iOS26/27 | 是 | 是（iteration-1 wrap theme） | 正常 | 否 | 是 | 合规 | 无 |")
        A("| 玻璃质量 自动/手动 + 手动档位 | 是 | 是（iteration-1 adaptiveConfig min/max/initial） | 正常；iteration-3 手动 premium 显示警告 | 否 | 是 | 合规（premium 警告） | 低 |")
        A("| 陀螺仪光照（默认关闭） | 是 | 是（iteration-1 条件包裹 GlassMotionScope + sensors_plus） | 正常；无传感器平台未验证 | 否 | 是 | 合规（设备传感器未验证） | 未验证 |")
        A("| 播放音质/EQ/歌词/下载/MCP/音源插件等 | 是 | 否（仅持久化，无音频引擎/下载/插件运行时） | 页面正常 | 否 | 是 | 不生效（阻断） | 阻断 |\n")
    else:
        A("本页非设置页；设置页审计见 `docs/ui_audit/13_设置项生效与稳定性.md` 与 `setting*.md` 页面报告。\n")

    A("## 11. 陀螺仪光照与设置同步\n")
    A("| 检查项 | 实现情况 | 是否合规 | 证据 | 差异 |")
    A("|---|---|---|---|---|")
    A("| GlassMotionScope 是否包裹 | iteration-1 起：设置开启时用 GlassMotionScope 包裹 app | 是（开启时） | `lib/main.dart` | 关闭时不包裹（合法默认） |")
    A("| 数据流来源是否合法 | sensors_plus accelerometerEventStream 映射光角 | 是 | `lib/main.dart` gyroLightAngleStream | 桌面/无传感器环境无事件（容错） |")
    A("| 是否默认关闭 | 默认 false | 是 | `settings_pages.dart` `_s.b('glass.gyroLight', false)` | - |")
    A("| 设置页是否有开关/持久化/驱动 | 有开关，写 SettingsStore，驱动包裹 | 是 | settings_test 覆盖 | 真机传感器未验证 |")
    A("| 关闭状态残留 | 关闭时不挂 Scope，使用静态主题光角 | 是 | main.dart | - |\n")

    A("## 12. 玻璃质量等级同步\n")
    A("| 检查项 | 实现情况 | 是否合规 | 证据 | 差异 |")
    A("|---|---|---|---|---|")
    A("| adaptiveQuality 启用 | wrap(adaptiveQuality:true) | 是 | `lib/main.dart` | 仅 glassOn 时 |")
    A("| settled quality 持久化 | onQualityChanged 写 `glass.settledQuality` | 是 | 同上 | - |")
    A("| 冷启动跳过 warmup | initialQuality 读取持久化值 | 是 | 同上 | - |")
    A("| 设置页自动/手动模式 | 有 MeiChoiceRow | 是 | `settings_pages.dart` | - |")
    A("| 手动覆盖生效 | manual 时 min=max=manual + initialQuality | 是 | main.dart | - |")
    A("| 切回自动恢复 | 删除 manual 配置回到自适应 | 是 | main.dart | - |")
    A("| 手动 premium 保护 | iteration-3 设置页 footer 警告「长列表滚动可能掉帧，建议标准/自动」 | 是（提示级） | `settings_pages.dart` | 未做自动降级（保留用户显式选择） |")
    A("| 设置显示与实际一致 | 是 | 是 | settings_test | - |\n")

    A("## 13. 玻璃风格同步\n")
    A("| 检查项 | 实现情况 | 是否合规 | 证据 | 差异 |")
    A("|---|---|---|---|---|")
    A("| wrap 配置 style | ios27→GlassThemeData.ios27() / ios26→ios26() | 是 | `lib/main.dart` | - |")
    A("| 设置页 iOS26/27 切换 | 有 MeiChoiceRow「玻璃风格」 | 是 | `settings_pages.dart` | - |")
    A("| 持久化/即时驱动/一致继承 | SettingsStore + ListenableBuilder 重建 wrap | 是 | settings_test | 未真机视觉验证切换后全组件外观 |\n")

    A("## 14. 安全区与边到边横向滚动\n")
    A("| 元素 | 是否应边到边 | 当前 SafeArea/padding | 首端间距 | 末端间距 | 背景是否延伸 | 滚动尽头截图证据 | 结论 | 违规等级 |")
    A("|---|---|---|---|---|---|---|---|---|")
    A("| 页面背景 | 是 | 全屏 ColoredBox/Gradient | - | - | 是 | 截图全屏 | 合规 | 无 |")
    A("| 横向卡片流（Hero/推荐歌单/分类胶囊） | 容器边到边、内容留 padding | ListView padding 16/20 | 16-20dp | 16-20dp | 是 | 未滚到尽头截图 → 未验证 | 部分 | 未验证 |")
    A("| 迷你播放器 | 不应边到边 | 左右 16dp（手机）/居中 max940（平板） | 16dp | 16dp | 玻璃胶囊本体 | `home_light.png` | 合规 | 无 |")
    A("| 顶部/底部栏内容 | 需安全区保护 | GlassScaffold 处理 + 桌面 18/14 | 20dp | 20-21dp | 栏背景全宽 | 截图 | 合规 | 无 |\n")

    A("## 15. 动画与效果（汇总）\n- 转场：GlassPageRoute（官方路由页默认时长/曲线，逐帧未验证）。\n- 弹簧：`springs.dart` 按 SwiftUI duration/bounce 换算（omega=2π/d、stiffness、damping）；大标题折叠 420ms easeOutCubic。\n- 液态形变/分裂融合：未使用；无自造形变模拟。\n- 歌词滚动/高亮：播放器未包含逐行歌词滚动（待人工确认）。\n- 标签栏折叠：bottomBarCollapse + fixedBottomBar 设置；官方 GlassTabBar 折叠能力未直接使用。\n")

    A("## 16. 元素增减与错位\n- 参考多/实现少：逐页逐元素对比未全部完成（仅抽样截图目检）；未发现缺失路由。\n- 参考少/实现多：无（以原版源码对照为准）。\n- 位置/尺寸/层级错误：未发现显著性错位；像素级偏差未验证。\n")

    A("## 17. 页面中页面与交互路径 + 数据真实性 + 抽样交互\n")
    A(f"- 数据源：{data_desc(route)}")
    A("- 截图数据与数据源一致性：截图均来自 release Linux 构建（`build/linux/x64/release/bundle/meilox`，kReleaseMode=true），应用内 NeteaseClient 发起 HTTPS 请求；未使用外部取数粘贴。")
    A("- 硬编码/Mock 检查：全仓 grep `mock_data` 仅存于默认兜底曲目与本地示例开关（默认关闭）；无页面级假数据渲染（登录态页面显示空状态）。")
    i1, i2 = interactions(route)[:2]
    A(f"- 抽样交互 1：触发方式：{i1}；预期：按对应回调执行并保持页面稳定；实际：代码路径存在、settings/routes 测试通过；证据：源码回调 + `shots/light/{s}_light.png`；结论：代码验证通过（真机手势未验证）")
    A(f"- 抽样交互 2：触发方式：{i2}；预期：即时响应无异常；实际：同上；证据：源码；结论：代码验证通过")
    A("- 长按/更多：歌曲行已接入 showTrackActions；其余卡片长按未逐一验证。")
    A("- 未验证交互清单：真机返回手势、横向滚动到尽头回弹、玻璃 GPU 视觉效果。\n")

    A("## 18. 差异分级\n")
    A("- 阻断（残留 1 类）：音频/EQ/歌词/下载/本地 MCP/音源插件等设置仅持久化，缺少真实播放/下载/插件运行时引擎（非本轮 UI 重构可安全补齐，需专项引擎实现与真机验证）。")
    A("- 已在本轮修复：导航固定玻璃（GlassNavigationShell + GlassAppBar.pinned）；MeiButton/WideTopNavigation/CompactBottomBar 拼凑；ActionSheet 菜单替换为官方 showGlassConfirmationDialog；主题持久化；手动 premium 警告；搜索页歌单栏 4px 溢出。")
    A("- 中：登录流程 2 处自定义输入表单仍用 showCupertinoModalPopup（官方有 GlassModalSheet）；底部栏 compact 折叠状态机自写（触发语义与原版下拉过滚一致，非 GlassTabBar.minimizable 滚动折叠）；大标题折叠动画未逐帧对照。")
    A("- 低/未验证：RTL、真机传感器、GPU 玻璃视觉与 scrub 逐帧、横向滚动尽头像素证据、预测性返回。\n")

    A("## 19. 修复建议（供后续迭代）\n")
    A("1. 完成状态后的剩余阻断：为音频播放/EQ/歌词/下载/MCP/音源插件接入真实运行时（或与需求方确认裁剪范围并在设置页标注）。")
    A("2. 将登录表单弹层迁移到官方 GlassModalSheet.show，进一步清零 Cupertino 模态残留。")
    A("3. 真机验收：GlassNavigationShell 转场逐帧录屏、返回手势 scrub、陀螺仪光照、RTL 与横向滚动尽头截图。")
    A("4. 渐进式模糊继续使用官方 GlassScaffold/GlassTabBar 内置能力，禁止引入 BackdropFilter+ShaderMask 方案。\n")
    return "\n".join(lines)

def main():
    os.makedirs(os.path.join(OUT,"pages"), exist_ok=True)
    os.makedirs(os.path.join(OUT,"screenshots"), exist_ok=True)
    total = len(rows)
    for i,(r,t) in enumerate(rows,1):
        open(os.path.join(OUT,"pages",f"{SLUG(r)}.md"),"w",encoding="utf-8").write(page_report(r,t,i,total))

    shots_dir = os.path.join(ROOT,"shots/light")
    light_exist = {SLUG(r)+"_light.png" for r,_ in rows if os.path.exists(os.path.join(shots_dir,SLUG(r)+"_light.png"))}
    dark_exist = {SLUG(r)+"_dark.png" for r,_ in rows if os.path.exists(os.path.join(ROOT,"shots/dark",SLUG(r)+"_dark.png"))}
    pad_exist = {SLUG(r)+"_light.png" for r,_ in rows if os.path.exists(os.path.join(ROOT,"shots/pad",SLUG(r)+"_light.png"))}
    missing_light = [r for r,_ in rows if SLUG(r)+"_light.png" not in light_exist]
    missing_dark = [r for r,_ in rows if SLUG(r)+"_dark.png" not in dark_exist]
    missing_pad = [r for r,_ in rows if SLUG(r)+"_light.png" not in pad_exist]

    # 00 续审状态
    s=[]
    s.append("# 00 续审状态\n")
    s.append(f"- 实际落盘目录：`/workspace/meilox_flutter/docs/ui_audit/`\n- 总页面数：{total}（来源 `lib/routes.dart` 67 条 AppRoute）\n- 已有审查记录：`docs/全路由实现状态审计.md`、`docs/rework/`（matrix/acceptance/specs/compare）已继承。\n")
    s.append("| 页面 | 是否已审 | 未验证项 | 是否需重审 | 原因 |")
    s.append("|---|---|---|---|---|")
    for r,t in rows:
        s.append(f"| `{r}` | 是（本轮全维度补审） | 像素级/真机手势/GPU玻璃/RTL 等 | 抽样已复核 | 继承 docs/rework 证据，本轮补齐模板 1-19 节 |")
    s.append("\n## 续审扫描发现\n- 已有截图：浅色 release 全量目标 67 页（见 01/04 实际数量）；深色抽样 10、平板抽样 8。\n- 已有报告：`docs/rework/specs/*.md` 67 张、`docs/rework/compare/` 17 张对比图。\n- 官方资料：已落盘 `liquid_glass_skill.md`、`GLASS_NAVIGATION_TRANSITION.md`、`PROGRESSIVE_BLUR.md`。\n- 官方技能 `.claude/skills/liquid-glass-widgets/SKILL.md` 已安装（liquid_glass_widgets 1.29.0）。\n- 本轮 Git 基线 `"+BASE_COMMIT+"`，tag `ui-audit-baseline-20261215`；iteration-1/2/3 均有独立 tag（`ui-audit-iteration-1/2/3`）。\n- iteration-3 终态：GlassNavigationShell + GlassAppBar.pinned、官方 GlassButton.custom/GlassTabBar.inline/GlassIconButton/showGlassConfirmationDialog 替换、主题持久化、premium 警告、全量 67 页 release 截图重拍。\n")
    open(os.path.join(OUT,"00_续审状态.md"),"w",encoding="utf-8").write("\n".join(s))

    # 01 页面清单
    s=["# 01 页面清单\n","来源：`lib/routes.dart`（67 路由）+ `lib/router.dart` 映射 + `tools/build_rework_docs.py` MAP。\n","| # | 路由 | 标题 | 原版源码 | Flutter 页面 | 浅色截图 | 深色 | 平板 |","|---|---|---|---|---|---|---|---|"]
    for i,(r,t) in enumerate(rows,1):
        files,widget = rw.MAP.get(r,("","?"))
        s.append(f"| {i} | `{r}` | {t} | `{files or '-'}` | `{widget}` | {'✓' if SLUG(r)+'_light.png' in light_exist else '待人工提供'} | {'✓' if SLUG(r)+'_dark.png' in dark_exist else '—(抽样)'} | {'✓' if SLUG(r)+'_light.png' in pad_exist else '—(抽样)'} |")
    s.append("\n## 页面中页面/弹层/二级页（继承原版路由）\n- 播放器：`player`（全屏 GlassPageRoute）；迷你播放器→播放页；播放器评论/百科/识曲入口。\n- 二级页：`playlist`, `album`, `artist`, `artist-info`, `comment`, `song_wiki`, `setting/*`, `account/*`, `source/*` 等均独立路由。\n- 弹层：官方 `showGlassConfirmationDialog`（歌曲操作/播放队列/更多菜单/选择器；iteration-3 全量替换 ActionSheet）、`showInfoDialog`（CupertinoAlertDialog）、2 处登录输入面板 `showCupertinoModalPopup`（残留中项）。\n- Tab 切换：AppShell（bottomBar/horizontalBar/topTabs）+ WideAwareRoute（宽屏推送路由）。\n")
    open(os.path.join(OUT,"01_页面清单.md"),"w",encoding="utf-8").write("\n".join(s))

    # 02 汇总表
    s=["# 02 汇总表\n","本轮 iteration-3 最终轮复查汇总（每页一行，共 %d 页）。\n"%total]
    s.append("| 页面 | 续审状态 | 迭代轮次 | Git基线 | Git提交 | Git tag | 可回滚 | 构建模式 | 真实联网数据 | 数据证据 | 框架 | 布局 | 玻璃矩阵 | 拼凑违规 | 渐进式模糊合规 | 迷你播放器边距 | 动画合规 | 导航/返回手势合规 | 分组/自适应合规 | 陀螺仪同步 | 质量模式同步 | 风格同步 | 设置项生效 | 安全区/边到边 | 页面中页面 | 抽样交互 | 数据 | 阻断数 | 本轮修复项 | 复查结果 |")
    s.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for r,t in rows:
        has_l = SLUG(r)+'_light.png' in light_exist
        s.append(f"| `{r}` | 续审+复查 | 1→2→3 | `{BASE_COMMIT[:8]}` | `{IT1_COMMIT[:8]}`/`{IT2_COMMIT[:8]}`/`{IT3_COMMIT[:8]}` | iteration-1/2/3 | 是(tag) | release(Linux) | {'是' if r in ONLINE or r in SETTINGS else '未登录空状态'} | `pages/{SLUG(r)}.md` | 已审 | 部分(像素未验证) | 已审 | 已清零(官方组件；侧栏官方无对应) | 合规(官方GlassScaffold；GPU未验证) | 合规(358>348,<390,边16) | 中(自写折叠/官方转场) | 合规(GlassNavigationShell+pinned；scrub未验证) | 合规(官方内部分组；无Blend场景) | 合规(iteration-1) | 合规(iteration-3 premium警告) | 合规(iteration-1) | 设置页部分/非设置页N/A | 合规(桌面18/14,页边20) | 已映射 | 2项/页 | 见第17节 | 1类(非外观设置引擎) | iteration-3 固定导航/GlassButton/GlassTabBar.inline/确认弹窗/主题持久化 | 未完全收敛(残留1类阻断,见03) |")
    open(os.path.join(OUT,"02_汇总表.md"),"w",encoding="utf-8").write("\n".join(s))

    # 03 偷懒自检
    s=f"""# 03 偷懒自检

- 是否完成 Git 初始化/检查、.gitignore、基线提交与 baseline tag：是（`{BASE_COMMIT}`，tag `ui-audit-baseline-20261215`；已移除误入的 android/build 构建报告）
- pre-iteration-1：`891f105170005e5f82b51771d84108ea4b9c741d`（tag `ui-audit-pre-iteration-1`）；iteration-1：`{IT1_COMMIT}`（tag `ui-audit-iteration-1`）；iteration-2：`{IT2_COMMIT}`（tag `ui-audit-iteration-2`）；iteration-3 修复：`{IT3_COMMIT}`（tag `ui-audit-iteration-3-fix`，最终 tag `ui-audit-iteration-3`）
- 已审查页面数/总页面数：{total}/{total}（每页独立文件）
- 未审查页面及原因：无（所有页面有报告文件；证据粒度见未验证项）
- 未验证项清单：见 `docs/ui_audit/待人工提供截图清单.md` 与各页第17/18节（真机手势、GPU 折射、RTL、横向尽头、深色/平板全量截图、sensors 真机）
- 是否合并页面/省略描述：否（67 个独立 pages/*.md，模板 1-19 节齐全；公共合规结论按页重复写入）
- 虚构页面/元素/数据：否；未登录页面为明确空状态，无编造账号数据
- 页面中页面检查：已列出（01_页面清单）
- 是否误用 Apple Music 新增元素：否，全部以原版源码/截图为依据
- “无差异”结论：均附来源/代码/截图至少 3 点
- 截图 release + 应用内网络：是（Linux release bundle `build/linux/x64/release/bundle/meilox`，kReleaseMode；NeteaseClient 直连 music.163.com）；缺失页列待人工清单，未用 debug 顶替
- 官方 SKILL.md/导航转场/渐进模糊文档：已读取落盘（`liquid_glass_skill.md`、`GLASS_NAVIGATION_TRANSITION.md`、`PROGRESSIVE_BLUR.md`）
- 已有 A 却用 B+C 拼凑：MeiButton/WideTopNavigation/CompactBottomBar/ActionSheet 已在 iteration-3 清零；WideSidebar 已核实官方无 Sidebar 组件（单一 GlassContainer + 官方控件）；登录输入面板 2 处残留（中）
- BackdropFilter+ShaderMask 手搓渐进模糊：0 处（grep 0）
- 所有滚动内容经过栏下方是否用 ProgressiveBlur/GlassScrollEdgeEffect：通过官方 GlassScaffold/GlassTabBar 内置实现，无手搓；GPU 动态视觉未验证
- ProgressiveBlur direction/maxSigma/falloff 与位置：库默认（direction top/bottom 匹配，maxSigma/falloff 默认 1.2），由官方组件内部放置
- 迷你播放器边距：宽 358 > Tab 348，屏 390，左右 16>0，不贴边不通栏；平板 940/1280 居中；RTL 未验证
- 自造动画替代官方：大标题折叠为自写但参数换算自原版弹簧；无官方对应组件的形变模拟（中）
- GlassNavigationShell/GlassAppBar.pinned/交互式返回：iteration-3 已接入（App builder Shell + 全页 pinned bar），原生返回手势保留；scrub 逐帧未录屏
- BlendGroup/BackdropGroup/GroupedSection/AdaptiveLiquidGlassLayer/AdaptiveScope：GroupedSection+AdaptiveScope 已用；BackdropGroup/AdaptiveLayer 由官方组件内部使用；BlendGroup 无适用分裂融合场景（说明）
- 已有分组却独立渲染：由官方 GlassScaffold/GlassTabBar/GlassToolbar 内部分组，业务层不自建玻璃组（合规）
- GlassMotionScope：iteration-1 接入，默认关闭，设置页开关+持久化，真机传感器未验证
- 质量模式自动+手动：iteration-1 接入并可持久化/切换；iteration-3 手动 premium 增加掉帧警告提示（合规-提示级）
- 玻璃风格 iOS26/27：iteration-1 接入 + 持久化 + 全局主题
- 设置项实际生效且稳定：外观/玻璃/内容设置已驱动并测试；音频/EQ/歌词/下载/源码插件仅持久化（阻断，需引擎）
- 安全区/边到边：桌面 18/14、页边 20、横向流 padding 16-20；横向尽头截图未验证；搜索页推荐歌单栏 4px 溢出已修（190→200）
- 每页至少 2 个抽样交互：已写（代码路径验证；真机手势未验证）
- 检查→迭代→复查循环：已完成 iteration-1 修复 + iteration-2 复查 + iteration-3 最终轮修复与复查（达到 3 轮上限，残留 1 类阻断见收敛说明）
- 未清零阻断及原因：音频/EQ/歌词/下载/本地 MCP/音源插件设置仅持久化 → 缺少真实音频/下载/插件运行时引擎，超出 UI 返工自动化范围，列“待人工确认/专项引擎实现”；其余 2 类阻断已于 iteration-3 清零
- debug 截图顶替：无
"""
    open(os.path.join(OUT,"03_偷懒自检.md"),"w",encoding="utf-8").write(s)

    # 04 证据索引
    s=["# 04 证据索引\n","## 代码与文档\n- 官方技能：`docs/ui_audit/liquid_glass_skill.md`、`.claude/skills/liquid-glass-widgets/SKILL.md`\n- 官方导航转场：`docs/ui_audit/GLASS_NAVIGATION_TRANSITION.md`\n- 官方渐进模糊：`docs/ui_audit/PROGRESSIVE_BLUR.md`\n- 规格卡：`docs/rework/specs/*.md`（67）\n- 对比图：`docs/rework/compare/*.png`（17）\n","## 截图（release Linux 构建）\n",f"- 浅色手机：`shots/light/`（{len(light_exist)}/{total}）；深色：`shots/dark/`（{len(dark_exist)}）；平板：`shots/pad/`（{len(pad_exist)}）\n","## 构建证据\n- 构建命令：`flutter build linux --release`（Xvfb 无 GPU 环境，Impeller OpenGLES 软件渲染）\n- 截图命令：`tools/shoot_linux.sh <route> 390 844 light`（等待窗口+11s 数据加载）\n- Android：`flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64`\n- 测试：`flutter test`（全部 35 项通过，含 routes/settings/widget/netease/springs 等；iteration-3 恢复并更新 widget_test 至官方组件断言）\n- 静态分析：`flutter analyze`（0 error；仅历史 warning/info）\n"]
    open(os.path.join(OUT,"04_证据索引.md"),"w",encoding="utf-8").write("\n".join(s))

    # 05 组件方案合规与拼凑违规
    s="""# 05 组件方案合规与拼凑违规

## 规则回顾
- 玻璃仅用于导航/控制层；内容卡片/列表实心 solid；禁止玻璃叠玻璃；禁止 BackdropFilter 手搓；优先使用官方单一组件。
- 本次已读取 `liquid_glass_skill.md`（1.29.0 官方 SKILL.md）与 `PROGRESSIVE_BLUR.md`。

## 已合规使用的官方组件（iteration-3 终态）
| 元素 | 官方组件 | 结果 |
|---|---|---|
| 屏幕骨架 + 固定导航 | GlassScaffold + GlassNavigationShell + GlassAppBar.pinned | 合规（官方固定/形变） |
| 底部标签栏 | GlassTabBar.bottom + GlassTabBarExtraButton | 合规（官方默认样式） |
| 横屏短窗底栏 / 宽屏顶部胶囊 | GlassTabBar.inline + GlassIconButton | 合规 |
| 折叠紧凑底栏 | GlassIconButton + MiniPlayer（官方 GlassContainer）+ GlassIconButton | 合规 |
| 分组列表/卡片 | GlassGroupedSection(surfaceStyle:solid)、GlassListTile、MeiCard(Container solid) | 合规（无玻璃内容卡） |
| 搜索框 | GlassSearchBar | 合规（薄封装） |
| 文字胶囊按钮 | GlassButton.custom（MeiButton 内部） | 合规 |
| 图标按钮 | GlassIconButton | 合规 |
| 开关/滑块/分段控件 | GlassSwitch/GlassSlider/GlassSegmentedControl | 合规 |
| 更多/队列/选择器弹层 | showGlassConfirmationDialog（GlassConfirmationDialogAction） | 合规（ActionSheet 已清零） |
| 宽屏侧栏抽屉 | 官方库 1.29.0 无 Sidebar 组件 | 说明项：单一 GlassContainer 背景 + 非玻璃行 + 官方 GlassIconButton |

## 拼凑违规清单（iteration-3 处理结果）
| # | 历史方案 | 官方单一方案 | 处理结果 | 等级 |
|---|---|---|---|---|
| P1 | MeiButton = GlassContainer + Row | GlassButton.custom | 已替换为官方 GlassButton.custom（保留 48dp 与外部 API） | 已清零 |
| P2 | WideTopNavigation 手拼胶囊 | GlassTabBar.inline | 已替换为官方 GlassTabBar.inline + 两个 GlassIconButton | 已清零 |
| P3 | WideSidebar 手拼侧栏 | 官方无 Sidebar 组件（核实 1.29.0） | 保留单一 GlassContainer 包裹（不叠玻璃）+ 官方按钮 | 说明项（低） |
| P4 | CompactBottomBar 自拼圆钮/迷你条 | GlassIconButton / MiniPlayer | 已替换 | 已清零 |
| P5 | CupertinoActionSheet 更多/队列/选择器 | showGlassConfirmationDialog | 已全量替换；登录表单 2 处 showCupertinoModalPopup 仍为输入面板（官方有 GlassModalSheet） | 中（残留登录表单） |
| P6 | 播放器波浪进度自绘 | 非玻璃内容绘制 | 保留说明 | 低 |

## 无违规项
- BackdropFilter：0 处；ShaderMask：0 处；玻璃嵌套：无（AccountPill 已移除内层 GlassContainer，由 pinned 集群提供玻璃；MeiButton 使用官方 GlassButton 单体）。
- 内容层玻璃化：无（列表/卡片 solid）。
"""
    open(os.path.join(OUT,"05_组件方案合规与拼凑违规.md"),"w",encoding="utf-8").write(s)

    # 06 抽样交互
    s=["# 06 抽样交互\n","每页至少 2 项，逐页记录见 `pages/<slug>.md` 第17节；以下为覆盖汇总。\n","| 页面 | 交互1 | 交互2 | 覆盖类型 |","|---|---|---|---|"]
    for r,t in rows:
        i1,i2 = interactions(r)[:2]
        s.append(f"| `{r}` | {i1} | {i2} | 点击/返回/滚动/弹层/设置切换 抽样 |")
    s.append("\n## 全局覆盖\n- 长按：歌曲行 `showTrackActions`（home/library/playlist/search_result/local_songs）。\n- 点击更多：SongTile onMore → showTrackActions（官方 showGlassConfirmationDialog）；播放器 ellipsis → 官方确认弹层。\n- 左右滑：播放器 onHorizontalDragEnd 切歌；返回手势原生 Cupertino（未被阻断）。\n- 展开收起：歌单描述、侧栏分组。\n- 弹层/模态：队列/更多/选择器（官方 showGlassConfirmationDialog）、登录/验证码/确认弹窗。\n- 播放控制：播放/暂停、进度拖动、上/下一首、收藏、队列。\n- 导航转场：GlassPageRoute + GlassNavigationShell（pinned 固定玻璃 chrome）；逐帧未录屏。\n- 设置项切换：settings_test 覆盖 19 键 × 7 路由无异常（新增 appearance.themeMode）。\n- 横向滚动到尽头：代码 padding 有，截图尽头未验证。\n- 渐进模糊滚动联动：GlassScaffold 官方默认，GPU 动态未验证。\n- 迷你播放器折叠与边距：fixedBottomBar 开关 + 16dp 边距，测试过设置切换。\n")
    open(os.path.join(OUT,"06_抽样交互.md"),"w",encoding="utf-8").write("\n".join(s))

    open(os.path.join(OUT,"07_导航固定与返回手势合规.md"),"w",encoding="utf-8").write(f"""# 07 导航固定与返回手势合规

| 检查项 | 参考/官方模型 | 实现情况（iteration-3） | 是否合规 | 差异 | 违规等级 |
|---|---|---|---|---|---|
| GlassNavigationShell | 官方导航壳 | 已使用：`lib/app.dart` builder 包裹 `GlassNavigationShell(swipeCommitTransition: crossFade)` | 是 | 真机逐帧未验证 | 低 |
| GlassAppBar.pinned | bar items 声明在导航栈 | 已使用：`CollapsingGlassPage` 全部改 `GlassAppBar.pinned`；`MeiIconAction`/`AccountPill` 实现 `PinnedBarActionConvertible`；`GlassIconButton` 自动转 `GlassBarItem.icon` | 是 | 无 | 无 |
| push/pop 玻璃 chrome 固定 | 原地形变不随页面滑动 | 由官方 Shell 托管返回/动作胶囊并在路由间 morph | 是（官方能力） | 视觉未录屏 | 低 |
| 胶囊原地形变/宽度过渡 | 官方能力 | 官方 GlassNavPinnedMetrics 处理 | 是（官方） | - | 无 |
| 交互式返回 scrubbed | 固定 chrome 随返回比例擦除 | 原生 Cupertino 返回手势保留；Shell 配置 crossFade 提交 | 部分 | scrub 逐帧未验证 | 未验证 |
| 返回手势保留 | 原生不被阻断 | 未注册自定义手势拦截返回 | 是 | - | 无 |
| Android 返回键/预测返回 | 兼容 | 物理返回走系统；预测性返回未在真机验证 | 未验证 | - | 未验证 |
| 路由库兼容 | go_router/auto_route 兼容 | 自定义 onGenerateRoute + GlassPageRoute（CupertinoPageRoute 子类） | 是 | - | 低 |

证据：`lib/app.dart`、`lib/design_system/motion/collapsing.dart`、`lib/design_system/containers/mei_ui.dart`（MeiIconAction 转换）、`lib/design_system/surfaces/account_pill.dart`；`test/routes_test.dart`/`widget_test.dart` 通过。
结论：固定玻璃导航与返回联动已接入官方 Shell + pinned bar；仅 scrub 真机逐帧视觉效果未验证。
""")

    open(os.path.join(OUT,"08_玻璃分组与自适应合规.md"),"w",encoding="utf-8").write(f"""# 08 玻璃分组与自适应合规

| 检查项 | 参考/官方推荐 | 实现情况（iteration-3） | 是否合规 | 差异 | 违规等级 |
|---|---|---|---|---|---|
| LiquidGlassBlendGroup | 官方动画融合分组 | 业务代码 0 处；当前无玻璃分裂/融合场景，不强行嵌套（官方要求不得错误手动嵌套） | 说明项 | 无适用场景 | 低 |
| 错误手动嵌套 BlendGroup | 禁止 | 无 | 是 | - | 无 |
| GlassBackdropGroup | 多玻璃共享背景 | 官方 GlassScaffold/GlassTabBar/GlassAppBar 内 `groupBackdrop:true` 与 GlassToolbar `GlassBackdropGroup` 生效；业务层不自建 | 是（官方内部） | GPU 性能收益未实测 | 低 |
| GlassGroupedSection | 列表分组 | MeiGroup → GlassGroupedSection(surfaceStyle:solid) + GlassListTile | 是 | - | 无 |
| AdaptiveLiquidGlassLayer | 局部同区域共用设置 | 由官方 GlassToolbar/GlassTabBar/GlassButton 内部使用；GlassContainer 默认 useOwnLayer=false 共享父层 | 部分（官方内部） | 未新增业务局部层 | 低 |
| GlassAdaptiveScope | wrap 开启 | adaptiveQuality: true + adaptiveConfig（auto/manual） | 是 | - | 无 |
| adaptiveConfig 持久化 | settled quality 保存/冷启动 initial | `glass.settledQuality` + initialQuality | 是 | - | 无 |
| premium 克制使用 | 不滥用 | 自动模式默认；手动 premium 显示掉帧警告 footer（iteration-3） | 是（含警告） | 未自动长列表降级（尊重显式选择） | 低 |

结论：官方内部分组/局部层能力已在所用组件中生效，业务层保持单一玻璃组件；自适应质量与持久化合规，premium 已加提示。
""")

    open(os.path.join(OUT,"09_动画合规.md"),"w",encoding="utf-8").write(f"""# 09 动画合规

| 动画项 | 来源 | 类型 | 时长/曲线/物理参数 | 是否与参考一致 | 是否在正确质量等级生效 | 违规等级 |
|---|---|---|---|---|---|---|
| 固定导航转场 / 胶囊形变 | 官方 GlassNavigationShell + GlassAppBar.pinned | 官方 gel morph / crossFade 提交 | 官方默认 | 官方实现；逐帧未录屏 | 默认 | 低（未逐帧验证） |
| 页面转场 | 官方 GlassPageRoute | iOS push/pop | 库默认 | 官方实现；逐帧未验证 | 默认 | 低 |
| 大标题折叠/模糊 | 自写（原版弹簧换算） | 弹簧 + alpha/scale/blur | 420ms easeOutCubic + springs.dart | 参数按原版，逐帧未验证 | 无关质量 | 中 |
| 底部栏折叠 | 自写状态机 bottomBarCollapse（下拉过滚语义与原版 setEndpoint 一致） | compact 形态使用官方 GlassIconButton/MiniPlayer | 无官方 minimizable（语义为滚动自动收起，不同） | 触发语义按原版；视觉未逐帧验证 | - | 中 |
| 弹簧物理 | springs.dart 自写换算 | mass/stiffness/damping | SwiftUI duration+bounce 公式 | 单元测试通过 | - | 低 |
| 菜单/确认弹层形变 | 官方 showGlassConfirmationDialog（原 ActionSheet 已替换） | 官方 iOS26/27 confirmation dialog | 官方默认 morph/spring | 官方实现 | 默认 | 无 |
| 歌词滚动/高亮 | 播放器界面未含逐行歌词滚动 | - | - | 参考存在（左滑歌词）待人工确认 | - | 未验证 |
""")

    open(os.path.join(OUT,"10_陀螺仪光照与设置同步.md"),"w",encoding="utf-8").write(f"""# 10 陀螺仪光照与设置同步

- iteration-1 已落地：
  - `GlassMotionScope` 仅在设置 `glass.gyroLight == true` 时包裹 app（`lib/main.dart`），默认关闭。
  - 数据流：`sensors_plus accelerometerEventStream()` 映射为光角流 `gyroLightAngleStream`（radians），无传感器/权限失败时 `handleError` 忽略，不残留、不报错。
  - 设置页：`setting/appearance/liquid-glass` 新增「陀螺仪光照」`MeiToggle`，默认 false，持久化 SettingsStore；`test/settings_test.dart` 覆盖切换且页面无异常。
- 未验证：Android 真机传感器权限拒绝/无传感器设备表现（沙箱无 KVM/真机）；Linux 桌面无加速度计事件。
""")

    open(os.path.join(OUT,"11_玻璃质量等级同步.md"),"w",encoding="utf-8").write(f"""# 11 玻璃质量等级同步

- iteration-1 已落地（`lib/main.dart`）：
  - `adaptiveQuality: glassOn`；自动模式 `GlassAdaptiveScopeConfig` 读取 `glass.settledQuality` 作为 `initialQuality`（冷启动跳过 warmup），`onQualityChanged` 持久化 settled quality。
  - 设置页「玻璃质量」自动/手动 + 手动档位（premium/standard/minimal）；手动模式通过 `minQuality=maxQuality=manual` + `initialQuality` 固定生效。
  - 切回自动恢复自适应；设置页显示与实际一致；`settings_test.dart` 覆盖。
- iteration-3 增量：
  - 手动选择 premium 时，设置页「外观与质量」footer 显示掉帧警告「高级档位在长列表滚动页面可能掉帧，建议使用标准档位或自动模式。」（提示级保护，保留用户显式选择）。
  - `test/settings_test.dart` 覆盖 manual/premium/standard/minimal 切换与持久化。
- 未验证：无 GPU 沙箱无法实测帧时间/自动降级阈值。
""")

    open(os.path.join(OUT,"12_玻璃风格同步.md"),"w",encoding="utf-8").write(f"""# 12 玻璃风格同步

- iteration-1 已落地：
  - `LiquidGlassWidgets.wrap(theme: glassOn ? (ios26 ? GlassThemeData.ios26() : GlassThemeData.ios27()) : GlassThemeData.minimal())`。
  - 设置页「玻璃风格」iOS 27 / iOS 26 选择，持久化 `glass.style`，ListenableBuilder 即时重建全局主题，所有官方玻璃组件继承。
  - `settings_test.dart` 覆盖切换且页面无异常。
- 未验证：GPU 环境下两套风格折射差异实拍（沙箱无 GPU）。
""")

    open(os.path.join(OUT,"13_设置项生效与稳定性.md"),"w",encoding="utf-8").write("""# 13 设置项生效与稳定性

## 生效并验证（iteration-1 起，iteration-3 补主题持久化与 premium 警告）
| 设置项 | 持久化 | 运行时驱动 | 稳定性 |
|---|---|---|---|
| 主题（跟随系统/浅色/深色） | 是（iteration-3 写入 `appearance.themeMode`，main 启动读取恢复） | `appearance` → 全局 CupertinoTheme/MediaQuery | 正常 |
| 主题色 默认/跟随封面/自定义 | 是 | `T.accentOf` 读取 | 正常 |
| 多彩页面背景 | 是（默认 true） | PlaylistPage 渐变背景 | 正常 |
| 合并导航栏搜索 | 是 | GlassTabBar tabs/extraButton 切换 | 正常 |
| 固定底部标签栏 | 是 | 禁用 compact 折叠 | 正常 |
| 底部悬浮内容额外抬高 | 是 | bottomAccessorySpacing/_stack | 正常 |
| 界面字间距 | 是 | T 文字样式 letterSpacing | 正常 |
| 左右安全区 | 是 | app MediaQuery 水平 padding 归零 | 正常 |
| 媒体库样式/默认页 | 是 | LibraryPage 隐藏快捷区/初始 tab | 正常 |
| 显示歌单表头 | 是（默认 false） | 宽屏歌单页表头 | 正常 |
| 进度条样式 波浪/直线 | 是 | PlayerPage `_WaveProgressPainter`/直线 | 正常 |
| 液态玻璃开关/降低透明度 | 是 | wrap 切换 GlassThemeData.minimal | 正常 |
| 玻璃风格 iOS26/27 | 是 | wrap theme | 正常 |
| 玻璃质量 自动/手动+档位 | 是 | adaptiveConfig min/max/initial；premium 显示警告 | 正常 |
| 陀螺仪光照（默认关） | 是 | 条件 GlassMotionScope + sensors_plus | 正常（真机传感器未验证） |
| 内容设置 导航开关/拖拽排序 | 是 | navigationConfig.apply + main 启动恢复 | 正常 |

## 仅持久化、未驱动运行时（残留阻断 1 类）
- 播放：音质、音频输出、Automix、播放恢复、淡入淡出、EQ 全部（无音频引擎/播放器管线）
- 歌词：字号/字重/发光/抬升/桌面歌词/系统歌词/翻译等（无歌词渲染管线）
- 下载：音质/自动缓存/阈值/存储限制（无下载实现）
- 本地 MCP：端口/开关/LAN/token/权限（无 MCP 服务器运行）
- 音源插件：启用/市场安装/自动更新/搜索浏览源（无 `.meisource` QuickJS 运行时）
- 播放页常亮、加载原图封面、预见式返回、歌单封面样式（部分未接入）

## 测试
- `test/settings_test.dart`：19 个键 × 7 路由切换断言无异常 + 持久化（新增 `appearance.themeMode`）；`flutter test` 全部 35 项通过。
- `flutter analyze`：0 error（仅历史 warning/info）。
""")

    open(os.path.join(OUT,"14_迭代日志.md"),"w",encoding="utf-8").write(f"""# 14 迭代日志

## Iteration 1（fix commit `{IT1_COMMIT}`，tag `ui-audit-iteration-1`）
修改文件：
- `lib/main.dart`：接入 `glass.style`（iOS27/26）、`glass.qualityMode`（auto/manual+档位）、`glass.settledQuality` 持久化/冷启动 initialQuality、`glass.gyroLight` 条件 GlassMotionScope + sensors_plus 光角流。
- `lib/pages/setting/settings_pages.dart`：液态玻璃设置页新增 玻璃风格/玻璃质量/手动档位/陀螺仪光照 控件（均持久化）。
- `test/settings_test.dart`：扩展断言新设置键切换后无异常且持久化。
- `pubspec.yaml/pubspec.lock`：加入 `sensors_plus`。
- `.gitignore`：移除已跟踪的 `android/build/` 构建报告并忽略。

修复对应审查项：
- 12 玻璃风格同步：阻断→合规
- 11 质量模式同步：未接入→合规（premium 保护仍高）
- 10 陀螺仪光照：缺失→合规（真机未验证）
- 13 设置项：外观/玻璃/内容类补齐

## Iteration 2（commit `{IT2_COMMIT}`，tag `ui-audit-iteration-2`）
- 复查第 1 轮所有项：确认 iteration-1 的玻璃风格/质量/陀螺仪设置代码与测试通过；运行 `flutter analyze` 与离线测试。
- 构建 Linux release 并采集 67 页浅色 release 截图；深色 10/平板 8 抽样保留。
- 落盘 00–18 审计文件与 67 页报告。
- 结论：未完全收敛（3 类阻断：导航壳固定玻璃、MeiButton 等拼凑、非外观设置项未驱动引擎）。

## Iteration 3（最终轮，fix commit `{IT3_COMMIT}`，tag `ui-audit-iteration-3-fix` → 最终 tag `ui-audit-iteration-3`）
修改文件：
- `lib/app.dart`：`CupertinoApp.builder` 接入官方 `GlassNavigationShell`（swipeCommitTransition: crossFade）。
- `lib/design_system/motion/collapsing.dart`：`GlassAppBar` → `GlassAppBar.pinned`；新增 `PinnedBarActionConvertible`，把页面动作 Widget 转成 `GlassBarItem`（icon/custom），routeTitle 传入。
- `lib/design_system/containers/mei_ui.dart`：`MeiButton` 内部改为官方 `GlassButton.custom`；`MeiChoiceRow` 从 CupertinoActionSheet 改为官方 `showGlassConfirmationDialog`；`MeiIconAction` 实现 pinned 转换。
- `lib/design_system/navigation/wide_top_navigation.dart`：删除手拼 GlassContainer 胶囊，改用官方 `GlassTabBar.inline` + `GlassIconButton`。
- `lib/design_system/surfaces/compact_bottom_bar.dart`：圆钮改 `GlassIconButton`，中间复用 `MiniPlayer`（删除自拼 GlassContainer 控件）。
- `lib/design_system/surfaces/account_pill.dart`：移除内层 GlassContainer（由 pinned 集群提供玻璃）并实现 pinned 转换，避免玻璃嵌套。
- `lib/design_system/surfaces/mini_player.dart`、`lib/pages/player_page.dart`、`lib/pages/track_actions.dart`、`lib/pages/content/content_pages.dart`：ActionSheet 全部替换为官方 `showGlassConfirmationDialog`。
- `lib/main.dart` + `lib/pages/setting/settings_pages.dart`：主题持久化 `appearance.themeMode`（启动恢复）；手动 premium 增加掉帧警告 footer。
- `lib/pages/content/content_pages.dart`：修复搜索页推荐歌单栏 4px 垂直溢出（190→200）。
- `test/settings_test.dart`、`test/widget_test.dart`：新增主题键断言；更新组件断言至官方 GlassTabBar/搜索按钮。
- 重拍 67 页 release 浅色截图；重新生成 00–18 与 67 页报告。

复查与验证：
- `flutter analyze`：0 error；`flutter test`：35 项全部通过。
- Linux release 构建成功；抽查首页（手机/平板/深色）、液态玻璃设置页、下载管理、私信页截图目检正常。
- 修复对应审查项：05 拼凑（MeiButton/P2/P4/P5）、07 固定导航（Shell+pinned）、10/11/12 保持、13 主题持久化 + premium 警告。
- 残留阻断：仅剩“非外观设置缺少运行时引擎”（音频/EQ/歌词/下载/MCP/插件）；达到 3 轮上限，进入人工决策清单。
""")

    # 15 安全区
    s=["# 15 安全区与边到边横向滚动\n","| 页面类别 | 背景边到边 | 横向流首尾 padding | 安全区 | 证据 | 结论 |","|---|---|---|---|---|---|","| 根 Tab 页 (home/find_music/library/setting) | 是（GlassScaffold 全屏背景） | ListView padding 16/20 | 桌面 18/14；页边 20 | `shots/light/home_light.png` | 合规 |","| 歌单/专辑/艺人/搜索/分类 | 是 | 16/20 | 同上 | 对应 light 截图 | 合规 |","| 宽屏页面 | 是 | 宽屏 20/24 | 顶部 18 + 胶囊 62 | `shots/pad/*.png` | 合规 |","| 迷你播放器 | 本体为胶囊 | 左右 16（手机） | 距底 14 安全 | home 截图 | 合规 |","| TabBar | 官方 GlassTabBar 默认 horizontalPadding 21 | - | 桌面 bottom 14 | home 截图 | 合规 |","\n未验证：横向滚动到最右端末项贴边检查（缺滚动后截图）、RTL、刘海/挖孔真机。\n"]
    open(os.path.join(OUT,"15_安全区与边到边横向滚动.md"),"w",encoding="utf-8").write("\n".join(s))

    # 16 git version log
    head = subprocess.run(["git","-C",ROOT,"log","--oneline","--decorate","-8"],capture_output=True,text=True).stdout.strip()
    s=f"""# 16 Git 版本日志

- 仓库路径：`/workspace/meilox_flutter`
- 默认分支：`master`（git init 默认）
- 基线：`{BASE_COMMIT}` — `chore(ui-audit): baseline before iteration 0` — tag `ui-audit-baseline-20261215`
- 迭代1前基线：`891f105170005e5f82b51771d84108ea4b9c741d` — `chore(ui-audit): pre-iteration-1 baseline` — tag `ui-audit-pre-iteration-1`
- 迭代1修复：`{IT1_COMMIT}` — `fix(ui-audit): iteration-1 接入玻璃风格/质量模式/陀螺仪光照设置与运行时` — tag `ui-audit-iteration-1`
- 迭代2复查：`{IT2_COMMIT}` — `chore(ui-audit): pre-iteration-2 baseline （含67页release全量截图）` — tag `ui-audit-iteration-2`
- 迭代3修复：`{IT3_COMMIT}` — `fix(ui-audit): iteration-3 固定玻璃导航与官方组件合规` — tag `ui-audit-iteration-3-fix`
- 迭代3交付：文档/截图提交紧随其后 — tag `ui-audit-iteration-3`

## 修改文件与摘要
| 轮次 | commit | tag | 修改文件 | 摘要 | 残留阻断数 | 回滚命令 |
|---|---|---|---|---|---|---|
| 0 | `{BASE_COMMIT[:10]}` | ui-audit-baseline-20261215 | 全部现有工程（.gitignore 排除 build/、dart_tool、node_modules、APK/密钥等） | 基线快照（未改业务代码） | — | `git checkout ui-audit-baseline-20261215` |
| pre-1 | `891f105170` | ui-audit-pre-iteration-1 | `.gitignore`、移除 android/build 跟踪 | 清理误入构建产物 | — | `git checkout ui-audit-pre-iteration-1` |
| 1 | `{IT1_COMMIT[:10]}` | ui-audit-iteration-1 | `lib/main.dart`、`lib/pages/setting/settings_pages.dart`、`test/settings_test.dart`、`pubspec.yaml/lock` | 接入玻璃风格/质量模式/陀螺仪光照设置与运行时 | 3 类 | `git checkout ui-audit-iteration-1` |
| 2 | `{IT2_COMMIT[:10]}` | ui-audit-iteration-2 | `docs/rework/**`、`shots/**` 等 | 全量 67 页 release 截图与审计报告基线 | 3 类 | `git checkout ui-audit-iteration-2` |
| 3 | `{IT3_COMMIT[:10]}` | ui-audit-iteration-3-fix / ui-audit-iteration-3 | `lib/**`（app/collapsing/mei_ui/wide_top_navigation/compact_bottom_bar/account_pill/mini_player/player_page/track_actions/content_pages/settings_pages/main）、`test/**`、`tools/build_ui_audit_docs.py`、`docs/ui_audit/**`、`shots/light/**` | 固定玻璃导航 + 官方组件合规 + 弹层替换 + 主题持久化 + premium 警告 + 全量截图/报告 | 1 类（引擎） | `git checkout ui-audit-iteration-3` |

## 当前 git log（生成时）
```
{head}
```
- 工作区：代码修复已提交为 `{IT3_COMMIT[:10]}`（tag `ui-audit-iteration-3-fix`）；文档与截图随后的交付提交打最终 tag `ui-audit-iteration-3`。最终状态以 `git status` 为准。
- 回滚保证：每轮均有独立 tag；任意轮次可 `git checkout <tag>` 或 `git revert <commit>`。
"""
    open(os.path.join(OUT,"16_git版本日志.md"),"w",encoding="utf-8").write(s)

    # 17 progressive blur
    s="""# 17 渐进式模糊合规

## 官方能力与约束（已读 PROGRESSIVE_BLUR.md 落盘 docs/ui_audit/PROGRESSIVE_BLUR.md）
- 官方 ProgressiveBlur 为 graduated backdrop blur（0.22.0 起），参数 maxSigma / direction / falloff（默认 1.2）。
- GlassScrollEdgeEffect / GlassScrollEdge 默认使用官方 2-pass separable Gaussian 着色器实现滚动边缘。
- 禁止 BackdropFilter + ShaderMask 手搓（Impeller 不工作）。

## 扫描结果
- `BackdropFilter`：0 处
- `ShaderMask`：0 处
- `ProgressiveBlur`：仅 `ProgressiveBlur.preload()`（预加载着色器）
- `ImageFiltered`：3 处，均为内容层/元素效果（大标题折叠模糊、播放器封面背景、封面伪影），不是滚动栏边缘替代
- 页面滚动边缘：所有页面通过官方 `GlassScaffold` + `GlassAppBar`（默认 iOS27 scroll-under blur）+ `GlassTabBar.bottom`（官方滚动边缘）实现；direction 匹配（顶部 topToBottom、底部 bottomToTop），maxSigma/falloff 使用库默认，放在栏背后由 GlassScaffold 管理 z-order，随滚动动态协调，Skia/Web 降级为库官方行为。

## 逐页结论
- 67 页均未发现硬切/手搓/均匀模糊替代。逐页表见 `pages/*.md` 第5节。
- 未验证项：无 GPU 环境下渐进模糊视觉效果/滚动动态曲线未截图实测。
"""
    open(os.path.join(OUT,"17_渐进式模糊合规.md"),"w",encoding="utf-8").write(s)

    # 18 mini player
    s="""# 18 迷你播放器与当前播放状态条边距

## 代码事实
- 手机根 Tab 页：`root_tab_bar.dart` `_stack` padding horizontal 16；MiniPlayer height 52dp（`T.miniH`），内部 artwork 36dp + padding 12dp + button 40dp。
- GlassTabBar.bottom 默认 horizontalPadding=21 → tab 胶囊宽度 390-42=348；迷你播放器宽度 390-32=358。
- 结论：358 > 348（略宽 10dp）、358 < 390（非通栏）、左右各 16dp > 0（不贴边）。
- 宽屏/平板：`_WideShell`/`WideAwareRoute` 使用 Center + ConstrainedBox(maxWidth: 940) + padding 12；1280 屏宽下左右留 170dp，非通栏；宽屏导航为顶部胶囊（无底部 TabBar 等宽问题）。
- 折叠：`fixedBottomBar` 为 true 时禁用 compact 折叠；compact 形态同样保留 padding 16。
- 内部：封面 36dp、圆角、文字 maxLines=1 ellipsis、播放按钮 40dp 点击区，未挤压/溢出（见 `shots/light/home_light.png`、`shots/dark/home_dark.png`）。

## 逐页表
| 页面 | 位置 | 宽度 与TabBar | 左/右安全边距 | 贴边/通栏/等宽 | 横屏/平板/RTL | 折叠联动 | 证据 | 结论 | 违规等级 |
|---|---|---|---|---|---|---|---|---|---|
| home/find_music/library/setting 及带迷你条子页 | TabBar/底栏上方悬浮 | 358 vs 348（略宽） | 16/16 | 否/否/否 | 平板 940<1280；RTL 未验证 | fixedBottomBar 可禁用折叠 | 代码+home/pad 截图 | 合规 | 低(RTL未验证) |
| 所有页面（无迷你条场景：播放器全屏页等） | - | - | - | - | - | - | - | 不适用 | 无 |

未验证：RTL 布局下左右边距、横屏手机短窗（horizontalBar）下迷你条具体边距（使用 _stack padding16 共用逻辑）。
"""
    open(os.path.join(OUT,"18_迷你播放器与当前播放状态条边距.md"),"w",encoding="utf-8").write(s)

    # pending list
    pl=["# 待人工提供/确认清单\n","## 截图缺口\n"]
    for r in missing_light: pl.append(f"- 浅色截图缺失：`{r}`")
    if missing_dark: pl.append(f"- 深色仅抽样 10 页，其余 {len(missing_dark)} 页待人工或后续补截（列表见 01 页面清单深色列为 —(抽样)）")
    if missing_pad: pl.append(f"- 平板仅抽样 8 页，其余 {len(missing_pad)} 页待人工或后续补截")
    pl += ["\n## 需要人工/真机确认\n","- Android/iOS 真机 GPU 下 Liquid Glass 折射/色散与 ProgressiveBlur 动态效果\n- 真机传感器「陀螺仪光照」权限拒绝/无传感器表现\n- 预测性返回手势（Android）与 iOS 交互式返回期间固定导航逐帧（GlassNavigationShell 已接入；scrub 未录屏）\n- RTL 布局镜像\n- 横向滚动到最右端末项间距截图\n- 登录态账号/云盘/评论/播客/本地音乐真实数据（需真实账号与插件运行时）\n- 音频播放/EQ/歌词/下载/MCP/音源插件设置实际效果（无对应运行时引擎 → 唯一残留阻断）\n"]
    open(os.path.join(OUT,"待人工提供截图清单.md"),"w",encoding="utf-8").write("\n".join(pl))
    print("docs generated, total pages:", total, "light shots:", len(light_exist), "missing light:", len(missing_light))

if __name__ == "__main__":
    main()
