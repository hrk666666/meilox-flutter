## `comment` — 评论
- 原版入口：`comment/CommentScreen.kt,comment/component/CommentItem.kt`（合计 539 行）
- Flutter 实现：`CommentPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=shots/light/comment_light.png；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“评论已发送”、“点赞操作失败：%1$s”、“评论（%1$d）”、“评论”、“内容加载失败”、“重试”、“还没有评论，分享你的感受吧。”、“登录后参与讨论”、“登录”、“回复 %1$s”、“取消回复”、“写下你的评论…”、“发送”、“发送失败：%1$s”、“收起回复”、“展开 %1$d 条回复”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
