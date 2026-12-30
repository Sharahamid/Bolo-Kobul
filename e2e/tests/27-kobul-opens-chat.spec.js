const { test, expect } = require('@playwright/test');
const { login, seed, csrfToken } = require('../support/helpers');

// There is no 2nd Kobul: when a Kobul is accepted, both members can chat straight away
test('accepting a Kobul opens the chat for both members', async ({ browser }) => {
  const { members } = seed();
  const bob = await (await browser.newContext()).newPage();
  await login(bob, 'bob@example.com');
  await bob.goto(`/marriage_profiles/${members.carol}/profile_info`);
  const sent = await bob.request.post(`/marriage_profiles/${members.carol}/send_request`, { headers: { 'X-CSRF-Token': await csrfToken(bob) } });
  expect(sent.ok()).toBeTruthy();

  const carol = await (await browser.newContext()).newPage();
  await login(carol, 'carol@example.com');
  await carol.goto(`/marriage_profiles/${members.carol}/dashboard`);
  const accepted = await carol.request.patch(`/marriage_profiles/${members.bob}/accept_request`, { headers: { 'X-CSRF-Token': await csrfToken(carol) } });
  // She lands in the chat with Bob
  expect(accepted.url()).toContain(`/messages/${members.bob}/profile`);

  await carol.goto(`/messages/${members.bob}/profile`);
  await expect(carol.locator('#message_text')).toBeVisible();
  await bob.goto(`/messages/${members.carol}/profile`);
  await expect(bob.locator('#message_text')).toBeVisible();

  // No 2nd Kobul anywhere: Bob's view of Carol offers Chat
  await bob.goto(`/marriage_profiles/${members.carol}/profile_info`);
  await expect(bob.getByText(/2nd Kobul|Kobul \(2\)/)).toHaveCount(0);
});
