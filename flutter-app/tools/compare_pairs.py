#!/usr/bin/env python3
"""Side-by-side original MeiloX Android vs port screenshots.

Reference: `reference_screenshots/melox_android_repo/` (the original repo's
own screenshots: 01-home, 02-library, 03-settings, 04-playlist-detail,
05-lyrics-portrait, 06-lyrics-landscape, 07-split-screen).
Implementation: dark_top/ (390x844 dark), tablet/ (multi-form) captures.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
REF = ROOT / 'docs/ui_audit/reference_screenshots/melox_android_repo'
IMP = ROOT / 'docs/ui_audit/impl_screenshots'
OUT = IMP / 'compare'
OUT.mkdir(parents=True, exist_ok=True)

PAIRS = [
    ('home', '01-home.jpg', 'dark_top/scene_home_plain_390x844.png'),
    ('library', '02-library.jpg', 'dark_top/scene_library_plain_390x844.png'),
    ('settings', '03-settings.jpg', 'dark_top/scene_setting_plain_390x844.png'),
    ('playlist', '04-playlist-detail.jpg', 'dark_top/scene_playlist_plain_390x844.png'),
    ('lyrics_portrait', '05-lyrics-portrait.jpg', 'lyrics/scene_player_lyrics_mid_390x844.png'),
    ('lyrics_landscape', '06-lyrics-landscape.jpg', 'lyrics/scene_player_lyrics_mid_844x390.png'),
    ('split_screen', '07-split-screen.jpg', 'tablet/scene_setting_plain_1180x820.png'),
]

for name, ref_name, imp_name in PAIRS:
    ref_path, imp_path = REF / ref_name, IMP / imp_name
    if not ref_path.exists() or not imp_path.exists():
        print('skip', name, ref_path.exists(), imp_path.exists())
        continue
    ref = Image.open(ref_path).convert('RGB')
    imp = Image.open(imp_path).convert('RGB')
    # Tall phone references are matched by height 844; wide references
    # (06/07) are matched by width 844 so the landscape layout stays legible.
    if ref.width > ref.height:
        W = 844
        ref = ref.resize((W, round(ref.height * W / ref.width)), Image.LANCZOS)
        imp = imp.resize((round(imp.width * 390 / imp.height), 390), Image.LANCZOS)
        H = max(ref.height, imp.height)
    else:
        H = 844
        ref = ref.resize((round(ref.width * H / ref.height), H), Image.LANCZOS)
        imp = imp.resize((round(imp.width * H / imp.height), H), Image.LANCZOS)
        W = ref.width
    gap = 12
    canvas = Image.new('RGB', (ref.width + imp.width + gap, H), (12, 12, 14))
    canvas.paste(ref, (0, 0))
    canvas.paste(imp, (ref.width + gap, 0))
    canvas.save(OUT / f'compare_{name}_ref_vs_impl.png')
    print('wrote', name, canvas.size)
