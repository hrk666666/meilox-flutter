## `account/home` — 账号主页
- 原版入口：`account/AccountHomeScreen.kt`（合计 824 行）
- Flutter 实现：`AccountHomePage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=shots/light/account_home_light.png；dark=shots/dark/account_home_dark.png；pad=缺失
- 原版文案（从源码提取）：“账号主页”、“刷新”、“歌单 · %1$d”、“重试”、“我喜欢的音乐”、“%1$d 首歌曲”、“累计听歌 %1$s 首”、“累计收听”、“暂不可用”、“复制”、“用户ID %1$s”、“关注”、“粉丝”、“歌单”、“听歌足迹”、“我的听歌排行”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
