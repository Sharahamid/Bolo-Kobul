const { test, expect } = require('@playwright/test');
const { login, seed } = require('../support/helpers');

async function snap(page, label) {
  const shot = await page.screenshot({ type: 'jpeg', quality: 50, fullPage: true });
  console.log(`PREVIEW-${label} ${shot.toString('base64')} END-PREVIEW`);
}

// Own profile: open section cards and the photo area; Preferences: summary cards
test('profile sections are open cards and preferences show as summary cards', async ({ page, browser, baseURL }) => {
  const { members } = seed();
  await login(page, 'bob@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
  await expect(page.locator('.bk-pphotos--own')).toBeVisible();
  // No clicking needed: the Basic Info answers are visible straight away
  await expect(page.locator('#collapse_basic_profile_info')).toBeVisible();
  await snap(page, 'PROFILECOMPUTER');

  await page.locator('.dashboard-header .nav-link', { hasText: 'Preference' }).first().click();
  await expect(page.locator('.bk-prefs__card').first()).toBeVisible();
  await expect(page.locator('.bk-prefs__row').first()).toBeVisible();
  await snap(page, 'PREFSCOMPUTER');
  // A line opens the edit form
  await page.locator('.bk-prefs__row').first().click();
  await expect(page.locator('#global_update_modal_sm')).toBeVisible();

  const phone = await browser.newContext({ viewport: { width: 390, height: 844 }, isMobile: true, baseURL, ignoreHTTPSErrors: true });
  await phone.addCookies(await page.context().cookies());
  const p = await phone.newPage();
  await p.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
  await snap(p, 'PROFILEPHONE');
  await phone.close();
});

// How It Works: hero with the three Kobuls, getting-started cards and the journey timeline
test('how it works page shows the three Kobul journey', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto('/how_it_works?locale=en');
  await expect(page.locator('.bk-hw-trio__item')).toHaveCount(3);
  await expect(page.locator('.bk-hw-line__item--kobul')).toHaveCount(3);
  await snap(page, 'HOWCOMPUTER');
  await page.setViewportSize({ width: 390, height: 844 });
  await page.reload();
  await snap(page, 'HOWPHONE');
});

// Assisted service page: hero, numbered sections, purchase card and other services
test('assisted service page shows the new design', async ({ page }) => {
  const { assisted_service_id } = seed();
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/assisted_services/${assisted_service_id}?locale=en`);
  await expect(page.locator('.bk-as-hero h1')).toHaveText('Personalized Matchmaking Services');
  await expect(page.locator('.bk-as-num')).toHaveCount(2);
  await expect(page.locator('.bk-as-other')).toHaveCount(1);
  await snap(page, 'ASCOMPUTER');
  await page.setViewportSize({ width: 390, height: 844 });
  await page.reload();
  await snap(page, 'ASPHONE');
});

// Phone home: whole photo, headline, search with "Show my matches" and "Register free" on one screen
for (const [label, height] of [['HOMEBROWSER', 664], ['HOMEAPP', 780]]) {
  test(`phone home fits one screen (${label})`, async ({ browser, baseURL }) => {
    const ctx = await browser.newContext({ viewport: { width: 390, height }, isMobile: true, hasTouch: true, baseURL, ignoreHTTPSErrors: true });
    const page = await ctx.newPage();
    await page.goto('/?locale=en');
    const go = page.locator('.bk-mhero .bk-lookfor__go');
    const join = page.locator('.bk-mhero .bk-hero-join');
    await expect(go).toBeVisible();
    const box = await join.boundingBox();
    expect(box.y + box.height).toBeLessThanOrEqual(height);
    const shot = await page.screenshot({ type: 'jpeg', quality: 60 });
    console.log(`PREVIEW-${label} ${shot.toString('base64')} END-PREVIEW`);
    await ctx.close();
  });
}

// Wedding Shopping: list page and a business page
test('wedding shopping pages show the new design', async ({ page }) => {
  const { market_place_id } = seed();
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto('/market_places?locale=en');
  await expect(page.locator('.bk-mp-card').first()).toBeVisible();
  await snap(page, 'MPLIST');
  await page.goto(`/market_places/${market_place_id}?locale=en`);
  await expect(page.locator('.bk-mp-facts h1')).toHaveText('E2E Trip & Deal');
  await snap(page, 'MPSHOW');
  await page.setViewportSize({ width: 390, height: 844 });
  await page.reload();
  await snap(page, 'MPSHOWPHONE');
});

// About page: hero, jump links and every section shown one after another
test('about page shows all sections', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto('/about?locale=en');
  await expect(page.locator('.bk-ab-sec').first()).toBeVisible();
  await expect(page.locator('.bk-ab-sec').nth(1)).toBeVisible();
  await snap(page, 'ABOUTCOMPUTER');
  await page.setViewportSize({ width: 390, height: 844 });
  await page.reload();
  await snap(page, 'ABOUTPHONE');
});

// Search page: search panel, advanced search card and result cards
test('search page shows the new design', async ({ page }) => {
  const { members } = seed();
  await login(page, 'carol@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.carol}/search?age_from=18&age_to=70&locale=en`);
  await expect(page.locator('.bk-sp-fields')).toBeVisible();
  await snap(page, 'SEARCHCOMPUTER');
  await page.setViewportSize({ width: 390, height: 844 });
  await page.reload();
  await snap(page, 'SEARCHPHONE');
});

// Edit pop-ups: dark header, labeled boxes, tick boxes as pills, gold Save button
test('profile edit pop-up shows the new design', async ({ page }) => {
  const { members } = seed();
  await login(page, 'bob@example.com');
  for (const [label, w, h] of [['FORMCOMPUTER', 1280, 900], ['FORMPHONE', 390, 844]]) {
    await page.setViewportSize({ width: w, height: h });
    await page.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
    await page.locator('a[href*="/life_styles/"]:visible').first().click();
    const modal = page.locator('#global_update_modal_sm');
    await expect(modal.locator('.check-box-lbl-item').first()).toBeVisible();
    await modal.locator('.check-box-lbl-item').first().click();
    await page.waitForTimeout(400);
    const shot = await page.screenshot({ type: 'jpeg', quality: 55 });
    console.log(`PREVIEW-${label} ${shot.toString('base64')} END-PREVIEW`);
  }
});

// Help, legal and contact pages share one look: dark banner, side menu, section cards
test('help and legal pages show the new design', async ({ page }) => {
  await page.setViewportSize({ width: 1280, height: 900 });
  for (const [url, label] of [['/faqs', 'FAQ'], ['/terms_of_uses', 'TERMS'], ['/contact', 'CONTACT'], ['/child-safety', 'CHILD'], ['/blogs', 'BLOGS']]) {
    await page.goto(`${url}?locale=en`);
    await expect(page.locator('.bk-kit-hero h1')).toBeVisible();
    await snap(page, `KIT${label}`);
  }
  // FAQ search still finds answers, and questions still open with a tap
  await page.goto('/faqs?locale=en');
  await page.locator('#bk-faq-search').fill('butterflies');
  await expect(page.locator('#bk-faq-results .bk-faq-hit').first()).toBeVisible();
  await page.locator('#bk-faq-clear').click();
  await expect(page.locator('.bk-faq-content').first()).toBeVisible();
  await page.setViewportSize({ width: 390, height: 844 });
  await page.reload();
  await snap(page, 'KITFAQPHONE');
});

// Chats: list beside the open chat on computers; on phones the list, then a chat full width
test('chats page shows the new design', async ({ page }) => {
  await login(page, 'alice@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto('/messages?locale=en');
  await expect(page.locator('.bk-chat-card').first()).toBeVisible();
  await expect(page.locator('#message_text')).toBeVisible();
  await snap(page, 'CHATCOMPUTER');
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto('/messages?locale=en');
  await snap(page, 'CHATLISTPHONE');
  await page.locator('.bk-chat-card').first().click();
  await expect(page.locator('#message_text')).toBeVisible();
  await snap(page, 'CHATPHONE');
});

// Dashboard: dark banner with greeting and counts, section icons, chat cards styled
test('dashboard shows the new design', async ({ page }) => {
  const { members } = seed();
  await login(page, 'alice@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto(`/marriage_profiles/${members.alice}/dashboard?locale=en`);
  await expect(page.locator('.bk-dash-hero')).toBeVisible();
  await snap(page, 'DASHCOMPUTER');
  await page.setViewportSize({ width: 390, height: 844 });
  await page.reload();
  await snap(page, 'DASHPHONE');
});

// Settings, notifications and registration
test('settings, notifications and registration show the new design', async ({ page, browser, baseURL }) => {
  await login(page, 'bob@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  for (const [url, label] of [['/privacy_settings', 'SETACCOUNT'], ['/marriage_profiles/blocked_profiles', 'SETBLOCKED'], ['/users/notifications', 'NOTIFS'], ['/customer_supports', 'SUPPORTLIST']]) {
    await page.goto(`${url}?locale=en`);
    await snap(page, label);
  }
  await page.setViewportSize({ width: 390, height: 844 });
  await page.goto('/users/notifications?locale=en');
  await snap(page, 'NOTIFSPHONE');
  const fresh = await browser.newContext({ viewport: { width: 1280, height: 900 }, baseURL, ignoreHTTPSErrors: true });
  const p = await fresh.newPage();
  await p.goto('/users/sign_up?locale=en');
  await expect(p.locator('.bk-joinbar')).toBeVisible();
  await snap(p, 'JOINCOMPUTER');
  await p.setViewportSize({ width: 390, height: 844 });
  await p.reload();
  await snap(p, 'JOINPHONE');
  await fresh.close();
});

// Requests sent, favorites and Who viewed you (BK+ note for non-members)
test('requests, favorites and who viewed you show the new design', async ({ page }) => {
  await login(page, 'carol@example.com');
  await page.setViewportSize({ width: 1280, height: 900 });
  await page.goto('/favourites?locale=en');
  await expect(page.locator('.bk-plist')).toBeVisible();
  await snap(page, 'FAVS');
  await page.goto('/marriage_profiles/pending_profiles?locale=en');
  await snap(page, 'SENT');
  await page.goto('/bk-plus/viewed-you?locale=en');
  await expect(page.locator('.bkp-only, .bkp-only-tag').first()).toBeVisible();
  await snap(page, 'VIEWED');
});

// Profile menu fits a short screen and Log out stays visible
test('profile menu shows Log out on a short screen', async ({ page }) => {
  await login(page, 'bob@example.com');
  await page.setViewportSize({ width: 1280, height: 640 });
  await page.goto('/users/notifications?locale=en');
  await page.locator('.navbar #navbarDropdownMenuLink:has(img)').click();
  await expect(page.locator('.dashboard-nav .bk-nav-logout')).toBeInViewport();
  await snap(page, 'MENUSHORT');
});
