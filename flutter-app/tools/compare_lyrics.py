#!/usr/bin/env python3
"""Build side-by-side reference vs implementation lyric screenshots.

Usage: python3 tools/compare_lyrics.py [reference.jpg] [impl.png] [out.png]
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
REF_DEFAULT = (
    ROOT
    / "docs/ui_audit/reference_screenshots/meilox_2026-11-16/player/"
    "Screenshot_2026-11-16-12-20-04-075_com.neoruaa.meilox.jpg"
)
IMPL_DEFAULT = ROOT / "docs/ui_audit/impl_screenshots/lyrics/scene_player_lyrics_mid_390x844.png"
OUT_DEFAULT = ROOT / "docs/ui_audit/impl_screenshots/lyrics/compare_reference_vs_impl_390x844.png"


def load(path: Path, height: int) -> Image.Image:
    im = Image.open(path).convert("RGB")
    width = round(im.width * height / im.height)
    return im.resize((width, height), Image.LANCZOS)


def main() -> None:
    ref_path = Path(sys.argv[1]) if len(sys.argv) > 1 else REF_DEFAULT
    impl_path = Path(sys.argv[2]) if len(sys.argv) > 2 else IMPL_DEFAULT
    out_path = Path(sys.argv[3]) if len(sys.argv) > 3 else OUT_DEFAULT
    height = 844
    ref = load(ref_path, height)
    impl = load(impl_path, height)
    gap = 16
    canvas = Image.new("RGB", (ref.width + gap + impl.width, height), (0, 0, 0))
    canvas.paste(ref, (0, 0))
    canvas.paste(impl, (ref.width + gap, 0))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out_path)
    print(out_path)


if __name__ == "__main__":
    main()
