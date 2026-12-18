// Screenshot one page.
// Usage: node scripts/shot.mjs <url> <out.png> [wait:ms] [scroll:px] [w:px] [h:px]
import puppeteer from 'puppeteer-core';
import { mkdirSync } from 'node:fs';
import { dirname } from 'node:path';

const [url, out, ...opts] = process.argv.slice(2);
const o = Object.fromEntries(
  opts.map((s) => {
    const [k, v] = s.split(':');
    return [k, v];
  }),
);
const width = Number(o.w || 390);
const height = Number(o.h || 844);
const wait = Number(o.wait || 1200);

mkdirSync(dirname(out), { recursive: true });

const browser = await puppeteer.launch({
  executablePath: '/usr/bin/google-chrome',
  headless: true,
  args: [
    '--no-sandbox',
    '--disable-dev-shm-usage',
    '--enable-unsafe-swiftshader',
    '--hide-scrollbars',
  ],
  defaultViewport: { width, height, deviceScaleFactor: 2 },
});
const page = await browser.newPage();
await page.goto(url, { waitUntil: 'load', timeout: 60000 });
await new Promise((r) => setTimeout(r, wait));
if (o.scroll) {
  await page.mouse.move(width / 2, height / 2);
  await page.mouse.wheel({ deltaY: Number(o.scroll) });
  await new Promise((r) => setTimeout(r, 600));
}
await page.screenshot({ path: out });
await browser.close();
console.log('saved', out);
