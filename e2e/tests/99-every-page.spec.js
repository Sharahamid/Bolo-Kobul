// Visits every page reachable by links - as a visitor, a member (computer and phone/app
// size) and an admin - and reports any page that errors, any JavaScript error, broken
// images and missing files. Writes e2e/test-results/every-page-report.json and fails
// only on server errors (500s), so the full list is always produced.
const fs = require('fs');
const path = require('path');
const { test, expect, devices } = require('@playwright/test');
const { seed, login } = require('../support/helpers');

const MAX_PAGES = 450;
const PER_PATTERN = 3; // e.g. at most 3 different profile pages
const SKIP = [
  /sign_out|logout/i, /\/cable/, /\/rails\/active_storage/, /\/uploads\//, /\.(pdf|csv|xlsx?|docx?|zip|png|jpe?g|gif|webp|svg|mp4)(\?|$)/i,
  /\/users\/auth\//, /\/export(\?|\/|$)/, /\.json(\?|$)/, /\/delete/i, /destroy/i, /\/batch_action/
];
const report = [];

function pattern(url) {
  const u = new URL(url);
  const p = u.pathname.replace(/\/(en|bn)(?=\/|$)/, '').replace(/\/[A-Za-z]*\d[\w-]*/g, '/:id');
  const q = [...u.searchParams.keys()].filter((k) => !['locale', 'page'].includes(k)).sort().join('&');
  return `${p}?${q}`;
}

async function crawl(page, role, startPaths, origin) {
  const seen = new Set();
  const perPattern = new Map();
  const queue = startPaths.map((p) => new URL(p, origin).href);
  const failedFiles = new Set();
  page.on('response', (r) => {
    const u = r.url();
    if (u.startsWith(origin) && r.status() >= 400 && r.request().resourceType() !== 'document') failedFiles.add(`${r.status()} ${u}`);
  });
  page.on('requestfailed', (r) => {
    if (r.url().startsWith(origin) && !/cable/.test(r.url())) failedFiles.add(`FAILED ${r.url()}`);
  });
  let visited = 0;
  while (queue.length && visited < MAX_PAGES) {
    const url = queue.shift().split('#')[0];
    if (seen.has(url)) continue;
    seen.add(url);
    const pat = pattern(url);
    const n = perPattern.get(pat) || 0;
    if (n >= PER_PATTERN) continue;
    perPattern.set(pat, n + 1);
    if (SKIP.some((re) => re.test(url))) continue;

    const jsErrors = [];
    const consoleErrors = [];
    const onErr = (e) => jsErrors.push(e.message.slice(0, 200));
    const onConsole = (m) => { if (m.type() === 'error') consoleErrors.push(m.text().slice(0, 200)); };
    page.on('pageerror', onErr);
    page.on('console', onConsole);
    failedFiles.clear();
    let status = 0;
    try {
      const res = await page.goto(url, { waitUntil: 'load', timeout: 30000 });
      status = res ? res.status() : 0;
      await page.waitForTimeout(400);
    } catch (e) {
      status = `timeout/${e.message.slice(0, 80)}`;
    }
    visited += 1;
    let brokenImages = [];
    let links = [];
    try {
      brokenImages = await page.$$eval('img', (imgs) => imgs
        .filter((i) => i.complete && i.naturalWidth === 0 && i.getAttribute('src') && !i.getAttribute('src').startsWith('data:'))
        .map((i) => i.getAttribute('src')).slice(0, 5));
      links = await page.$$eval('a[href]', (as) => as
        .filter((a) => !a.dataset.method && !a.dataset.confirm && !a.dataset.turboMethod && a.target !== '_blank')
        .map((a) => a.href));
      const deadLinks = await page.$$eval('a', (as) => as
        .filter((a) => a.offsetParent !== null && (!a.getAttribute('href') || a.getAttribute('href') === '#') &&
          !a.dataset.toggle && !a.dataset.target && !a.dataset.dismiss && !a.getAttribute('onclick') &&
          !a.id && !a.className.match(/dropdown|toggle|nav-link|tab|close|carousel|slick|page-link/))
        .map((a) => (a.textContent || '').trim().slice(0, 40)).filter(Boolean).slice(0, 8));
      if (deadLinks.length) report.push({ role, url, kind: 'link that goes nowhere', detail: deadLinks });
    } catch (e) { /* page navigated away */ }
    page.off('pageerror', onErr);
    page.off('console', onConsole);

    const finalUrl = page.url();
    if (typeof status !== 'number' || status >= 400) report.push({ role, url, kind: `page error ${status}`, detail: finalUrl });
    if (jsErrors.length) report.push({ role, url, kind: 'JavaScript error', detail: [...new Set(jsErrors)] });
    const realConsole = consoleErrors.filter((t) => !/googletagmanager|google-analytics|Failed to load resource/.test(t));
    if (realConsole.length) report.push({ role, url, kind: 'console error', detail: [...new Set(realConsole)] });
    if (brokenImages.length) report.push({ role, url, kind: 'broken image', detail: brokenImages });
    if (failedFiles.size) report.push({ role, url, kind: 'missing file', detail: [...failedFiles].slice(0, 8) });

    for (const href of links) {
      if (href.startsWith(origin) && !seen.has(href.split('#')[0])) queue.push(href);
    }
  }
  report.push({ role, url: '-', kind: 'summary', detail: `${visited} pages visited` });
}

function save() {
  const dir = path.join(__dirname, '..', 'test-results');
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(path.join(dir, 'every-page-report.json'), JSON.stringify(report, null, 1));
  const lines = report.map((r) => `[${r.role}] ${r.kind} | ${r.url} | ${Array.isArray(r.detail) ? r.detail.join(' || ') : r.detail}`);
  fs.writeFileSync(path.join(dir, 'every-page-report.txt'), lines.join('\n'));
  console.log(`\n===== EVERY PAGE REPORT =====\n${lines.join('\n')}\n===== END =====`);
}

test.describe.configure({ mode: 'serial' });
test.setTimeout(45 * 60 * 1000);

test.afterAll(save);

test('every page: visitor', async ({ page, baseURL }) => {
  await crawl(page, 'visitor', ['/', '/bn', '/blogs', '/faqs', '/delete-account'], baseURL);
});

test('every page: member on a computer', async ({ page, baseURL }) => {
  await login(page, 'alice@example.com');
  const s = seed();
  await crawl(page, 'member', ['/', `/marriage_profiles/${s.members.bob}`, '/messages', '/users/notifications'], baseURL);
});

test('every page: member on a phone (app size)', async ({ browser, baseURL }) => {
  const context = await browser.newContext({ ...devices['Pixel 7'], baseURL, ignoreHTTPSErrors: true });
  const page = await context.newPage();
  await login(page, 'bob@example.com');
  await crawl(page, 'phone', ['/?source=play', '/messages', '/users/notifications'], baseURL);
  await context.close();
});

test('every page: admin', async ({ page, baseURL }) => {
  await page.goto('/shaheer10inara20/login');
  await page.locator('#admin_user_email').fill(seed().admin);
  await page.locator('#admin_user_password').fill(seed().password);
  await Promise.all([page.waitForNavigation(), page.locator('input[type="submit"]').click()]);
  await crawl(page, 'admin', ['/shaheer10inara20'], baseURL);
});

test('no server errors anywhere', async () => {
  const fatal = report.filter((r) => /page error 5\d\d|timeout/.test(r.kind));
  expect(fatal, JSON.stringify(fatal, null, 1)).toEqual([]);
});
