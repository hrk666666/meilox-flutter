// Builds a contact sheet from a directory of screenshots.
// Usage: node scripts/contact_sheet.mjs <dir> <out.png> [cols] [cellW] [cellH]
import { readdirSync, existsSync } from 'node:fs';
import { execFileSync } from 'node:child_process';

const [dir, out, colsRaw, wRaw, hRaw] = process.argv.slice(2);
const cols = Number(colsRaw || 6);
const cw = Number(wRaw || 150);
const ch = Number(hRaw || 325);

const files = readdirSync(dir).filter((f) => f.endsWith('.png')).sort();
if (!files.length) {
  console.error('no images in', dir);
  process.exit(1);
}

// Tile them with ffmpeg: scale each to the cell size, pad, then tile.
const tmp = [];
for (const f of files) {
  const scaled = `/tmp/cs_${f}`;
  execFileSync('ffmpeg', [
    '-y', '-i', `${dir}/${f}`,
    '-vf', `scale=${cw}:${ch}:force_original_aspect_ratio=decrease,pad=${cw}:${ch}:(ow-iw)/2:(oh-ih)/2:color=0x202020`,
    '-frames:v', '1', '-update', '1', scaled,
  ], { stdio: 'ignore' });
  tmp.push(scaled);
}

const rows = Math.ceil(files.length / cols);
const args = ['-y'];
for (const t of tmp) args.push('-i', t);
args.push(
  '-filter_complex',
  `${tmp.map((_, i) => `[${i}:v]`).join('')}xstack=inputs=${tmp.length}:layout=${layout(cols, rows, cw, ch)}`,
  '-frames:v', '1', '-update', '1', out,
);
execFileSync('ffmpeg', args, { stdio: 'ignore' });

console.log(`${files.length} images -> ${out}`);
console.log(files.map((f, i) => `${i}:${f.replace('.png', '')}`).join(' | '));

function layout(n, rows, w, h) {
  const parts = [];
  for (let i = 0; i < n; i++) {
    const x = (i % cols) * w;
    const y = Math.floor(i / cols) * h;
    parts.push(`${x}_${y}`);
  }
  return parts.join('|');
}
