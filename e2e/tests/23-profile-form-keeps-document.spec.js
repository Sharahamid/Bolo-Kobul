const path = require('path');
const { test, expect } = require('@playwright/test');
const { registerNewMember, latestCode, submitCode, allQuestions } = require('../support/helpers');

// If the Basics form comes back with an error, the ID document already chosen is kept
test('the ID document is kept when the profile form comes back with an error', async ({ page, request }) => {
  const member = await registerNewMember(page, { name: 'Doc Keeper', createdFor: 'parents' });
  await submitCode(page, await latestCode(request, member));
  await page.goto('/marriage_profiles/new?locale=en');
  await allQuestions(page);

  const form = page.locator('form#new_marriage_profile, form[action="/marriage_profiles"]').first();
  const pick = async (name, value) => form.locator(`select[name="marriage_profile[${name}]"]`).selectOption(value);
  await form.locator('input[name="marriage_profile[name]"]').fill('Candidate Test');
  await form.locator('input[name="marriage_profile[identification_document]"]').setInputFiles(path.join(__dirname, '..', 'fixtures', 'test-id-card.png'));
  await form.locator('input[name="marriage_profile[nid_or_passport]"]').fill('TESTNID0003'); // already used by a seeded member
  await pick('gender', 'female');
  await form.locator('#bk-dob-day').selectOption('12');
  await form.locator('#bk-dob-month').selectOption('4');
  await form.locator('#bk-dob-year').selectOption('1996');
  await pick('marital_status', 'unmarried');
  await pick('religion', 'islam');
  await pick('hometown', 'Dhaka');
  await pick('present_location', 'Dhaka');
  await pick('height_ft', '5');
  await pick('height_inch', '4');
  await pick('highest_education_level', 'graduate');
  for (const name of ['family_type', 'family_status', 'family_values', 'lives_with_family', 'blood_group']) {
    await form.locator(`select[name="marriage_profile[${name}]"]`).selectOption({ index: 1 });
  }
  await Promise.all([page.waitForNavigation(), form.locator('button[type="submit"]').click()]);

  // Back on the form with the NID error, but the document is kept
  await expect(page.locator('body')).toContainText(/already been taken/i);
  await expect(page.getByText(/Document uploaded: test-id-card\.png/)).toBeVisible();
  await expect(page.locator('input[name="marriage_profile[identification_document]"]')).not.toHaveAttribute('required', /.*/);

  // The date of birth chosen is kept too; the year list starts at 18 years ago
  await expect(page.locator('#bk-dob-year')).toHaveValue('1996');
  await expect(page.locator('#bk-dob-month')).toHaveValue('4');
  await expect(page.locator('#bk-dob-day')).toHaveValue('12');
  const firstYear = await page.locator('#bk-dob-year option').nth(1).getAttribute('value');
  expect(Number(firstYear)).toBe(new Date().getFullYear() - 18);

  // Fix only the NID and send again: the profile is created with the kept document
  await page.locator('input[name="marriage_profile[nid_or_passport]"]').fill(`DOC${member.unique}`);
  await Promise.all([page.waitForNavigation(), page.locator('form button[type="submit"]').first().click()]);
  await expect(page).toHaveURL(/partner_preferences\/new/);
});

// After uploading a photo the page reloads by itself and shows it
test('uploading a profile photo reloads the page and shows the photo', async ({ page }) => {
  const { login, seed } = require('../support/helpers');
  await login(page, 'alice@example.com');
  await page.goto(`/marriage_profiles/${seed().members.alice}/profile_info`);
  await page.locator('#js-photo-upload-1').setInputFiles(path.join(__dirname, '..', 'fixtures', 'test-id-card.png'));
  // The success message shows first, then the page reloads by itself
  await expect(page.getByText(/Photo uploaded successfully/).first()).toBeVisible();
  await page.waitForEvent('load');
  await expect(page.locator('#marriage_profile_photos img.small-thumbnail').first()).toBeVisible();
});

// Fills in the whole Basics form for a candidate
async function fillBasics(page, nid) {
  await page.goto('/marriage_profiles/new?locale=en');
  await allQuestions(page);
  const form = page.locator('form[action="/marriage_profiles"]').first();
  const pick = async (name, value) => form.locator(`select[name="marriage_profile[${name}]"]`).selectOption(value);
  await form.locator('input[name="marriage_profile[name]"]').fill('Candidate Back');
  await form.locator('input[name="marriage_profile[identification_document]"]').setInputFiles(path.join(__dirname, '..', 'fixtures', 'test-id-card.png'));
  await form.locator('input[name="marriage_profile[nid_or_passport]"]').fill(nid);
  await pick('gender', 'female');
  await form.locator('#bk-dob-day').selectOption('12');
  await form.locator('#bk-dob-month').selectOption('4');
  await form.locator('#bk-dob-year').selectOption('1996');
  await pick('marital_status', 'unmarried');
  await pick('religion', 'islam');
  await pick('hometown', 'Dhaka');
  await pick('present_location', 'Dhaka');
  await pick('height_ft', '5');
  await pick('height_inch', '4');
  await pick('highest_education_level', 'graduate');
  for (const name of ['family_type', 'family_status', 'family_values', 'lives_with_family', 'blood_group']) {
    await form.locator(`select[name="marriage_profile[${name}]"]`).selectOption({ index: 1 });
  }
  await Promise.all([page.waitForNavigation(), form.locator('button[type="submit"]').click()]);
}

test('going Back from Preferences and pressing Next again does not say the NID is taken', async ({ page, request }) => {
  const member = await registerNewMember(page, { name: 'Back Tester', createdFor: 'parents' });
  await submitCode(page, await latestCode(request, member));
  await fillBasics(page, `BACK${member.unique}`);
  await expect(page).toHaveURL(/partner_preferences\/new/);

  // "Looking For" is fixed (the opposite gender), and there is one "Doesn't Matter" per list
  await expect(page.locator('.bk-fixed-choice')).toHaveText('Groom');
  await expect(page.locator('select[name="partner_preference[gender]"]')).toHaveCount(0);
  for (const name of ['physical_status', 'family_type', 'family_status', 'family_values']) {
    await expect(page.locator(`select[name="partner_preference[${name}]"] option[value="does_not_matter"]`)).toHaveCount(0);
  }

  // Back to the Basics form, same details again
  await fillBasics(page, `BACK${member.unique}`);
  await expect(page.locator('body')).not.toContainText(/already been taken/i);
  await expect(page).toHaveURL(/partner_preferences\/new/);
});

test('going back from Preferences to Basics keeps both steps: details, document and what was typed', async ({ page, request }) => {
  const member = await registerNewMember(page, { name: 'Resume Tester', createdFor: 'parents' });
  await submitCode(page, await latestCode(request, member));
  await fillBasics(page, `RES${member.unique}`);
  await expect(page).toHaveURL(/partner_preferences\/new/);

  // Something typed on the Preferences step, and the height limits
  // Step by step now: step 1 of 4, ages are dropdowns
  await expect(page.locator('form#new_partner_preference .bk-wz-n')).toHaveText('Step 1 of 4');
  await page.locator('select[name="partner_preference[min_age]"]').selectOption('23');
  await page.locator('select[name="partner_preference[max_age]"]').selectOption('31');
  // Heights are one dropdown each (4' 0" to 7' 0"), filling the feet and inch fields
  await page.locator('[data-bk-all]').click();
  await page.locator('select[name="pp_min_h"]').selectOption({ label: `5' 2"` });
  await expect(page.locator('input[name="partner_preference[min_height]"]')).toHaveValue('5');
  await expect(page.locator('input[name="partner_preference[min_inch]"]')).toHaveValue('2');
  await expect(page.locator('select[name="pp_max_h"] option').last()).toHaveText(`7' 0"`);
  // Family choices offer "Doesn't matter"
  await expect(page.locator('select[name="partner_preference[family_type]"] option', { hasText: "Doesn't matter" })).toHaveCount(1);
  const shot = await page.screenshot({ type: 'jpeg', quality: 50, fullPage: true });
  console.log(`PREVIEW-PREFS ${shot.toString('base64')} END-PREVIEW`);

  // Back to Basics: everything saved is shown, including the document
  await page.locator('.bk-back-basics').click();
  await expect(page.locator('.bk-resume-note')).toBeVisible();
  await expect(page.locator('input[name="marriage_profile[nid_or_passport]"]')).toHaveValue(`RES${member.unique}`);
  await expect(page.getByText(/Document uploaded:/)).toBeVisible();
  await expect(page.locator('#bk-dob-year')).toHaveValue('1996');
  await expect(page.locator('select[name="marriage_profile[hometown]"]')).toHaveValue('Dhaka');

  // Change one thing and go on: no "already taken", and the Preferences typed are still there
  await allQuestions(page);
  await page.locator('select[name="marriage_profile[height_inch]"]').selectOption('6');
  await Promise.all([page.waitForNavigation(), page.locator('form#new_marriage_profile button[type="submit"]').click()]);
  await expect(page).toHaveURL(/partner_preferences\/new/);
  await expect(page.locator('select[name="partner_preference[min_age]"]')).toHaveValue('23');
  await expect(page.locator('select[name="partner_preference[max_age]"]')).toHaveValue('31');

  // A completely new profile can still be started
  await page.goto('/marriage_profiles/new?locale=en');
  await page.getByText('Start a new profile instead').click();
  await expect(page.locator('.bk-resume-note')).toHaveCount(0);
  await expect(page.locator('input[name="marriage_profile[nid_or_passport]"]')).toHaveValue('');
});
