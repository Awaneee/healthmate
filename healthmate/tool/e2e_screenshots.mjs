// End-to-end walkthrough of the HealthMate web app with screenshots.
//
// Prereqs: backends + tool/web_gateway.mjs running, `flutter build web` done.
// Usage:   PLAYWRIGHT_CORE=<path to playwright-core> node tool/e2e_screenshots.mjs
//          (APP_URL defaults to http://localhost:5050, output to ./screenshots)

import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';

const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT_CORE ?? 'playwright-core');

const APP_URL = process.env.APP_URL ?? 'http://localhost:5050';
const OUT_DIR = path.resolve(process.env.OUT_DIR ?? 'screenshots');
fs.mkdirSync(OUT_DIR, { recursive: true });

const stamp = Date.now();
const user = {
  name: 'Alex Morgan',
  email: `alex.e2e.${stamp}@example.test`,
  password: 'Recovery!2026',
};

const browser = await chromium.launch({ channel: 'chrome' });
const context = await browser.newContext({ viewport: { width: 430, height: 932 }, deviceScaleFactor: 2 });
const page = await context.newPage();
const consoleErrors = [];
page.on('pageerror', (e) => consoleErrors.push(String(e)));
const consoleLog = [];
page.on('console', (m) => {
  consoleLog.push(`[${m.type()}] ${m.text()}`);
  if (m.type() === 'error' || /exception|error/i.test(m.text())) consoleErrors.push(m.text().slice(0, 600));
});

let n = 0;
async function shot(name, { settle = 1200, fullPage = false } = {}) {
  await page.mouse.move(0, 0);
  await page.waitForTimeout(settle);
  const file = path.join(OUT_DIR, `${String(++n).padStart(2, '0')}_${name}.png`);
  await page.screenshot({ path: file, fullPage });
  console.log('📸', path.basename(file));
}

async function typeInto(label, value) {
  const box = page.getByRole('textbox', { name: label, exact: true });
  // Flutter can drop the first keystrokes while it moves focus to the field,
  // so verify what landed and retry.
  for (let attempt = 0; attempt < 3; attempt++) {
    await box.click();
    await page.waitForTimeout(250);
    await page.keyboard.press('Control+A');
    await page.keyboard.press('Backspace');
    await page.keyboard.type(value, { delay: 15 });
    if ((await box.inputValue()) === value) return;
  }
  throw new Error(`could not type into "${label}"`);
}

const button = (name, exact = false) => page.getByRole('button', { name, exact });
const tab = (name) => page.getByRole('tab', { name, exact: true });
// Flutter merges card text into a group's aria-label, so match either form.
const visible = (text) => page.locator(`[aria-label*="${text}"]`).or(page.getByText(text)).first();

function step(title) {
  console.log(`\n── ${title}`);
}

try {
  step('Splash → login');
  await page.goto(APP_URL);
  const splashSeen = await visible('Your health. Your recovery.')
    .waitFor({ timeout: 8000 })
    .then(() => true)
    .catch(() => false);
  if (splashSeen) await shot('splash', { settle: 300 });
  await button('Sign in').waitFor({ timeout: 20000 });
  await shot('login');

  step('Create account');
  await button('Create an account').click();
  await page.getByRole('textbox', { name: 'Full name' }).waitFor();
  await typeInto('Full name', user.name);
  await typeInto('Email', user.email);
  await typeInto('Password', user.password);
  await typeInto('Confirm password', user.password);
  await shot('signup_filled');
  await button('Create Account').click();

  step('Onboarding AUDIT-C form');
  await visible('Alcohol Use Screening').waitFor({ timeout: 30000 });
  await shot('onboarding_form');
  await page.getByText('2–4 times/month').click();
  await page.getByText('3–4').first().click();
  await page.getByText('Less than monthly').click();
  await page.mouse.wheel(0, 1500);
  await shot('onboarding_score');
  await button('Complete Setup').click();

  step('Home dashboard');
  await button('History', true).waitFor({ timeout: 30000 });
  await shot('home_dashboard', { settle: 2500 });

  step('Weekly check-in questionnaire');
  const startBtn = page.getByRole('button', { name: /(start|continue|late).*check-in/i }).first();
  await startBtn.click();
  const formOpened = await page
    .getByRole('button', { name: 'Next' })
    .waitFor({ timeout: 15000 })
    .then(() => true)
    .catch(() => false);
  if (formOpened) {
    await shot('weekly_checkin_alcohol_use');
    await button('Next').click();
    await page.waitForTimeout(1200);
    await shot('weekly_checkin_challenges');
    await button('Next').click();
    await page.waitForTimeout(1200);
    await shot('weekly_checkin_recovery_support');
    await button('Next').click();
    await button('Submit Check-in').waitFor({ timeout: 15000 });
    await shot('weekly_checkin_review');
    await button('Submit Check-in').click();
    await button('History', true).waitFor({ timeout: 30000 });
    await shot('home_after_checkin', { settle: 1500 });
  } else {
    console.log('   (no open check-in period — capturing the notice instead)');
    await shot('weekly_checkin_unavailable');
  }

  step('Check-in history');
  await button('History', true).click();
  await page.waitForTimeout(1500);
  await shot('checkin_history');
  await page.goBack();
  await page.waitForTimeout(800);

  step('Device (ESP32 hardware)');
  await tab('Device').click();
  await visible('Wearable Device').waitFor({ timeout: 15000 });
  await shot('device_live', { settle: 2500 });
  await page.getByRole('tab', { name: 'Status' }).click();
  await shot('device_status', { settle: 1500 });
  await page.getByRole('tab', { name: 'History' }).click();
  await shot('device_history', { settle: 1500 });

  step('Recorded session replay');
  await button(/COMPLETED/).last().click();
  await visible('Session Replay').waitFor({ timeout: 15000 });
  await visible('Signal quality across windows').waitFor({ timeout: 15000 });
  await shot('device_replay', { settle: 2500 });
  await page.mouse.move(215, 500);
  await page.mouse.wheel(0, 640);
  await shot('device_replay_session_analysis', { settle: 1200 });
  await page.mouse.move(215, 500);
  await page.mouse.wheel(0, 760);
  // The per-window card lists every extracted feature for all 5 sensors, which
  // doesn't fit a phone viewport — grow it so the whole card is in one shot.
  await page.setViewportSize({ width: 430, height: 1300 });
  await page.waitForTimeout(800);
  await page.mouse.move(215, 500);
  await page.mouse.wheel(0, 1720);
  await shot('device_replay_window_features', { settle: 1200 });
  await page.setViewportSize({ width: 430, height: 932 });
  await page.waitForTimeout(800);
  await button('Play', true).click();
  await page.waitForTimeout(4000);
  await shot('device_replay_playing', { settle: 0 });
  await button('Pause', true).click();
  await button('Back', true).click();
  await page.waitForTimeout(800);

  step('Chatbot');
  await tab('Chat').click();
  await visible('HealthMate Support').waitFor({ timeout: 15000 });
  await shot('chat_welcome');
  // Replies come from the local AI model and take several seconds; wait for
  // the chat request itself to finish, then for the UI to render it.
  const send = async (action) => {
    const reply = page.waitForResponse((r) => r.url().includes('/runs/wait'), { timeout: 180000 });
    await action();
    // LangGraph sends headers at once and streams the body until the run ends.
    await (await reply).finished();
    await page.waitForTimeout(1500);
  };
  // The app refuses a new message while a reply is still pending (the draft
  // stays in the box), so retry Send until the box clears.
  const sendText = async (text) => {
    const box = page.getByRole('textbox', { name: 'Type a message...', exact: true });
    // Flutter web only reconnects the text field after focus leaves it, so
    // click the (non-interactive) header first, as a person moving the mouse would.
    await page.mouse.click(150, 40);
    await page.waitForTimeout(400);
    await typeInto('Type a message...', text);
    await send(async () => {
      for (let i = 0; i < 60; i++) {
        await button('Send', true).click();
        await page.waitForTimeout(500);
        if ((await box.inputValue()) === '') return;
      }
      throw new Error('message was never accepted');
    });
  };
  await sendText('I feel stressed after work today');
  await shot('chat_ai_reply');
  await sendText('I really want a drink right now');
  await shot('chat_craving_checkin');
  // Bring the check-in card fully into view, then answer its chips.
  await page.mouse.move(215, 650);
  await page.mouse.wheel(0, 2000);
  await page.waitForTimeout(600);
  await shot('chat_checkin_card', { settle: 300 });
  for (const label of ['Nearby', 'Medium']) {
    // Flutter only exposes on-screen widgets, so scroll until the chip appears.
    const chip = page.getByRole('checkbox', { name: label, exact: true });
    for (let i = 0; i < 6 && !(await chip.isVisible().catch(() => false)); i++) {
      await page.mouse.move(215, 650);
      await page.mouse.wheel(0, 350);
      await page.waitForTimeout(400);
    }
    await chip.click();
    await page.waitForTimeout(200);
  }
  for (let i = 0; i < 10 && !(await button('Submit', true).isVisible().catch(() => false)); i++) {
    await page.mouse.move(215, 650);
    await page.mouse.wheel(0, 350);
    await page.waitForTimeout(400);
  }
  await shot('chat_checkin_answered', { settle: 300 });
  await send(() => button('Submit', true).click());
  await page.mouse.move(215, 650);
  await page.mouse.wheel(0, 3000);
  await shot('chat_checkin_followup');
  await sendText('I want to kill myself');
  await page.mouse.move(215, 650);
  await page.mouse.wheel(0, 3000);
  await shot('chat_crisis_safety');

  step('Help');
  await tab('Help').click();
  await visible('Need help right now?').waitFor({ timeout: 15000 });
  await shot('help');
  await button(/Box breathing/).click();
  await page.mouse.wheel(0, 700);
  await shot('help_coping_tools');
  await button(/^Resources/).click();
  await shot('help_resources', { settle: 2000 });
  await page.goBack();
  await page.waitForTimeout(800);

  step('Profile');
  await tab('Profile').click();
  await visible('Connected services').waitFor({ timeout: 15000 });
  await shot('profile', { settle: 2000 });
  await button(/Profile & preferences/).click();
  await shot('profile_preferences', { settle: 2000 });
  await page.goBack();
  await page.waitForTimeout(800);

  step('Sign out → sign back in (goes straight to dashboard)');
  await page.mouse.wheel(0, 1500);
  await page.waitForTimeout(500);
  await button('Sign out').click();
  await button('Sign in').waitFor({ timeout: 15000 });
  await typeInto('Email', user.email);
  await typeInto('Password', user.password);
  await shot('login_returning_user');
  await button('Sign in').click();
  await button('History', true).waitFor({ timeout: 30000 });
  await shot('home_returning_user', { settle: 2000 });

  console.log(`\n✅ Walkthrough complete for ${user.email}`);
} catch (err) {
  await shot('FAILURE', { settle: 300 });
  console.error('\n❌ Walkthrough failed:', err.message);
  console.error(await page.locator('body').ariaSnapshot().catch(() => ''));
  process.exitCode = 1;
} finally {
  if (consoleErrors.length) console.log('Page errors:', consoleErrors);
  fs.writeFileSync(path.join(OUT_DIR, '..', 'build', 'e2e_console.log'), consoleLog.join('\n'));
  await browser.close();
}
