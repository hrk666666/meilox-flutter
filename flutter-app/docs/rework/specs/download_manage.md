## `download_manage` — 下载管理
- 原版入口：`setting/DownloadManageScreen.kt`（合计 238 行）
- Flutter 实现：`DownloadManagePage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=shots/light/download_manage_light.png；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“全部”、“进行中”、“已暂停”、“已完成”、“失败”、“恢复下载”、“下载管理”、“清空下载”、“部分下载未能删除。”、“没有%1$s任务”、“等待”、“完成”、“暂停”、“恢复”、“删除”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
