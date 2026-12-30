const { test, expect } = require('@playwright/test');
const { login, seed, csrfToken } = require('../support/helpers');

// There is no 2nd Kobul: when a Kobul is accepted, both members can chat straight away
test('accepting a Kobul opens the chat for both members', async ({ browser }) => {
  const { members } = seed();
  // Erin sent Bob a Kobul (test data). Before he accepts, they cannot chat
  const erin = await (await browser.newContext()).newPage();
  await login(erin, 'erin@example.com');
  await erin.goto(`/messages/${members.bob}/profile`);
  await expect(erin.locator('#message_text')).toHaveCount(0);

  const bob = await (await browser.newContext()).newPage();
  await login(bob, 'bob@example.com');
  await bob.goto(`/marriage_profiles/${members.bob}/dashboard?locale=en`);
  const accepted = await bob.request.patch(`/marriage_profiles/${members.erin}/accept_request`, { headers: { 'X-CSRF-Token': await csrfToken(bob) } });
  // Bob lands in the chat with Erin
  expect(accepted.url()).toContain(`/messages/${members.erin}/profile`);

  await bob.goto(`/messages/${members.erin}/profile`);
  await expect(bob.locator('#message_text')).toBeVisible();
  await erin.goto(`/messages/${members.bob}/profile`);
  await expect(erin.locator('#message_text')).toBeVisible();

  // No 2nd Kobul anywhere on Erin's profile as Bob sees it
  await bob.goto(`/marriage_profiles/${members.erin}/profile_info?locale=en`);
  await expect(bob.getByText(/2nd Kobul|Kobul \(2\)/)).toHaveCount(0);
});
