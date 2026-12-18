# PROMPT（本轮 UI 审查修复任务规则，压缩落盘，供每轮重读）
> 原始完整提示词由用户在 2026-12-17 会话粘贴，本文件为关键条款逐章摘要，章节编号与原文一致。

- 0 核心偏好：逐页改逐页对比；每页必须看参考项目对应页；逐元素逐参数（圆角/padding/字号/行高/字重/颜色/alpha/边框/阴影/模糊 sigma/玻璃组件/quality/图标/热区/比例/对齐/z-order/SafeArea/动画参数）；循环：Git 基线→参考截图基准库→数据结构对齐→单页对照→单页修复→单页复查→下一页。
- 1 自主执行中途不停；只在全部完成或满足停机条件时汇报。
- 2 Git：先 init/.gitignore/基线提交+tag；每轮 pre-iteration、每页 pre/post、每轮 iteration 提交+tag；禁止 amend/force push；记录 16_git版本日志.md。
- 3 参考源：MeloX-Android、youshen2/MeloX(iOS)、NEORUAA/MeiloX、melox.luoxe.cn；玻璃库 liquid_glass_widgets（SKILL.md、GLASS_NAVIGATION_TRANSITION.md、PROGRESSIVE_BLUR.md 已落盘 docs/ui_audit/）。
- 4 截图基准库：reference_screenshots/ + 20_参考截图基准库.md；每张参考截图匹配同页/同数据/同状态后 release 构建截图对比，写 21_截图逐张对比记录.md。
- 5 数据结构对齐：TrackRef/AlbumRef/ArtistRef/PlaylistRef 需 provider 身份+不透明字符串 ID；Queue 版本化快照/重复曲目保位置；字段/类型/持久化/桥接一致；写 23。
- 6 布局范式：禁止固定槽位模拟动态布局；写 24。
- 7 AI 错误防御 10 类：硬编码 token、状态漂移、上下文丢失、约束错误、幻觉 API、状态管理混乱、假数据、异步竞态、只改表面、报告偷懒；写 25。
- 8 单页报告：参考/实现元素清单与差集、元素-参数对照表、元素完整性自检、截图逐项对比、数据结构、布局范式、AI 防御、玻璃矩阵、拼凑清单、渐进模糊、迷你播放器边距、动画、导航固定、分组自适应、设置项生效、陀螺仪、质量等级、玻璃风格、安全区/边到边、页面中页面、数据真实性、抽样交互、差异分级、修复建议、构建与数据来源。
- 9-13 合规：只用官方组件（禁止 B+C 拼凑）、禁止 BackdropFilter+ShaderMask 手搓渐进模糊（用 ProgressiveBlur/GlassScrollEdgeEffect）、动画必须官方机制、读取官方 SKILL.md。
- 11/14 迷你播放器：位于 TabBar 上方，宽于 TabBar 但小于屏宽，左右边距>0，不贴边/不通栏/不与 TabBar 等宽；横向滚动首尾 padding、背景边到边。
- 15-18 设置项必须真实生效可持久化可回退；GlassMotionScope opt-in 默认关；质量等级自动+手动覆盖；玻璃风格 iOS26/27 全局生效。
- 19 导航固定 GlassNavigationShell + GlassAppBar.pinned，返回手势保留；20 分组/自适应；21 每页抽样 ≥2 交互；22 Apple Music 官方设计仅作裁定；23 release 构建+真实联网数据（禁止伪造/Mock/外部粘贴）；24 Linux 交叉编译 Windows 绿色版 zip+sha256；25 工具失败即记录继续，最多重试 2 次；26 STATE.md 外部记忆每轮读写；27 全流程十步；28 汇总表/偷懒自检/全部落盘文件/页面独立报告；29 输出要求；30 环境约束（低配无 GPU Linux 串行、文件落本地工作区、premium 光学效果标环境限制未验证）。
