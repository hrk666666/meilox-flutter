## `listen_together` — 一起听
- 原版入口：`listentogether/ListenTogetherScreen.kt`（合计 192 行）
- Flutter 实现：`ListenTogetherPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=缺失；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“一起听”、“刷新”、“房间：%1$s”、“%1$d 位成员”、“网易云音乐一起听邀请”、“和我一起听歌\n%1$s”、“邀请朋友”、“结束房间”、“创建房间”、“粘贴网易云一起听邀请链接”、“粘贴邀请”、“加入房间”、“邀请链接需要同时包含房间 ID 与邀请者 ID。”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
