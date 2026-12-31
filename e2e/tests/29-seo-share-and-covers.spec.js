const { test, expect } = require('@playwright/test');
const { login, seed } = require('../support/helpers');

async function snap(page, label) {
  const shot = await page.screenshot({ type: 'jpeg', quality: 50, fullPage: true });
  console.log(`PREVIEW-${label} ${shot.toString('base64')} END-PREVIEW`);
}

async function jsonLd(page) {
  return page.$$eval('script[type="application/ld+json"]', (els) => els.map((e) => JSON.parse(e.textContent)));
}

// Home page: every picture has a description, the mandalas are the small WebP files,
// the business heading wording, and the organisation details for Google
test('home page has image descriptions, small mandalas and organisation details', async ({ page, browser, baseURL }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto('/?locale=en');
  const missing = await page.$$eval('img', (imgs) => imgs.filter((i) => !(i.getAttribute('alt') || '').trim()).map((i) => i.src));
  expect(missing).toEqual([]);
  const svgMandalas = await page.$$eval('img', (imgs) => imgs.filter((i) => /mandala.*\.svg/.test(i.src)).length);
  expect(svgMandalas).toBe(0);
  await expect(page.getByText('Do you have a wedding-related business?')).toBeVisible();
  const org = (await jsonLd(page)).find((d) => d['@type'] === 'Organization');
  expect(org.name).toBe('Bolo Kobul');
  expect(org.logo).toContain('icon-512.png');

  // On a phone nothing makes the page wider than the screen
  const phone = await browser.newContext({ viewport: { width: 390, height: 844 }, isMobile: true, baseURL, ignoreHTTPSErrors: true });
  const p = await phone.newPage();
  await p.goto('/?locale=en');
  await p.evaluate(() => window.scrollTo(0, document.body.scrollHeight));
  await p.waitForTimeout(800);
  const wide = await p.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
  expect(wide).toBeLessThanOrEqual(1);
  await phone.close();
});

// FAQ page: questions and answers in Google's FAQ format
test('faq page carries the FAQ details for Google', async ({ page }) => {
  await page.goto('/faqs?locale=en');
  const faq = (await jsonLd(page)).find((d) => d['@type'] === 'FAQPage');
  const q = faq.mainEntity.find((e) => e.name === 'How does Bolo Kobul work?');
  expect(q.acceptedAnswer.text).toBe('Create a free profile and send a Kobul.');
  expect(faq.mainEntity.find((e) => e.name === 'Who can I chat with?')).toBeTruthy();
});

// Someone else's profile: share privately with a parent on WhatsApp
test('profile can be shared with a parent on WhatsApp', async ({ page }) => {
  const { members } = seed();
  await login(page, 'alice@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
  const share = page.locator('a.bk-wa-share').first();
  await expect(share).toBeVisible();
  const href = await share.getAttribute('href');
  expect(href).toContain('https://wa.me/?text=');
  expect(decodeURIComponent(href)).toContain(`/marriage_profiles/${members.bob}`);
  await expect(page.locator('.bk-wa-note').first()).toContainText('logged-in members');
  await snap(page, 'WASHARE');
  // Not on your own profile
  await page.goto(`/marriage_profiles/${members.alice}/profile_info?locale=en`);
  await expect(page.locator('a.bk-wa-share')).toHaveCount(0);
});

// Blog cards: a post without a photo shows a Bolo Kobul cover, never an empty box
test('every blog card shows a picture', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto('/blogs?locale=en');
  const card = page.locator('.bk-bl-card', { hasText: 'E2E Story without a photo' });
  await expect(card).toBeVisible();
  const img = card.locator('.bk-bl-thumb img');
  await expect(img).toHaveAttribute('src', /blog_covers\/cover_\d/);
  await expect.poll(() => img.evaluate((i) => i.complete && i.naturalWidth)).toBeGreaterThan(0);
  const broken = await page.$$eval('.bk-bl-thumb img', (imgs) => imgs.filter((i) => i.complete && i.naturalWidth === 0).length);
  expect(broken).toBe(0);
  await snap(page, 'BLOGCOVERS');
});
