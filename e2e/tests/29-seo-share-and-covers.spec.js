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

// Someone else's profile: share a one-page mini biodata on WhatsApp. The link opens
// without login, as a PDF that is one picture (no text to copy); a changed code fails.
test('profile shares a mini biodata that opens without login', async ({ page, browser, baseURL }) => {
  const { members } = seed();
  await login(page, 'alice@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
  const share = page.locator('a.bk-wa-share').first();
  await expect(share).toBeVisible();
  await expect(share).toContainText('Share with someone you trust');
  const text = decodeURIComponent((await share.getAttribute('href')).replace('https://wa.me/?text=', ''));
  expect(text).not.toMatch(/salam|alaikum/i);
  expect(text).toContain(members.bob);
  const link = text.match(/https?:\/\/\S+\/b\/[\w-]+/)[0];
  await expect(page.locator('.bk-wa-note').first()).toContainText('without name, photos, phone number or address');
  await snap(page, 'WASHARE');

  // Opens for someone who is not logged in
  const guest = await browser.newContext({ baseURL, ignoreHTTPSErrors: true });
  const path = new URL(link).pathname;
  const res = await guest.request.get(path);
  expect(res.status()).toBe(200);
  expect(res.headers()['content-type']).toContain('application/pdf');
  const body = await res.body();
  expect(body.subarray(0, 5).toString()).toBe('%PDF-');
  const raw = body.toString('latin1');
  expect(raw).toContain('/DCTDecode');     // the page is one picture
  expect(raw).not.toContain('/Font');      // no text in the file to copy
  expect(raw).not.toContain('Bob Test');   // no name anywhere
  // A changed code is refused
  const bad = await guest.request.get(path.slice(0, -1) + (path.endsWith('0') ? '1' : '0'));
  expect(bad.status()).toBe(410);
  await guest.close();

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

// A declined Kobul counts as used: the sender's butterfly is not returned
function kobulState(mode) {
  const { execSync } = require('child_process');
  const seedCommand = process.env.E2E_SEED_COMMAND || 'bundle exec rails runner e2e/support/seed.rb';
  const out = execSync(seedCommand.replace('e2e/support/seed.rb', `e2e/support/kobul_decline.rb ${mode}`),
                       { cwd: require('path').join(__dirname, '..', '..'), encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });
  const [balance, held, pending] = out.trim().split('\n').pop().split(' ');
  return { balance: Number(balance), held: Number(held), pending: pending === 'true' };
}

test('a declined Kobul uses the butterfly (no return)', async ({ page }) => {
  const { members } = seed();
  const before = kobulState('setup');
  expect(before.pending).toBe(true);
  expect(before.held).toBeGreaterThan(0);
  await login(page, 'bob@example.com');
  await page.goto(`/marriage_profiles/${members.bob}/profile_info`);
  const token = await page.locator('meta[name="csrf-token"]').getAttribute('content');
  const res = await page.request.patch(`/marriage_profiles/${members.carol}/reject_request`, {
    headers: { 'X-CSRF-Token': token }, maxRedirects: 0,
  });
  expect(res.status()).toBeLessThan(400);
  const after = kobulState('state');
  expect(after.pending).toBe(false);
  expect(after.held).toBe(0);
  expect(after.balance).toBe(before.balance); // not given back
});

// Cancelling twice must not give the butterfly back twice (the cancel address only works
// while the Kobul is still waiting)
test('a cancelled Kobul returns the butterfly once only', async ({ page }) => {
  const { members } = seed();
  const before = kobulState('setup');
  expect(before.held).toBeGreaterThan(0);
  await login(page, 'carol@example.com');
  await page.goto(`/marriage_profiles/${members.carol}/profile_info`);
  const token = await page.locator('meta[name="csrf-token"]').getAttribute('content');
  for (let i = 0; i < 2; i += 1) {
    const res = await page.request.patch(`/marriage_profiles/${members.bob}/cancel_request`, {
      headers: { 'X-CSRF-Token': token }, maxRedirects: 0,
    });
    expect(res.status()).toBeLessThan(400);
  }
  const after = kobulState('state');
  expect(after.pending).toBe(false);
  expect(after.held).toBe(0);
  expect(after.balance).toBe(before.balance + before.held); // back once, not twice
});

// Full addresses and family members' names are private: other members never see them,
// not even after a Kobul is accepted (Alice and Bob are connected). Bob still sees his own.
test('addresses and family names stay private', async ({ page, browser, baseURL }) => {
  const { members } = seed();
  await login(page, 'alice@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
  const html = await page.content();
  expect(html).not.toContain('E2E Secret Lane');
  expect(html).not.toContain('E2E Village Secret Road');
  expect(html).not.toContain('Bob Test Senior');

  const ctx = await browser.newContext({ baseURL, ignoreHTTPSErrors: true });
  const own = await ctx.newPage();
  await login(own, 'bob@example.com');
  await own.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
  const mine = await own.content();
  expect(mine).toContain('E2E Secret Lane');
  expect(mine).toContain('Bob Test Senior');
  await ctx.close();
});

// City and country fields: type to search, best matches first
test('city and country fields search as you type', async ({ page }) => {
  const { members } = seed();
  await login(page, 'carol@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.carol}/search_page?locale=en`);
  const form = page.locator('#bk-search-form');

  // Home town: "khu" puts Khulna first; choosing it sets the real field
  const town = form.locator('select[name="hometown"]').locator('xpath=preceding-sibling::input[contains(@class,"bkps-input")]');
  await town.click();
  await town.fill('khu');
  const first = form.locator('.bkps-list.open li').first();
  await expect(first).toHaveText('Khulna');
  await snap(page, 'PLACESEARCH');
  await first.click();
  await expect(form.locator('select[name="hometown"]')).toHaveValue('Khulna');
  await expect(town).toHaveValue('Khulna');

  // Abroad: pick the country by typing, then the city box suggests that country's cities
  await town.fill('outside');
  await town.press('Enter');
  await expect(form.locator('select[name="hometown"]')).toHaveValue('Outside Bangladesh');
  const country = form.locator('select[name="hometown_country"]').locator('xpath=preceding-sibling::input[contains(@class,"bkps-input")]');
  await expect(country).toBeVisible();
  await country.click();
  await country.fill('cana');
  await country.press('Enter');
  await expect(form.locator('select[name="hometown_country"]')).toHaveValue('Canada');
  const city = form.locator('input[name="hometown_city"]');
  await city.fill('tor');
  await expect(form.locator('.bkps-list.open li').first()).toHaveText('Toronto');
  await snap(page, 'CITYSEARCH');
  await city.press('Enter');
  await expect(city).toHaveValue('Toronto');

  // Bangla site: typing the English name still finds the district
  await page.goto(`/marriage_profiles/${members.carol}/search_page?locale=bn`);
  const townBn = page.locator('#bk-search-form select[name="hometown"]').locator('xpath=preceding-sibling::input[contains(@class,"bkps-input")]');
  await townBn.click();
  await townBn.fill('dhak');
  await expect(page.locator('#bk-search-form .bkps-list.open li').first()).toHaveText('ঢাকা');
});

// An email button (e.g. "Browse More Profiles") opened while logged out: the login box
// opens straight away, and after logging in the member lands on the dashboard
test('email links open the login box, then the right page', async ({ page }) => {
  const { members, password } = seed();
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.carol}/dashboard?locale=en`);
  await expect(page).toHaveURL(/login=1/);
  const form = page.locator('form[action="/users/sign_in"]');
  await expect(form.locator('input[name="user[login]"]')).toBeVisible();
  await form.locator('input[name="user[login]"]').fill('carol@example.com');
  await form.locator('input[name="user[password]"]').fill(password);
  await Promise.all([page.waitForNavigation(), form.locator('input[type="submit"]').click()]);
  await expect(page).toHaveURL(new RegExp(`/marriage_profiles/${members.carol}/dashboard`));
});

// The member emails: readable header (dark band), buttons with dark text, the right links
test('member emails look right and link to the dashboard', async ({ page }) => {
  await page.setViewportSize({ width: 700, height: 900 });
  const names = { kobul_sent: 'EMAILSENT', kobul_received: 'EMAILRECEIVED', kobul_declined: 'EMAILDECLINED', welcome: 'EMAILWELCOME' };
  for (const [email, shot] of Object.entries(names)) {
    const res = await page.goto(`/rails/mailers/member_emails/${email}?part=text%2Fhtml&locale=en`);
    expect(res.status()).toBe(200);
    await snap(page, shot);
  }
  await page.goto('/rails/mailers/member_emails/kobul_sent?part=text%2Fhtml&locale=en');
  await expect(page.getByText(/stays open for \d+ days/)).toBeVisible();
  const browse = page.getByRole('link', { name: 'Browse More Profiles' });
  await expect(browse).toHaveAttribute('href', /\/marriage_profiles\/[^/]+\/dashboard/);
  await expect(browse).toHaveCSS('color', 'rgb(58, 32, 3)');
});

// A tapped photo opens whole, in the shape it was uploaded (not cropped to a square)
test('opened photos keep their uploaded shape', async ({ page }) => {
  const { members } = seed();
  await login(page, 'alice@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.alice}/profile_info?locale=en`);
  await page.setInputFiles('#js-photo-upload-1', require('path').join(__dirname, '..', 'fixtures', 'tall-photo.jpg'));
  await page.waitForTimeout(2500);
  await page.goto(`/marriage_profiles/${members.alice}/profile_info?locale=en`);
  await page.locator('.bk-pphotos__open').first().click();
  const img = page.locator('#bk-gallery-img');
  await expect(img).toBeVisible();
  await expect.poll(() => img.evaluate((i) => i.complete && i.naturalWidth)).toBeGreaterThan(0);
  const box = await img.boundingBox();
  expect(box.height / box.width).toBeGreaterThan(1.8); // the 1:2 photo stays tall
  await snap(page, 'PHOTOVIEWER');
  await page.keyboard.press('Escape');
  await expect(page.locator('#bk-gallery')).toBeHidden();
});

// About Myself: long text reads as a full-width block on a phone (not a narrow column)
test('about myself reads well on a phone', async ({ browser, baseURL }) => {
  const { members } = seed();
  const ctx = await browser.newContext({ baseURL, viewport: { width: 390, height: 844 }, isMobile: true, hasTouch: true, ignoreHTTPSErrors: true });
  const page = await ctx.newPage();
  await login(page, 'alice@example.com');
  await page.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
  const block = page.locator('.bk-about-block').first();
  await block.scrollIntoViewIfNeeded();
  await page.evaluate(() => document.querySelectorAll('#collapse_about').forEach((c) => c.classList.add('show')));
  await expect(block).toBeVisible();
  const text = page.locator('.bk-about-block__text').first();
  const chain = await text.evaluate((el) => {
    const out = [];
    for (let n = el; n && n !== document.body; n = n.parentElement) {
      const cs = getComputedStyle(n);
      out.push(`${n.tagName.toLowerCase()}.${[...n.classList].slice(0, 3).join('.')} w=${Math.round(n.getBoundingClientRect().width)} pad=${cs.paddingLeft}/${cs.paddingRight} mar=${cs.marginLeft}/${cs.marginRight}`);
    }
    return out.join('\n');
  });
  console.log('ABOUT-CHAIN\n' + chain);
  const box = await text.boundingBox();
  expect(box.width).toBeGreaterThan(285);                      // uses nearly the full screen width
  await expect(page.locator('.bk-about-block__text p')).toHaveCount(3); // paragraphs kept (2 + "None")
  await page.locator('.bk-about-blocks').scrollIntoViewIfNeeded();
  await snap(page, 'ABOUTMEPHONE');
  await ctx.close();
});

// The content-check script for the Admin pages, the Bangla section numbers and the
// BK+ questions opening like the other FAQ questions
test('admin page corrections script, Bangla section numbers, BK+ questions', async ({ page }) => {
  seed();
  const { execSync } = require('child_process');
  const seedCommand = process.env.E2E_SEED_COMMAND || 'bundle exec rails runner e2e/support/seed.rb';
  const out = execSync(seedCommand.replace('e2e/support/seed.rb', 'e2e/support/content_pages_check.rb'),
                       { cwd: require('path').join(__dirname, '..', '..'), encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });
  console.log('CONTENT-CHECK', out.trim().split('\n').slice(-4).join(' | '));
  expect(out.trim().split('\n').pop()).toBe('RESULT ok');

  await page.goto('/terms_of_uses?locale=bn');
  const sec = page.locator('.bk-doc2__sec', { hasText: 'E2E CA BK+' });
  await expect(sec.locator('.bk-doc2__num')).toHaveText('৩.৭');
  await expect(sec.locator('h2')).not.toContainText('৩.৭');

  await page.goto('/faqs?locale=en');
  const q = page.locator('details.bk-faq-item > summary', { hasText: 'What is BK+?' });
  await expect(q).toHaveCount(1);
  await q.scrollIntoViewIfNeeded();
  await q.click();
  await expect(page.locator('details.bk-faq-item[open] .bk-faq-answer', { hasText: 'optional paid membership' })).toBeVisible();
  await expect(page.locator('summary', { hasText: 'Can I share a profile with my family?' })).toHaveCount(1);
});

// Inside the Google Play app nothing can be bought (Play's payments policy)
test('Play Store app: no buying, no prices (butterflies, BK+, Assisted Services)', async ({ browser }) => {
  seed();
  const ctx = await browser.newContext({
    viewport: { width: 390, height: 844 },
    userAgent: 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36',
  });
  const page = await ctx.newPage();
  await login(page, 'bob@example.com');
  await page.goto('/?source=app');
  await expect.poll(async () => (await ctx.cookies()).some((c) => c.name === 'bk_play' && c.value === '1')).toBe(true);
  await expect(page.locator('html')).toHaveClass(/bk-play/);

  await page.goto('/orders/new');
  expect(new URL(page.url()).pathname).not.toBe('/orders/new');

  await page.goto('/bk-plus');
  await expect(page.locator('text=৳')).toHaveCount(0);

  const link = page.locator('a[href^="/assisted_services/"]').first();
  const href = await link.getAttribute('href');
  await page.goto(href);
  await expect(page.locator('.bk-as-buy')).toContainText('Purchases are not available in the app.');
  await expect(page.locator('.bk-as-buy form')).toHaveCount(0);
  await expect(page.locator('.bk-as-buy')).not.toContainText('৳');
  await expect(page.locator('.bk-as-other__price')).toHaveCount(0);
  await snap(page, 'PLAYNOBUY');
  await ctx.close();

  // A normal browser still sees the purchase page
  const ctx2 = await browser.newContext();
  const p2 = await ctx2.newPage();
  await login(p2, 'bob@example.com');
  await p2.goto('/orders/new');
  expect(new URL(p2.url()).pathname).toBe('/orders/new');
  await ctx2.close();
});

// Home page search: the "Living in" search box looks like the dropdowns beside it
test('home search: Living in box matches the other boxes (phone)', async ({ browser }) => {
  const ctx = await browser.newContext({ viewport: { width: 390, height: 844 } });
  const page = await ctx.newPage();
  await page.goto('/');
  const input = page.locator('.bk-lookfor input.bkps-input:visible').first();
  await expect(input).toBeVisible();
  const look = (el) => el.evaluate((e) => { const s = getComputedStyle(e); return [s.borderTopColor, s.borderTopWidth, s.borderRadius, s.height, s.fontSize].join(' '); });
  const rel = page.locator('.bk-lookfor select[name="religion"]:visible').first();
  expect(await look(input)).toBe(await look(rel));
  await page.locator('.bk-lookfor').first().scrollIntoViewIfNeeded();
  await snap(page, 'LOOKFORPHONE');
  await ctx.close();
});
