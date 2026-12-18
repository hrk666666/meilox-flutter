## `private_message` — 会话
- 原版入口：`social/SocialScreens.kt`（合计 736 行）
- Flutter 实现：`PrivateConversationPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：`ref/private_message.jpg`
- 截图证据：light=缺失；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“官方号消息”、“私信”、“发起私信”、“刷新”、“内容加载失败”、“暂无官方号消息”、“重试”、“搜索关注的人”、“暂无可用联系人”、“复制内容”、“会话”、“输入消息”、“发送”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
