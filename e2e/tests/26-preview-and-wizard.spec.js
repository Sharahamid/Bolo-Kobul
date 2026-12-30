const { test, expect } = require('@playwright/test');
const { latestCode, submitCode } = require('../support/helpers');

async function snap(page, label) {
  const shot = await page.screenshot({ type: 'jpeg', quality: 50, fullPage: true });
  console.log(`PREVIEW-${label} ${shot.toString('base64')} END-PREVIEW`);
}

// Home page search -> preview of real matches (blurred, no names or IDs) -> step-by-step
// registration -> the profile form already knows the gender, religion and place
test('a visitor previews matches, registers step by step, and the profile form is pre-filled', async ({ page, request }) => {
  await page.goto('/?locale=en');
  const bar = page.locator('.bk-hero-panel .bk-lookfor');
  await expect(bar).toBeVisible();
  await bar.locator('#d-for').selectOption('groom');
  await bar.locator('#d-from').selectOption('18');
  await bar.locator('#d-to').selectOption('60');
  await Promise.all([page.waitForNavigation(), bar.locator('button[type="submit"]').click()]);
  await expect(page).toHaveURL(/matches-preview/);
  await expect(page.locator('.bk-preview h1')).toHaveText('Matches for you');

  await snap(page, 'MATCHES');
  // No names, profile IDs or real photo addresses on the page
  const html = await page.content();
  expect(html).not.toMatch(/BK0\d{6}/);
  expect(html).not.toMatch(/uploads\/marriage_profile/);
  for (const src of await page.locator('.bk-preview__photo img').evaluateAll((imgs) => imgs.map((i) => i.getAttribute('src')))) {
    expect(src).toMatch(/^\/matches-preview\/photo\/[0-9a-f]{24}\.jpg$/);
    const res = await request.get(src);
    expect(res.status()).toBe(200);
    expect(res.headers()['content-type']).toContain('image/jpeg');
  }

  // Register for more -> step-by-step registration
  await Promise.all([page.waitForNavigation(), page.getByRole('link', { name: 'Register free' }).click()]);
  await expect(page).toHaveURL(/users\/sign_up/);
  const wz = page.locator('.bk-signup-wizard form');
  await expect(wz.locator('.bk-wz-n')).toHaveText('Step 1 of 3');

  await snap(page, 'WIZ1');
  // Gender is known from the search: not shown at all, even before choosing
  await expect(page.locator('#bk-wz-gender')).toBeHidden();
  // Looking for a groom: the candidate is a woman, so "My son" / "My brother" aren't offered
  await expect(wz.locator('label.bk-pill', { hasText: 'My son' })).toHaveCount(0);
  await expect(wz.locator('label.bk-pill', { hasText: 'My brother' })).toHaveCount(0);
  // ...and gender isn't asked again, even for "Myself"
  await wz.locator('label.bk-pill', { hasText: 'Myself' }).click();
  await expect(page.locator('#bk-wz-gender')).toBeHidden();
  // Google sign-up is on the account step, not the first step
  await expect(wz.locator('[data-bk-step="1"] .bk-social-btn')).toHaveCount(0);
  // Continue without choosing shows a message and stays on step 1
  await wz.locator('.bk-wz-next').click();
  await expect(wz.locator('.bk-pill-err').first()).toBeVisible();
  await expect(wz.locator('.bk-wz-n')).toHaveText('Step 1 of 3');

  // "My daughter": the gender is known, so it isn't asked
  await wz.locator('label.bk-pill', { hasText: 'My daughter' }).click();
  await expect(page.locator('#bk-wz-gender')).toBeHidden();
  await wz.locator('.bk-wz-next').click();
  await expect(wz.locator('.bk-wz-n')).toHaveText('Step 2 of 3');
  await wz.locator('#bk-wz-religion').selectOption('islam');
  await wz.locator('#bk-wz-location').selectOption('Dhaka');
  await wz.locator('.bk-wz-next').click();
  await expect(wz.locator('.bk-wz-n')).toHaveText('Step 3 of 3');
  await expect(wz.locator('[data-bk-name-other]').first()).toBeVisible();
  // No "candidate's permission" tick box any more
  await expect(wz.locator('input[name="user[candidate_consent]"]')).toHaveCount(0);
  await snap(page, 'WIZ3');

  const unique = `${Date.now()}`.slice(-7);
  const member = { unique };
  await wz.locator('input[name="user[name]"]').fill('Wizard Parent');
  await wz.locator('input[name="user[email]"]').fill(`wiz${unique}@example.com`);
  await wz.locator('input[name="user[phone_number]"]').fill(`0171${unique}`);
  await wz.locator('input[name="user[password]"]').fill('Dhaka@2024');
  for (const box of await wz.locator('input[type="checkbox"][required]').all()) await box.check();
  await expect(wz.locator('input[name="user[created_for]"]')).toHaveValue('parents');
  await Promise.all([page.waitForNavigation(), wz.locator('input[type="submit"]').click()]);
  await expect(page).toHaveURL(/show_verify/);
  await submitCode(page, await latestCode(request, member));

  // The profile form: step by step, with what was chosen already filled in
  await page.goto('/marriage_profiles/new?locale=en');
  const pf = page.locator('form#new_marriage_profile');
  await expect(pf.locator('.bk-wz-n')).toHaveText('Step 1 of 5');
  await expect(pf.locator('select[name="marriage_profile[gender]"]')).toHaveValue('female');
  await expect(pf.locator('select[name="marriage_profile[religion]"]')).toHaveValue('islam');
  await expect(pf.locator('select[name="marriage_profile[present_location]"]')).toHaveValue('Dhaka');
  await snap(page, 'PROFILE1');
  // Gender and marital status are tap buttons
  await expect(pf.locator('.bk-pill[aria-pressed="true"]', { hasText: 'Female' })).toBeVisible();
  await pf.locator('.bk-pill', { hasText: 'Unmarried' }).click();
  await expect(pf.locator('select[name="marriage_profile[marital_status]"]')).toHaveValue('unmarried');
});

test('a signed-in member opening the preview goes to their dashboard', async ({ page }) => {
  const { login } = require('../support/helpers');
  await login(page, 'alice@example.com');
  await page.goto('/matches-preview?looking_for=groom');
  await expect(page).toHaveURL(/dashboard/);
});
