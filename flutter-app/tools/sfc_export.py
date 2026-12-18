#!/usr/bin/env python3
"""Export upstream SF Compose symbol slices (.sfc) to SVG assets.

Source: MeiloX glasmio-icons assets/glasmio/sfcompose/*.sfc
  - index.sfc : GSFC1 gzip text index "path\tshard\toffset\tlength"
  - N.sfc     : gzip JSON stream (concatenated symbol objects)
  - names.sfc : gzip "alias\tcanonical" per line
Output: assets/icons/sf/<canonical>.svg + assets/icons/sf/manifest.json
"""
import gzip, json, os, re, sys

SRC = '/root/.codebuddy/artifact/2f8a7d30-9c21-4f0b-1d94-fae8f6a24000/MeiloX/.gradle/glasmio-player-menu/source/glasmio-icons/build/intermediates/assets/release/mergeReleaseAssets/glasmio/sfcompose'
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'icons', 'sf')
OUT = os.path.abspath(OUT)

def load_symbols():
    dec = json.JSONDecoder()
    syms = {}
    for shard in range(8):
        p = os.path.join(SRC, f'{shard}.sfc')
        if not os.path.exists(p):
            break
        text = gzip.decompress(open(p, 'rb').read()).decode('utf-8')
        i, n = 0, len(text)
        while i < n:
            while i < n and text[i] not in '{':
                i += 1
            if i >= n:
                break
            try:
                obj, end = dec.raw_decode(text, i)
            except Exception as e:
                print('parse fail shard', shard, 'at', i, e, file=sys.stderr)
                break
            if isinstance(obj, dict) and 'name' in obj and 'outlineMasters' in obj:
                syms[obj['name']] = obj
            i = end
    return syms

def load_aliases():
    raw = gzip.decompress(open(os.path.join(SRC, 'names.sfc'), 'rb').read()).decode('utf-8')
    aliases = {}
    names = []
    for line in raw.splitlines():
        if '\t' in line:
            a, c = line.split('\t', 1)
            aliases[a.strip()] = c.strip()
        elif line.strip():
            names.append(line.strip())
    return aliases, names

def path_d(master, flip_y, upm):
    parts = []
    for contour in master:
        pts = contour['points']
        verbs = contour['verbs']
        idx = 0
        def take():
            nonlocal idx
            x, y = pts[idx * 2], pts[idx * 2 + 1]
            idx += 1
            return x, (upm - y) if flip_y else y
        for v in verbs:
            if v == 'M':
                x, y = take(); parts.append(f'M{x:.2f} {y:.2f}')
            elif v == 'L':
                x, y = take(); parts.append(f'L{x:.2f} {y:.2f}')
            elif v == 'C':
                a = take(); b = take(); c = take()
                parts.append(f'C{a[0]:.2f} {a[1]:.2f} {b[0]:.2f} {b[1]:.2f} {c[0]:.2f} {c[1]:.2f}')
            elif v in ('Z', 'z'):
                parts.append('Z')
            else:
                raise ValueError('verb ' + v)
    return ' '.join(parts)

def export():
    os.makedirs(OUT, exist_ok=True)
    syms = load_symbols()
    aliases, names = load_aliases()
    print('symbols parsed:', len(syms), 'names:', len(names), 'aliases:', len(aliases))
    manifest = {}
    written = 0
    for name, obj in sorted(syms.items()):
        masters = obj.get('outlineMasters') or []
        if not masters:
            continue
        upm = obj.get('upm', 2048)
        # 3 masters = light / regular / bold weight glyphs; take regular (middle).
        master = masters[min(1, len(masters) - 1)]
        if not master:
            master = masters[0]
        # CoreGlyphs outlines are y-up font units; SVG is y-down.
        flip = True
        us = master[0]['points']
        if not us:
            continue
        d = path_d(master, flip, upm)
        # tight bbox from all points
        xs = []; ys = []
        for c in master:
            xs += c['points'][0::2]; ys += [(upm - v) for v in c['points'][1::2]]
        minx, maxx = min(xs), max(xs)
        miny, maxy = min(ys), max(ys)
        # CoreGlyphs outline points are already y-down (top = small y).
        w, h = maxx - minx, maxy - miny
        # Keep every glyph at its native 1:1 font scale (upm square) and only
        # centre its bounding box, the way SF Symbols lays glyphs out. Tight
        # cropping per symbol made wide glyphs (ellipsis) render hugely and
        # small glyphs overflow their optical box.
        box = float(upm)
        tx = (box - w) / 2 - minx
        ty = (box - h) / 2 - miny
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {box:.0f} {box:.0f}" '
               f'width="{box:.0f}" height="{box:.0f}">'
               f'<g transform="translate({tx:.2f} {ty:.2f})">'
               f'<path fill="#000" fill-rule="nonzero" d="{d}"/></g></svg>\n')
        fn = f'{name}.svg'
        with open(os.path.join(OUT, fn), 'w', encoding='utf-8') as f:
            f.write(svg)
        manifest[name] = {
            'file': fn,
            'upm': upm,
            'viewBox': [0, 0, box, box],
            'bbox': [round(minx, 2), round(miny, 2), round(w, 2), round(h, 2)],
        }
        written += 1
    meta = {
        'source': 'MeiloX glasmio-icons assets/glasmio/sfcompose/*.sfc (index.sfc/names.sfc)',
        'generator': 'tools/sfc_export.py',
        'note': 'Canonical CoreGlyphs outlines exported to SVG; regular weight master (outlineMasters[1]).',
        'count': written,
        'aliases': aliases,
        'symbols': manifest,
    }
    with open(os.path.join(OUT, 'manifest.json'), 'w', encoding='utf-8') as f:
        json.dump(meta, f, ensure_ascii=False, indent=1)
    print('exported svg:', written)

if __name__ == '__main__':
    export()
