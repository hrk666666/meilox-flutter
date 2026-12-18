#!/usr/bin/env python3
"""Build a contact sheet from a directory of screenshots.

Usage: python3 tools/contact_sheet.py <dir> <out.png> [cols] [cellW] [cellH]
"""
from __future__ import annotations

import math
import os
import sys

from PIL import Image


def main() -> None:
    src_dir, out_path = sys.argv[1], sys.argv[2]
    cols = int(sys.argv[3]) if len(sys.argv) > 3 else 8
    cell_w = int(sys.argv[4]) if len(sys.argv) > 4 else 120
    cell_h = int(sys.argv[5]) if len(sys.argv) > 5 else 260

    files = sorted(f for f in os.listdir(src_dir) if f.endswith(".png"))
    if not files:
        print(f"no images in {src_dir}", file=sys.stderr)
        raise SystemExit(1)

    rows = math.ceil(len(files) / cols)
    sheet = Image.new("RGB", (cols * cell_w, rows * cell_h), (32, 32, 32))

    for index, name in enumerate(files):
        image = Image.open(os.path.join(src_dir, name)).convert("RGB")
        image.thumbnail((cell_w, cell_h))
        x = (index % cols) * cell_w + (cell_w - image.width) // 2
        y = (index // cols) * cell_h + (cell_h - image.height) // 2
        sheet.paste(image, (x, y))

    sheet.save(out_path)
    print(f"{len(files)} images -> {out_path}")
    for index, name in enumerate(files):
        print(f"{index}:{name[:-4]}")


if __name__ == "__main__":
    main()
