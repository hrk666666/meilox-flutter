#!/usr/bin/env python3
"""Pixel-level comparison of player screenshots against the original MeiloX captures."""
from pathlib import Path
import json
import cv2
import numpy as np
from skimage.metrics import structural_similarity as ssim

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'docs/ui_audit/player_pixel_diff'
PAIRS = [
    ('phone', ROOT.parent / 'yeyu-glass-migration/参照图/melox-screenshots/iphone_4.png', Path('/tmp/tour_cmp/player_390x844.png')),
    ('tablet', ROOT.parent / 'yeyu-glass-migration/参照图/melox-screenshots/ipad_player.png', Path('/tmp/tour_cmp/player_1180x820.png')),
]
OUT.mkdir(parents=True, exist_ok=True)
report = {'pairs': [], 'note': 'Different songs/artwork/lyrics than the original capture; pixel errors measure visual divergence, not content identity.'}
for name, ref_path, shot_path in PAIRS:
    ref = cv2.imread(str(ref_path))
    shot = cv2.imread(str(shot_path))
    if ref is None or shot is None:
        raise SystemExit(f'missing image: {ref_path} or {shot_path}')
    h, w = ref.shape[:2]
    resized = cv2.resize(shot, (w, h), interpolation=cv2.INTER_LANCZOS4)
    gray_ref = cv2.cvtColor(ref, cv2.COLOR_BGR2GRAY)
    gray_shot = cv2.cvtColor(resized, cv2.COLOR_BGR2GRAY)
    diff = cv2.absdiff(ref, resized)
    mae = float(diff.mean())
    rmse = float(np.sqrt(np.square(diff.astype(np.float32)).mean()))
    psnr = float(cv2.PSNR(ref, resized))
    ssim_gray = float(ssim(gray_ref, gray_shot, data_range=255))
    ssim_color = float(ssim(ref, resized, channel_axis=2, data_range=255))
    edges_ref = cv2.Canny(gray_ref, 70, 160)
    edges_shot = cv2.Canny(gray_shot, 70, 160)
    edge_iou = float((edges_ref & edges_shot).sum() / max(1, (edges_ref | edges_shot).sum()))
    heat = cv2.applyColorMap(cv2.convertScaleAbs(diff, alpha=2.2), cv2.COLORMAP_JET)
    blend = cv2.addWeighted(ref, 0.5, resized, 0.5, 0)
    side = np.concatenate([ref, resized], axis=1)
    cv2.imwrite(str(OUT / f'{name}_diff_heat.png'), heat)
    cv2.imwrite(str(OUT / f'{name}_overlay.png'), blend)
    cv2.imwrite(str(OUT / f'{name}_side_by_side.png'), side)
    # Luminance statistics
    report['pairs'].append({
        'name': name,
        'reference': str(ref_path), 'reference_size': [w, h],
        'screenshot': str(shot_path), 'screenshot_original_size': list(cv2.imread(str(shot_path)).shape[1::-1]),
        'mae_0_255': round(mae, 2), 'rmse_0_255': round(rmse, 2), 'psnr_db': round(psnr, 2),
        'ssim_gray': round(ssim_gray, 4), 'ssim_color': round(ssim_color, 4),
        'edge_iou': round(edge_iou, 4),
        'mean_luma_reference': round(float(gray_ref.mean()), 2),
        'mean_luma_screenshot': round(float(gray_shot.mean()), 2),
    })
(OUT / 'report.json').write_text(json.dumps(report, ensure_ascii=False, indent=2))
print(json.dumps(report, ensure_ascii=False, indent=2))
