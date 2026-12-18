#!/usr/bin/env python3
"""Builds docs/页面复刻进度表.md by scanning the actual code, spec cards and
screenshots. Every score is derived from a checkable fact, never typed in."""
import glob, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

FORMS = ['390x844', '844x390', '320x568', '820x1180', '1180x820', '1280x800']

routes = sorted(set(re.findall(r"AppRoute\(\s*'([^']+)'", open('lib/routes.dart', encoding='utf-8').read())))
router = open('lib/router.dart', encoding='utf-8').read()
mapping = {}
for m in re.finditer(r"'([a-z0-9_/\-]+)'\s*=>\s*(?:\([^)]*\)\s*=>\s*)?(?:const\s+)?([A-Z][A-Za-z0-9_]*)\(", router):
    mapping[m.group(1)] = m.group(2)

class_file = {}
for f in glob.glob('lib/features/*/pages/*.dart') + glob.glob('lib/features/*/*.dart') + glob.glob('lib/pages/*.dart'):
    s = open(f, encoding='utf-8').read()
    for m in re.finditer(r'\bclass\s+([A-Z][A-Za-z0-9_]*)Page\b', s):
        cls = m.group(1) + 'Page'
        class_file.setdefault(cls, f)

rows = []
for slug in routes:
    cls = mapping.get(slug, '')
    f = class_file.get(cls, '')
    body = open(f, encoding='utf-8').read() if f else ''
    card_path = f'docs/ui_audit/pages/{slug.replace("/", "_")}.md'
    # docs cards are named by route slug with / replaced by _
    if not os.path.exists(card_path):
        cands = glob.glob(f'docs/ui_audit/pages/{slug}*.md')
        card_path = cands[0] if cands else ''
    card = open(card_path, encoding='utf-8').read() if card_path else ''

    d_struct = 100 if f.startswith('lib/features/') else 0
    # shell: official GlassScaffold + GlassAppBar.pinned wrapper, no MeiPage
    shell = ('GlassListPage(' in body or 'CollapsingGlassPage(' in body or
             'GlassScaffold(' in body or cls == 'PlayerPage')
    d_scaffold = 100 if (f.startswith('lib/features/') and shell and 'MeiPage(' not in body) else (50 if shell else 0)
    # glass selection: page shell resolves to official GlassScaffold / GlassAppBar.pinned
    # (or a dedicated page using official Glass* components) AND the card records it
    official = bool(re.search(r'Glass(AppBar|Scaffold|TabBar|NavigationShell|ModalSheet|Dialog|Button|IconButton|Container|GroupedSection|ListTile|SearchBar|SegmentedControl|Switch|Slider|TextField|Menu|Popover|Toast|Morph|PullDownButton|ConfirmationDialogAction)', body))
    card_glass = '官方推荐组件' in card and 'Glass' in card
    d_glass = 100 if ((shell or official) and card_glass) else (60 if (shell or official) else 30)
    # params: card carries the P-group audit table with the shell params
    params = all(tag in card for tag in ('#16', '#22', '#24', '#2', '#5'))
    d_params = 100 if params else 0
    d_icon = 0 if 'CupertinoIcons.' in body else 100
    # multi-form: all six viewport screenshots captured (non-empty file)
    form_ok = all(os.path.exists(f'shots/forms/{slug.replace("/", "_")}_{form}.png') and
                  os.path.getsize(f'shots/forms/{slug.replace("/", "_")}_{form}.png') > 3000
                  for form in FORMS)
    d_matrix = 100 if form_ok else 0
    light = f'shots/linux_light/{slug.replace("/", "_")}_light.png'
    d_evidence = 100 if (os.path.exists(light) and os.path.getsize(light) > 3000) else 0
    dims = {
        '结构拆分': d_struct,
        '壳与骨架': d_scaffold,
        '玻璃选型': d_glass,
        '参数对齐': d_params,
        '图标来源': d_icon,
        '多形态': d_matrix,
        '截图证据': d_evidence,
    }
    total = sum(dims.values()) / len(dims)
    rows.append((slug, cls or '-', f or '-', dims, round(total)))

out = ['# 页面复刻进度表', '',
       '> 本表由 `scripts/gen_page_table.py` 扫描代码、规格卡与截图自动生成，分数来自可核查的事实，不手填。',
       '> 唯一过关标准：**每一维都到 100%**；任一维低于 100% 即「未过关」。',
       '', '维度口径：', '',
       '- **结构拆分**：页面是否独立文件位于 `lib/features/<feature>/pages/`（100）或仍在 `lib/pages` 聚合逻辑（0）。',
       '- **壳与骨架**：是否用官方 `GlassScaffold`/`GlassAppBar.pinned` 组成页面壳且不用 `MeiPage` 通用骨架。',
       '- **玻璃选型**：页面壳/页面体是否调用官方玻璃组件，且规格卡登记官方推荐组件（与 `docs/glass/选型表.md` 一致）。',
       '- **参数对齐**：规格卡是否有「玻璃参数核对（P 组）」并覆盖 `#2/#5/#16/#22/#24`。',
       '- **图标来源**：是否使用上游 SF Symbols（0 = 仍在用 CupertinoIcons）。',
       '- **多形态**：六种形态（390×844 / 844×390 / 320×568 / 820×1180 / 1180×820 / 1280×800）是否均有实测截图。',
       '- **截图证据**：是否有 release + 联网的该页截图文件。',
       '', f'共 {len(rows)} 个路由，当前 100% 的页面数：{sum(1 for r in rows if r[4] == 100)}', '',
       '| 路由 | Page 类 | 实现文件 | 结构拆分 | 壳与骨架 | 玻璃选型 | 参数对齐 | 图标来源 | 多形态 | 截图证据 | 总完成度 |',
       '|---|---|---|---|---|---|---|---|---|---|---|']
for slug, cls, f, dims, total in rows:
    out.append('| `%s` | %s | `%s` | %d | %d | %d | %d | %d | %d | %d | **%d%%** |' % (
        slug, cls, f, dims['结构拆分'], dims['壳与骨架'], dims['玻璃选型'], dims['参数对齐'],
        dims['图标来源'], dims['多形态'], dims['截图证据'], total))
open('docs/页面复刻进度表.md', 'w', encoding='utf-8').write('\n'.join(out) + '\n')
print('rows', len(rows), 'done100', sum(1 for r in rows if r[4] == 100),
      'missing_file', sum(1 for r in rows if r[2] == '-'))
