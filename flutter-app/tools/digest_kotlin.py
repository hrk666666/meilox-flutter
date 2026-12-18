#!/usr/bin/env python3
"""Turn a Kotlin Compose screen into a compact, readable digest.

Usage: python3 tools/digest_kotlin.py <file.kt> [--max-lines N]

Resolves `stringResource(R.string.x)` to the zh-CN string and keeps the
lines that describe layout, text, controls and state, so a screen's real
structure can be read without the boilerplate.
"""
import re
import sys
import os

BASE = "/root/.codebuddy/artifact/2f8a7d30-9c21-4f0b-1d96-d2d6ebe1b000/meilox-src"
STRINGS = os.path.join(BASE, "app/src/main/res/values-zh/strings.xml")

def load_strings():
    txt = open(STRINGS, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'<string name="([^"]+)"[^>]*>(.*?)</string>', txt, re.S):
        name, val = m.group(1), m.group(2)
        val = re.sub(r"\\'", "'", val)
        val = re.sub(r"<[^>]+>", "", val)
        out[name] = val.strip()
    return out

S = load_strings()

def resolve_strings(line: str) -> str:
    def repl(m):
        key = m.group(1)
        return '"%s"' % S.get(key, key)
    line = re.sub(r'stringResource\(\s*R\.string\.(\w+)\s*\)', repl, line)
    line = re.sub(r'R\.string\.(\w+)', lambda m: '"%s"' % S.get(m.group(1), m.group(1)), line)
    return line

KEEP = re.compile(
    r'''(
    stringResource|Text\(|Glasmio[A-Z]\w*\(|Glassy\w*\(|Glass\w+\(|MeiloX\w*\(|
    Button\(|IconButton|Icon\(|Toggle|Switch|Slider|Segmented|Segment|Slider|
    LazyColumn|LazyRow|LazyVerticalGrid|LazyHorizontalGrid|Column\(|Row\(|Box\(|
    items\(|item\s*\{|itemsIndexed|clickable|onClick|onLongClick|onValueChange|
    remember\w*State|mutableStateOf|LaunchedEffect|collectAsState|viewModel|
    nav\.navigate|navigate\(|popBackStack|if\s*\(|when\s*\(|else\s*->|->\s*\{|
    \.padding|\.size\(|\.width\(|\.height\(|\.fillMax|Arrangement|Alignment|
    Surface|Card|DropdownMenu|AlertDialog|ModalBottomSheet|Dialog|TabRow|
    Divider|HorizontalDivider|Spacer|Image\(|AsyncImage|painterResource|
    Icons?\.|SfSymbol\.|SfIcon|Color\(|Brush|RoundedCornerShape|clip\(|
    Weight|TextStyle|fontSize|fontWeight|contentDescription|placeholder
    )''', re.X)

FUNC = re.compile(r'^(@Composable\s+)?(private |internal |public )?fun\s+(\w+)\s*\(|^(private |internal )?(data )?class (\w+)|^(private |internal )?(enum class|object) (\w+)')

def main():
    path = sys.argv[1]
    max_lines = 400
    if "--max-lines" in sys.argv:
        max_lines = int(sys.argv[sys.argv.index("--max-lines") + 1])
    if not os.path.isabs(path):
        path = os.path.join(BASE, "app/src/main/java/com/ljyh/mei/ui/screen", path)
    src = open(path, encoding="utf-8").read().splitlines()
    out = []
    depth = 0
    for i, raw in enumerate(src, 1):
        line = raw.strip()
        if not line or line.startswith("//") or line.startswith("*") or line.startswith("/*") or line.startswith("import ") or line.startswith("package "):
            continue
        line = resolve_strings(line)
        if FUNC.match(line):
            out.append(f"── L{i}: {line}")
            continue
        if KEEP.search(line):
            # drop long chains that are only modifiers
            if len(line) > 220:
                line = line[:220] + "…"
            out.append(f"{i}: {line}")
        if len(out) >= max_lines:
            out.append("… (truncated)")
            break
    print("\n".join(out))

if __name__ == "__main__":
    main()
