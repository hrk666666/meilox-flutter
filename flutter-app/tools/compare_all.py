#!/usr/bin/env python3
"""Element-level side-by-side comparison: original MeiloX Android shots vs port.

Left = original (melox_android_repo 7 + meilox_2026-11-16 real-device 22).
Right = Flutter implementation (all_routes 68-route tour, unified reference song).

Every pair is resampled to a common height and tagged with the page type and
the comparison caveat (state/theme/song difference vs true mismatch), so the
report stays honest about what is and is not a real defect.
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
REF_ROOT = ROOT / "docs/ui_audit/reference_screenshots"
IMP = ROOT / "docs/ui_audit/impl_screenshots"
ALL_ROUTES = IMP / "all_routes"
DARK_TOP = IMP / "dark_top"
LYRICS = IMP / "lyrics"
OUT = IMP / "compare_all"
OUT.mkdir(parents=True, exist_ok=True)

REPO = REF_ROOT / "melox_android_repo"
DEV = REF_ROOT / "meilox_2026-11-16"
PHONE = DEV / "ui/phone"
PLAYER = DEV / "player"
PAD = DEV / "ui/pad"

# (key, ref_path, impl_candidates, caveat)
PAIRS = [
    # --- original repo 7 (classic baseline) ---
    ("01_home", REPO/"01-home.jpg", [DARK_TOP/"scene_home_plain_390x844.png", ALL_ROUTES/"home_390x844.png"], "dark theme vs ref dark"),
    ("02_library", REPO/"02-library.jpg", [DARK_TOP/"scene_library_plain_390x844.png", ALL_ROUTES/"library_390x844.png"], "old-entry ref vs current segmented code"),
    ("03_settings", REPO/"03-settings.jpg", [DARK_TOP/"scene_setting_plain_390x844.png", ALL_ROUTES/"setting_390x844.png"], "dark theme"),
    ("04_playlist", REPO/"04-playlist-detail.jpg", [DARK_TOP/"scene_playlist_plain_390x844.png", ALL_ROUTES/"playlist_390x844.png"], "different playlist artwork"),
    ("05_lyrics_portrait", REPO/"05-lyrics-portrait.jpg", [LYRICS/"scene_player_lyrics_mid_390x844.png"], "different song"),
    ("06_lyrics_landscape", REPO/"06-lyrics-landscape.jpg", [LYRICS/"scene_player_lyrics_mid_844x390.png"], "old ref vs current tablet split"),
    ("07_split_screen", REPO/"07-split-screen.jpg", [IMP/"tablet/scene_setting_plain_1180x820.png"], "Android system split vs app split"),
    # --- real-device player (5) ---
    ("P1_cover_player", PLAYER/"Screenshot_2026-11-16-12-17-40-602_com.neoruaa.meilox.jpg", [ALL_ROUTES/"player_390x844.png", DARK_TOP/"scene_player_plain_390x844.png"], "play vs paused cover scale"),
    ("P2_lyrics_menu", PLAYER/"Screenshot_2026-11-16-12-20-04-075_com.neoruaa.meilox.jpg", [ALL_ROUTES/"player_390x844.png"], "lyrics + source menu interaction"),
    ("P3_lyrics_en", PLAYER/"Screenshot_2026-11-16-12-20-48-527_com.neoruaa.meilox.jpg", [LYRICS/"scene_player_lyrics_mid_390x844.png"], "different song / translation"),
    ("P4_lyrics_panel", PLAYER/"Screenshot_2026-11-16-12-22-45-066_com.neoruaa.meilox.jpg", [LYRICS/"scene_player_lyrics_mid_390x844.png"], "lyrics panel interaction"),
    ("P5_lyrics_volume", PLAYER/"Screenshot_2026-11-16-12-25-00-174_com.neoruaa.meilox.jpg", [LYRICS/"scene_player_lyrics_mid_390x844.png"], "system volume popup (desktop N/A)"),
    # --- real-device phone (12) ---
    ("M1_home_light", PHONE/"Screenshot_2026-11-16-11-52-19-696_com.neoruaa.meilox.jpg", [ALL_ROUTES/"home_390x844.png"], "light vs dark theme"),
    ("M2_home_scroll", PHONE/"Screenshot_2026-11-16-11-53-11-793_com.neoruaa.meilox.jpg", [IMP/"dark/scene_scroll_half_home_390x844.png"], "light vs dark theme"),
    ("M3_library", PHONE/"Screenshot_2026-11-16-11-55-37-127_com.neoruaa.meilox.jpg", [ALL_ROUTES/"library_390x844.png"], "theme"),
    ("M4_song_detail", PHONE/"Screenshot_2026-11-16-12-00-51-927_com.neoruaa.meilox.jpg", [ALL_ROUTES/"playlist_390x844.png"], "different artwork"),
    ("M5_find_source_menu", PHONE/"Screenshot_2026-11-16-12-02-20-868_com.neoruaa.meilox.jpg", [ALL_ROUTES/"find_music_390x844.png"], "light theme + source menu"),
    ("M6_comments", PHONE/"Screenshot_2026-11-16-12-04-02-421_com.neoruaa.meilox.jpg", [ALL_ROUTES/"comment_390x844.png"], "theme"),
    ("M7_share_sheet", PHONE/"Screenshot_2026-11-16-12-07-37-859_com.neoruaa.meilox.jpg", [ALL_ROUTES/"artist_390x844.png"], "share sheet interaction"),
    ("M8_listening_stats_info", PHONE/"Screenshot_2026-11-16-12-09-58-456_com.neoruaa.meilox.jpg", [ALL_ROUTES/"account_listening_stats_390x844.png"], "info dialog interaction"),
    ("M9_listening_stats", PHONE/"Screenshot_2026-11-16-12-11-54-815_com.neoruaa.meilox.jpg", [ALL_ROUTES/"account_listening_stats_390x844.png"], "theme"),
    ("M10_settings", PHONE/"Screenshot_2026-11-16-12-13-27-264_com.neoruaa.meilox.jpg", [ALL_ROUTES/"setting_390x844.png"], "theme"),
    ("M11_playlist", PHONE/"Screenshot_2026-11-16-12-13-58-153_com.neoruaa.meilox.jpg", [ALL_ROUTES/"playlist_390x844.png"], "different artwork"),
    ("M12_settings2", PHONE/"Screenshot_2026-11-16-12-16-08-010_com.neoruaa.meilox.jpg", [ALL_ROUTES/"setting_390x844.png"], "theme"),
    # --- real-device pad (5) ---
    ("T1_pad", PAD/"Screenshot_2026-11-16-13-35-15-01_b4ebea482d4eb8966c92221d11addacb.jpg", [IMP/"tablet/scene_home_plain_1180x820.png"], "pad split"),
    ("T2_pad", PAD/"Screenshot_2026-11-16-13-36-58-88_b4ebea482d4eb8966c92221d11addacb.jpg", [IMP/"tablet/scene_setting_plain_1180x820.png"], "pad split"),
    ("T3_pad", PAD/"Screenshot_2026-11-16-13-37-33-42_b4ebea482d4eb8966c92221d11addacb.jpg", [IMP/"tablet/scene_player_plain_1180x820.png"], "pad player"),
    ("T4_pad", PAD/"Screenshot_2026-11-16-13-42-08-96_b4ebea482d4eb8966c92221d11addacb.jpg", [IMP/"tablet/scene_player_lyrics_mid_1180x820.png"], "pad lyrics"),
    ("T5_pad", PAD/"Screenshot_2026-11-16-13-45-46-10_b4ebea482d4eb8966c92221d11addacb.jpg", [IMP/"tablet/scene_home_plain_1180x820.png"], "pad split"),
]

H = 760
GAP = 16
LABEL_H = 30

made = 0
for key, ref_path, impl_cands, caveat in PAIRS:
    if not ref_path.exists():
        print("skip(no ref)", key); continue
    impl_path = next((p for p in impl_cands if Path(p).exists()), None)
    if impl_path is None:
        print("skip(no impl)", key); continue
    ref = Image.open(ref_path).convert("RGB")
    imp = Image.open(impl_path).convert("RGB")
    ref = ref.resize((round(ref.width * H / ref.height), H), Image.LANCZOS)
    imp = imp.resize((round(imp.width * H / imp.height), H), Image.LANCZOS)
    canvas = Image.new("RGB", (ref.width + imp.width + GAP, H + LABEL_H), (14, 14, 18))
    canvas.paste(ref, (0, LABEL_H))
    canvas.paste(imp, (ref.width + GAP, LABEL_H))
    d = ImageDraw.Draw(canvas)
    d.text((8, 8), f"ORIGINAL  {key}", fill=(255, 255, 255))
    d.text((ref.width + GAP + 8, 8), f"IMPL  [{caveat}]", fill=(255, 180, 190))
    canvas.save(OUT / f"cmp_{key}.png")
    made += 1
print("wrote", made, "comparison images to", OUT)
