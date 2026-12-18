## `account/security/authorizations` — 授权管理
- 原版入口：`account/AccountFeatureScreens.kt`（合计 400 行）
- Flutter 实现：`AccountDevicesPage(tab=1)`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=缺失；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“重试”、“第三方账号绑定”、“刷新”、“微信”、“QQ”、“微博”、“网易邮箱”、“已绑定”、“未绑定”、“网易音乐人”、“登录网易云音乐”、“已入驻”、“未入驻”、“播客创作者”、“已开启”、“内容创作者”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
