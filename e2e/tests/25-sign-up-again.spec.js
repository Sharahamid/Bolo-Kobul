const { test, expect } = require('@playwright/test');
const fs = require('fs');
const path = require('path');
const { registerNewMember, latestCode, submitCode, smsLog, wizardSignUp } = require('../support/helpers');

async function fillSignUp(page, opts) {
  await wizardSignUp(page, opts);
}

// Someone who signed up but never entered the code can simply sign up again
test.describe('Signing up again', () => {
  test('an unfinished sign-up does not block the same email and number', async ({ page, request }) => {
    const first = await registerNewMember(page, { name: 'Again Tester' });
    await page.context().clearCookies();

    // Same email (different case) and the same number typed the local way
    await fillSignUp(page, { name: 'Again Tester', email: first.email.toUpperCase(), phone: `0171${first.unique}` });
    await expect(page).toHaveURL(/show_verify/);
    await expect(page.getByText('has already been taken')).toHaveCount(0);

    await submitCode(page, await latestCode(request, first));
    await expect(page).not.toHaveURL(/show_verify/);
  });

  test('random-letter names from bots are refused, real names are not', async ({ page }) => {
    for (const name of ['Ywdlbvm Yydzr', 'Atxhzm Yybnzlx']) {
      const unique = `${Date.now()}`.slice(-7);
      await fillSignUp(page, { name, email: `bot${unique}@example.com`, phone: `0171${unique}` });
      await expect(page.getByText('does not appear to be a real name').first()).toBeVisible();
    }
    const unique = `${Date.now()}`.slice(-7);
    await fillSignUp(page, { name: 'Rhythm Khan', email: `rhythm${unique}@example.com`, phone: `0171${unique}` });
    await expect(page).toHaveURL(/show_verify/);
  });

  test('a verified member\'s email and number still cannot be used again', async ({ page }) => {
    await fillSignUp(page, { name: 'Copy Cat', email: 'alice@example.com', phone: '01711000001' });
    await expect(page).not.toHaveURL(/show_verify/);
    await expect(page.getByText('has already been taken').first()).toBeVisible();
  });

  test('a number from outside Bangladesh needs its country code, and gets the code by email', async ({ page, request }) => {
    const unique = `${Date.now()}`.slice(-7);
    const email = `abroad${unique}@example.com`;

    // Typed with Bangladesh still chosen, it is not a Bangladeshi number: a clear message
    await fillSignUp(page, { name: 'Abroad Tester', email, phone: `647${unique}` });
    await expect(page).not.toHaveURL(/show_verify/);
    await expect(page.getByText(/doesn't look right. Please enter 11 digits starting with 01/).first()).toBeVisible();

    const phone = `647${unique}`; // a Canadian number, with Canada picked in the list
    const mailFile = path.join(__dirname, '../../tmp/mails', email);
    await fillSignUp(page, { name: 'Abroad Tester', email, phone, country: 'Canada' });
    await expect(page).toHaveURL(/show_verify/);

    expect((await smsLog(request)).some((entry) => entry.to && entry.to.includes(unique))).toBe(false);
    await expect.poll(() => fs.existsSync(mailFile)).toBe(true);
    const code = fs.readFileSync(mailFile, 'utf8').match(/>\s*(\d{6})\s*</)[1];
    await submitCode(page, code);
    await expect(page).not.toHaveURL(/show_verify/);
  });
});

test('an old or unknown code-page link goes to the home page, not an error page', async ({ page }) => {
  const response = await page.goto('/users/no-such-member/show_verify');
  expect(response.status()).toBe(200);
  await expect(page.getByText('This sign-up link is no longer valid')).toBeVisible();
});
