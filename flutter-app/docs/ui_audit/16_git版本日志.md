# 16 Git 版本日志

- 仓库路径：`/workspace/meilox_flutter`
- 默认分支：`master`（git init 默认）
- 基线：`6f236253530f4c3d1f1253be88911e4838f0dd60` — `chore(ui-audit): baseline before iteration 0` — tag `ui-audit-baseline-20261215`
- 迭代1前基线：`891f105170005e5f82b51771d84108ea4b9c741d` — `chore(ui-audit): pre-iteration-1 baseline` — tag `ui-audit-pre-iteration-1`
- 迭代1修复：`35d387ee40de7137552112b1dd41687ce2531d9e` — `fix(ui-audit): iteration-1 接入玻璃风格/质量模式/陀螺仪光照设置与运行时` — tag `ui-audit-iteration-1`
- 迭代2复查：`ui-audit-iteration-2` — `chore(ui-audit): pre-iteration-2 baseline （含67页release全量截图）` — tag `ui-audit-iteration-2`
- 迭代3修复：`63ea9c3c08faff3a11fbd727538ec521530c1ac4` — `fix(ui-audit): iteration-3 固定玻璃导航与官方组件合规` — tag `ui-audit-iteration-3-fix`
- 迭代3交付：文档/截图提交紧随其后 — tag `ui-audit-iteration-3`

## 修改文件与摘要
| 轮次 | commit | tag | 修改文件 | 摘要 | 残留阻断数 | 回滚命令 |
|---|---|---|---|---|---|---|
| 0 | `6f23625353` | ui-audit-baseline-20261215 | 全部现有工程（.gitignore 排除 build/、dart_tool、node_modules、APK/密钥等） | 基线快照（未改业务代码） | — | `git checkout ui-audit-baseline-20261215` |
| pre-1 | `891f105170` | ui-audit-pre-iteration-1 | `.gitignore`、移除 android/build 跟踪 | 清理误入构建产物 | — | `git checkout ui-audit-pre-iteration-1` |
| 1 | `35d387ee40` | ui-audit-iteration-1 | `lib/main.dart`、`lib/pages/setting/settings_pages.dart`、`test/settings_test.dart`、`pubspec.yaml/lock` | 接入玻璃风格/质量模式/陀螺仪光照设置与运行时 | 3 类 | `git checkout ui-audit-iteration-1` |
| 2 | `ui-audit-i` | ui-audit-iteration-2 | `docs/rework/**`、`shots/**` 等 | 全量 67 页 release 截图与审计报告基线 | 3 类 | `git checkout ui-audit-iteration-2` |
| 3 | `63ea9c3c08` | ui-audit-iteration-3-fix / ui-audit-iteration-3 | `lib/**`（app/collapsing/mei_ui/wide_top_navigation/compact_bottom_bar/account_pill/mini_player/player_page/track_actions/content_pages/settings_pages/main）、`test/**`、`tools/build_ui_audit_docs.py`、`docs/ui_audit/**`、`shots/light/**` | 固定玻璃导航 + 官方组件合规 + 弹层替换 + 主题持久化 + premium 警告 + 全量截图/报告 | 1 类（引擎） | `git checkout ui-audit-iteration-3` |

## 当前 git log（生成时）
```
63ea9c3 (HEAD -> master, tag: ui-audit-iteration-3-fix) fix(ui-audit): iteration-3 主题恢复不覆盖自动化深色启动标志
e2b8264 fix(ui-audit): iteration-3 固定玻璃导航与官方组件合规
56fec4d (tag: ui-audit-pre-iteration-2) chore(ui-audit): pre-iteration-2 baseline （含67页release全量截图）
35d387e (tag: ui-audit-iteration-1) fix(ui-audit): iteration-1 接入玻璃风格/质量模式/陀螺仪光照设置与运行时
891f105 (tag: ui-audit-pre-iteration-1) chore(ui-audit): pre-iteration-1 baseline
6f23625 (tag: ui-audit-baseline-20261215) chore(ui-audit): baseline before iteration 0
```
- 工作区：代码修复已提交为 `63ea9c3c08`（tag `ui-audit-iteration-3-fix`）；文档与截图随后的交付提交打最终 tag `ui-audit-iteration-3`。最终状态以 `git status` 为准。
- 回滚保证：每轮均有独立 tag；任意轮次可 `git checkout <tag>` 或 `git revert <commit>`。

## 2026-12-17 重建 Git 基线（工作区重新初始化）
- 基线：`57dfdd4` `chore(ui-audit): baseline before iteration 0` — tag `ui-audit-baseline-20261217`（随后 `4eac4a9` 将 dist zip 移出跟踪）
- pre-iteration-4：`4eac4a9` — tag `ui-audit-pre-iteration-4`
- iteration-4：`dca033f` `fix(ui-audit): iteration-4 顶部滚动边缘改单层渐进模糊并覆盖歌单页` — tag `ui-audit-iteration-4`
- 回滚：`git checkout ui-audit-baseline-20261217` / `git revert dca033f`
- 说明：旧记录中的 commit 6f23625 等属于此前初始化的仓库，重构后工作区不再包含该历史。

## 2026-12-17 Iteration 5
- pre-iteration-5：`8089edb` — tag `ui-audit-pre-iteration-5`
- iteration-5 修复：`2375510` `fix(ui-audit): iteration-5 曲目菜单/滚动截图修复、provider 身份与版本化队列、菜单真实路由` — tag `ui-audit-iteration-5`
- 回滚：`git checkout ui-audit-iteration-4` / `git revert 2375510`
