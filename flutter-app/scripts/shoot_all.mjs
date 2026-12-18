// Captures every route in lib/routes.dart.
// Usage: node scripts/shoot_all.mjs <baseUrl> <outDir> [theme] [w] [h] [dsf]
import puppeteer from 'puppeteer-core';
import { readFileSync, mkdirSync } from 'node:fs';

const [baseUrl, outDir, theme = '', w = '390', h = '844', dsf = '2'] =
  process.argv.slice(2);
mkdirSync(outDir, { recursive: true });

const routes = [
  ...readFileSync('lib/routes.dart', 'utf8').matchAll(
    /AppRoute\(\s*'([^']+)'/g,
  ),
].map((m) => m[1]);

const browser = await puppeteer.launch({
  executablePath: '/usr/bin/google-chrome',
  headless: true,
  args: [
    '--no-sandbox',
    '--disable-dev-shm-usage',
    '--enable-unsafe-swiftshader',
    '--hide-scrollbars',
  ],
  defaultViewport: {
    width: Number(w),
    height: Number(h),
    deviceScaleFactor: Number(dsf),
  },
});

let ok = 0;
for (const r of routes) {
  const page = await browser.newPage();
  try {
    const themeParam = theme ? `&${theme}=1` : '';
    await page.goto(
      `${baseUrl}/?route=${encodeURIComponent(r)}${themeParam}`,
      { waitUntil: 'load', timeout: 45000 },
    );
    await new Promise((res) => setTimeout(res, 1100));
    const name = r.replace(/[^\w.-]+/g, '_');
    await page.screenshot({ path: `${outDir}/${name}.png` });
    ok++;
  } catch (e) {
    console.error('FAIL', r, e.message);
  }
  await page.close();
}
await browser.close();
console.log(`captured ${ok}/${routes.length}`);
