// Screenshot with an explicit device pixel ratio of 1 so CSS px == dp.
import puppeteer from 'puppeteer-core';
const [url, out, w, h, dsf] = process.argv.slice(2);
const browser = await puppeteer.launch({
  executablePath: '/usr/bin/google-chrome',
  headless: true,
  args: ['--no-sandbox','--disable-dev-shm-usage','--enable-unsafe-swiftshader','--hide-scrollbars'],
  defaultViewport: { width: Number(w), height: Number(h), deviceScaleFactor: Number(dsf || 1) },
});
const page = await browser.newPage();
await page.goto(url, { waitUntil: 'load', timeout: 60000 });
await new Promise(r => setTimeout(r, 1800));
await page.screenshot({ path: out });
await browser.close();
console.log('saved', out);
