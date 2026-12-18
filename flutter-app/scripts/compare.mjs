// Compares the port's screenshots against the original's.
// Usage: node scripts/compare.mjs <refsDir> <shotsDir> <outDir> [pairs.json]
import puppeteer from 'puppeteer-core';
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
import { execFileSync } from 'node:child_process';

const [refsDir, shotsDir, outDir] = process.argv.slice(2);
mkdirSync(outDir, { recursive: true });

// The original's screenshots, keyed by the port's page they correspond to.
// The original's phone screenshots, in the order they appear in the
// repository's `screenshot/2026-11-16/ui/phone/` folder. The page each one
// shows was identified by reading the contact sheet, not by guessing from
// the file name.
// The original's screenshots, mapped to the port's pages by reading the
// contact sheets — not by guessing from the file names.
//
// `2026-11-16/ui/phone/` — twelve phone screens.
const PHONE_DIR = '2026-11-16/ui/phone';
const AUG_DIR = '2026-08-22';

// The page each original screenshot shows was read off its title strip —
// a strip of every candidate is tiled and inspected, so the mapping is
// confirmed by the page's own title rather than by the file name.
//
// PHONE (2026-11-16/ui/phone)
//   11-52-19-696  (no title — a sheet over the home feed)
//   11-53-11-793  (no title)
//   11-55-37-127  首页
//   12-00-51-927  artist detail
//   12-02-20-868  (no title)
//   12-04-02-421  搜索
//   12-07-37-859  本地音乐 (with a menu)
//   12-09-58-456  account page
//   12-11-54-815  playlist detail
//   12-13-27-264  playlist detail (v2)
//   12-13-58-153  音源管理
//   12-16-08-010  外观
//
// LIGHT (2026-08-22)
//   09-47-44-801  album detail
//   10-05-43-651  (no title)
//   10-06-04-617  (no title)
//   10-06-44-461  设置 (通用 / 设置 segmented)
//   10-13-55-779  album detail (v2)
//   10-14-22-986  (no title)
//   10-31-11-383  排行榜
//   10-33-30-925  首页
//
// The original's 媒体库 screen has no screenshot in the repository, so that
// page is compared against the source instead.
const PHONE = {
  home: '11-55-37-127',
  artist: '12-00-51-927',
  search: '12-04-02-421',
  local_music: '12-07-37-859',
  account_home: '12-09-58-456',
  playlist: '12-11-54-815',
  'setting/sources': '12-13-58-153',
  'setting/appearance': '12-16-08-010',
};
const AUG_LIGHT = {
  album: 'light_Screenshot_2026-08-22-09-47-44-801',
  setting: 'light_Screenshot_2026-08-22-10-06-44-461',
  everydy: 'light_Screenshot_2026-08-22-10-31-11-383',
  home: 'light_Screenshot_2026-08-22-10-33-30-925',
};
const AUG_PLAYER = 'player_Screenshot_2026-08-22-10-11-20-597';

const PAIRS = [];
for (const [page, stamp] of Object.entries(PHONE)) {
  PAIRS.push([page, `${PHONE_DIR}/Screenshot_2026-11-16-${stamp}_com.neoruaa.meilox.jpg`, 'light']);
}
for (const [page, name] of Object.entries(AUG_LIGHT)) {
  PAIRS.push([page, `${AUG_DIR}/${name}_com.neoruaa.meilox.jpg`, 'light']);
}
PAIRS.push(['player', `${AUG_DIR}/${AUG_PLAYER}_com.neoruaa.meilox.jpg`, 'light']);

const browser = await puppeteer.launch({
  executablePath: '/usr/bin/google-chrome',
  headless: true,
  args: ['--no-sandbox', '--disable-dev-shm-usage'],
});
const page = await browser.newPage();

const results = [];
for (const [name, refRel, theme] of PAIRS) {
  const refPath = `${refsDir}/${refRel}`;
  // The desktop screenshots are named `<route>_light.png` / `<route>_dark.png`.
  const file = name.replace(/\//g, '_');
  const shotPath = theme === 'dark'
    ? `${shotsDir}/${file}_dark.png`
    : `${shotsDir}/${file}_light.png`;
  if (!existsSync(refPath) || !existsSync(shotPath)) continue;

  // Scale the reference to the port's width so the comparison is fair.
  const scaled = `/tmp/cmp_ref_${name}_${theme}.png`;
  try {
    execFileSync('ffmpeg', [
      '-y', '-i', refPath,
      '-vf', 'scale=390:844',
      '-frames:v', '1', '-update', '1',
      scaled,
    ], { stdio: 'ignore' });
  } catch {
    continue;
  }

  // The desktop screenshots are already 390x844; they are re-encoded so both
  // sides of the SSIM filter have the same pixel format.
  const shotScaled = `/tmp/cmp_shot_${name}_${theme}.png`;
  execFileSync('ffmpeg', [
    '-y', '-i', shotPath,
    '-vf', 'scale=390:844',
    '-frames:v', '1', '-update', '1',
    shotScaled,
  ], { stdio: 'ignore' });

  const res = execFileSync('bash', [
    '-c',
    `ffmpeg -i "${scaled}" -i "${shotScaled}" -lavfi "[0:v]format=yuv420p[a];[1:v]format=yuv420p[b];[a][b]ssim" -f null - 2>&1 | grep -o 'All:[0-9.]*' | head -1`,
  ]).toString().trim();
  const m = /All:([0-9.]+)/.exec(res);
  const ssim = m ? Number(m[1]) : null;

  // A side-by-side sheet for human review.
  const sheet = `${outDir}/cmp_${name}_${theme}.png`;
  try {
    execFileSync('ffmpeg', [
      '-y', '-i', scaled, '-i', shotPath,
      '-filter_complex', '[0:v]scale=390:844[a];[1:v]scale=390:844[b];[a][b]hstack=inputs=2',
      '-frames:v', '1', '-update', '1',
      sheet,
    ], { stdio: 'ignore' });
  } catch {}

  results.push({ name: `${name} (${theme})`, ssim });
}
await browser.close();

results.sort((a, b) => (b.ssim ?? 0) - (a.ssim ?? 0));
writeFileSync(`${outDir}/UI对比报告.md`, report(results));
console.log(results.map((r) => `${r.name}\t${r.ssim ?? 'n/a'}`).join('\n'));

function report(rows) {
  const lines = [
    '# UI 对比报告',
    '',
    '左侧为原版截图，右侧为移植版截图。SSIM 由 ffmpeg 计算。',
    '',
    '| 页面 | SSIM | 对比图 |',
    '|---|---|---|',
  ];
  for (const r of rows) {
    lines.push(
      `| ${r.name} | ${r.ssim?.toFixed(3) ?? 'n/a'} | |`,
    );
  }
  return lines.join('\n') + '\n';
}
