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
  await snap(page, 'PROFILE-COMPUTER');

  await page.locator('.dashboard-header .nav-link', { hasText: 'Preference' }).first().click();
  await expect(page.locator('.bk-prefs__card').first()).toBeVisible();
  await expect(page.locator('.bk-prefs__row').first()).toBeVisible();
  await snap(page, 'PREFS-COMPUTER');
  // A line opens the edit form
  await page.locator('.bk-prefs__row').first().click();
  await expect(page.locator('#global_update_modal_sm')).toBeVisible();

  const phone = await browser.newContext({ viewport: { width: 390, height: 844 }, isMobile: true, baseURL, ignoreHTTPSErrors: true });
  await phone.addCookies(await page.context().cookies());
  const p = await phone.newPage();
  await p.goto(`/marriage_profiles/${members.bob}/profile_info?locale=en`);
  await snap(p, 'PROFILE-PHONE');
  await phone.close();
});
