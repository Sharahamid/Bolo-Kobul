const fs = require('fs');
const path = require('path');
const { expect } = require('@playwright/test');

const FAKE_SERVICES = process.env.E2E_FAKE_SERVICES_URL || 'http://127.0.0.1:4599';

function seed() {
  return JSON.parse(fs.readFileSync(path.join(__dirname, '.seed.json'), 'utf8'));
}

async function login(page, email, password = seed().password) {
  await page.goto('/');
  const form = page.locator('form[action="/users/sign_in"]');
  // The form is in the LOGIN pop-up window
  if (!(await form.locator('input[name="user[login]"]').isVisible())) {
    await page.locator('a[data-target="#loginModal"]:visible').first().click();
    await form.locator('input[name="user[login]"]').waitFor({ state: 'visible' });
  }
  await form.locator('input[name="user[login]"]').fill(email);
  await form.locator('input[name="user[password]"]').fill(password);
  await Promise.all([page.waitForNavigation(), form.locator('input[type="submit"]').click()]);
}

async function csrfToken(page) {
  return page.locator('meta[name="csrf-token"]').getAttribute('content');
}

// Collects uncaught JavaScript errors on a page so tests can assert there were none
function trackPageErrors(page) {
  const errors = [];
  page.on('pageerror', (error) => errors.push(error.message));
  return errors;
}

async function smsLog(request) {
  const response = await request.get(`${FAKE_SERVICES}/_sms_log`);
  expect(response.ok()).toBeTruthy();
  return response.json();
}

// Fills in the sign-up form on the home page and returns the new member's details.
// Ends on the "enter your verification code" page.
// Who the profile is for -> the button to tap on the step-by-step registration page
const FOR_BUTTON = { self: 'Myself', parents: 'My daughter', sibling: 'My sister', relative: 'A relative', friend: 'A friend', colleague: 'A colleague' };

// Fills in the step-by-step registration page and sends it (country: a name to pick in the
// country list first; Bangladesh is chosen to start with)
async function wizardSignUp(page, { name, email, phone, password = 'Dhaka@2024', createdFor = 'self', country, send = true }) {
  await page.goto('/users/sign_up?locale=en');
  const form = page.locator('.bk-signup-wizard form');
  await form.locator('label.bk-pill', { hasText: FOR_BUTTON[createdFor] || 'Myself' }).click();
  if (await page.locator('#bk-wz-gender').isVisible()) await form.locator('label.bk-pill', { hasText: /^\s*Male\s*$/ }).click();
  await form.locator('.bk-wz-next').click();
  await form.locator('#bk-wz-religion').selectOption('islam');
  await form.locator('#bk-wz-location').selectOption('Dhaka');
  await form.locator('.bk-wz-next').click();
  await form.locator('input[name="user[name]"]').fill(name);
  await form.locator('input[name="user[email]"]').fill(email);
  if (country) {
    // Choose the country in the phone box (by its two-letter code, whatever the page language)
    const iso = { Canada: 'ca', 'United Kingdom': 'gb', 'United States': 'us', India: 'in' }[country] || country;
    await form.locator('input[name="user[phone_number]"]').evaluate((input, code) => window.intlTelInput.getInstance(input).setCountry(code), iso);
    await expect(form.locator('.iti__selected-dial-code')).not.toHaveText('+880');
  }
  await form.locator('input[name="user[phone_number]"]').fill(phone);
  await form.locator('input[name="user[password]"]').fill(password);
  for (const box of await form.locator('input[type="checkbox"][required]').all()) await box.check();
  if (send) await Promise.all([page.waitForNavigation(), form.locator('input[type="submit"]').click()]);
  return form;
}

async function registerNewMember(page, { name = 'Test Member', createdFor = 'self' } = {}) {
  const unique = `${Date.now()}`.slice(-7);
  const member = { name, unique, email: `new${unique}@example.com`, phone: `+880171${unique}`, password: 'Dhaka@2024' };
  // Bangladesh (+880) is already chosen in the country list, so the number is typed the local way
  await wizardSignUp(page, { name, email: member.email, phone: `0171${unique}`, password: member.password, createdFor });
  await expect(page).toHaveURL(/show_verify/);
  member.verifyUrl = page.url();
  return member;
}

// The most recent verification code texted to a phone number (via the stand-in SMS gateway)
async function latestCode(request, member) {
  const sms = (await smsLog(request)).reverse().find((entry) => entry.to && entry.to.includes(member.unique));
  expect(sms, 'verification SMS sent').toBeTruthy();
  return sms.message.match(/code is (\d{6})/)[1];
}

async function submitCode(page, code) {
  await page.locator('input[name="token"]').fill(code);
  await Promise.all([page.waitForNavigation(), page.locator('form[action$="/verify"] button[type="submit"]:not([formaction])').first().click()]);
}

// Step-by-step forms: show every question on one page (the "See all questions" link)
async function allQuestions(page) {
  const link = page.locator('[data-bk-all]').first();
  if (await link.count()) await link.click();
}

module.exports = { FAKE_SERVICES, seed, login, csrfToken, trackPageErrors, smsLog, wizardSignUp, registerNewMember, latestCode, submitCode, allQuestions };
