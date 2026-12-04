// Records a ~60 s captioned walkthrough of the patient app (fixture demo mode)
// as raw screencast frames + timestamps. Encode afterwards with ffmpeg.
//
// Usage: PLAYWRIGHT_CORE=<path> FRAMES_DIR=<dir> node tool/record_walkthrough.mjs
// Prereqs: backends + tool/web_gateway.mjs running on :5050, web build done.

import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';

const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT_CORE ?? 'playwright-core');
const APP = process.env.APP_URL ?? 'http://localhost:5050';
const OUT = path.resolve(process.env.FRAMES_DIR ?? 'walkthrough_frames');
fs.rmSync(OUT, { recursive: true, force: true });
fs.mkdirSync(OUT, { recursive: true });

const W = 412, H = 915;
const browser = await chromium.launch({ channel: 'chrome' });
const ctx = await browser.newContext({ viewport: { width: W, height: H }, deviceScaleFactor: 2 });
const page = await ctx.newPage();
const wait = (ms) => page.waitForTimeout(ms);
const button = (n) => page.getByRole('button', { name: n, exact: true });
const tab = (n) => page.getByRole('tab', { name: n, exact: true });

async function typeInto(label, value) {
  const box = page.getByRole('textbox', { name: label, exact: true });
  for (let i = 0; i < 3; i++) {
    await box.click(); await wait(250);
    await page.keyboard.press('Control+A'); await page.keyboard.press('Backspace');
    await page.keyboard.type(value, { delay: 15 });
    if ((await box.inputValue()) === value) return;
  }
}

// ── Overlay helpers (DOM above the Flutter canvas; never intercept input) ──
async function installOverlay() {
  await page.evaluate(() => {
    if (document.getElementById('wt-cap')) return;
    const style = document.createElement('style');
    style.textContent = `
      #wt-cap{position:fixed;left:14px;right:14px;bottom:96px;z-index:99999;pointer-events:none;
        background:rgba(23,43,61,.92);color:#fff;font:600 15px/1.35 Roboto,Segoe UI,sans-serif;
        padding:12px 14px;border-radius:14px;box-shadow:0 8px 24px rgba(0,0,0,.25);
        opacity:0;transform:translateY(8px);transition:opacity .35s,transform .35s}
      #wt-cap.on{opacity:1;transform:none}
      #wt-cap small{display:block;font-weight:400;font-size:12.5px;opacity:.85;margin-top:3px}
      #wt-card{position:fixed;inset:0;z-index:100000;pointer-events:none;display:flex;flex-direction:column;
        align-items:center;justify-content:center;text-align:center;padding:32px;
        background:linear-gradient(160deg,#087B78,#172B3D);color:#fff;font-family:Roboto,Segoe UI,sans-serif;
        opacity:0;transition:opacity .5s}
      #wt-card.on{opacity:1}
      #wt-card h1{font-size:34px;margin:0 0 10px;font-weight:700}
      #wt-card p{font-size:16px;margin:4px 0;opacity:.92;line-height:1.45}
      .wt-tap{position:fixed;width:34px;height:34px;margin:-17px 0 0 -17px;border-radius:50%;
        background:rgba(8,123,120,.35);border:2px solid #087B78;z-index:99998;pointer-events:none;
        animation:wt-tap .6s ease-out forwards}
      @keyframes wt-tap{from{transform:scale(.4);opacity:1}to{transform:scale(1.4);opacity:0}}`;
    document.head.appendChild(style);
    const cap = document.createElement('div'); cap.id = 'wt-cap'; document.body.appendChild(cap);
    const card = document.createElement('div'); card.id = 'wt-card'; document.body.appendChild(card);
  });
}
async function caption(title, sub = '') {
  await page.evaluate(([t, s]) => {
    const c = document.getElementById('wt-cap');
    c.classList.remove('on');
    setTimeout(() => { c.innerHTML = t + (s ? `<small>${s}</small>` : ''); c.classList.add('on'); }, 200);
  }, [title, sub]);
}
async function hideCaption() {
  await page.evaluate(() => document.getElementById('wt-cap').classList.remove('on'));
}
async function card(html, on = true) {
  await page.evaluate(([h, o]) => {
    const c = document.getElementById('wt-card');
    if (h) c.innerHTML = h;
    c.classList.toggle('on', o);
  }, [html, on]);
}
async function tapAt(x, y) {
  await page.evaluate(([x, y]) => {
    const d = document.createElement('div'); d.className = 'wt-tap';
    d.style.left = x + 'px'; d.style.top = y + 'px';
    document.body.appendChild(d); setTimeout(() => d.remove(), 700);
  }, [x, y]);
  await page.mouse.click(x, y);
  await page.mouse.move(W / 2, 300); // park away from tab bar (no tooltips)
}
// Flutter chips can surface as aria-label, button role or text — accept any.
const chip = (t) => page.locator(`[aria-label="${t}"]`)
  .or(page.getByRole('button', { name: t, exact: true }))
  .or(page.getByRole('checkbox', { name: t, exact: true }))
  .or(page.getByRole('radio', { name: t, exact: true }))
  .or(page.getByText(t, { exact: true })).last();
async function tapLocator(loc) {
  const b = await loc.boundingBox();
  await tapAt(b.x + b.width / 2, b.y + b.height / 2);
}
async function scrollBy(dy, steps = 10, x = W / 2, y = 420) {
  await page.mouse.move(x, y);
  for (let i = 0; i < steps; i++) { await page.mouse.wheel(0, dy / steps); await wait(25); }
}

// ── Off-camera: create an account and finish onboarding ──
await page.goto(`${APP}/?stream=fixture&speed=6&start=4333`);
await button('Sign in').waitFor({ timeout: 30000 });
await button('Create an account').click();
await typeInto('Full name', 'Alex Morgan');
await typeInto('Email', `walkthrough.${Date.now()}@example.test`);
await typeInto('Password', 'Recovery!2026');
await typeInto('Confirm password', 'Recovery!2026');
await button('Create Account').click();
await page.getByText('2–4 times/month').waitFor({ timeout: 30000 });
await page.getByText('2–4 times/month').click();
await page.getByText('3–4').first().click();
await page.getByText('Less than monthly').click();
await page.mouse.wheel(0, 1500);
await button('Complete Setup').click();
await button('History').waitFor({ timeout: 30000 });
await wait(2500);
await installOverlay();
await card(`<h1>HealthMate</h1><p>Patient app · 1-minute walkthrough</p>
  <p style="margin-top:18px;font-size:13.5px;opacity:.8">Fictional case P-014 with prepared demo data.<br>
  Today plays at 6× speed; Live shows simulated sensor signals.</p>`, true);
await wait(600);

// ── Start capture ──
const cdp = await ctx.newCDPSession(page);
const frames = [];
let recording = true;
const captureLoop = (async () => {
  while (recording) {
    const t = Date.now() / 1000;
    try {
      const r = await cdp.send('Page.captureScreenshot', { format: 'jpeg', quality: 88 });
      const name = `f${String(frames.length).padStart(5, '0')}.jpg`;
      fs.writeFileSync(path.join(OUT, name), Buffer.from(r.data, 'base64'));
      frames.push({ name, t });
    } catch { /* page busy; try again */ }
  }
})();
const t0 = Date.now();
const mark = (s) => console.log(`${((Date.now() - t0) / 1000).toFixed(1).padStart(5)}s  ${s}`);
// Spans (epoch seconds) played faster in the final video, e.g. waiting for AI replies.
const fastSpans = [];
const FAST = 3;
let fastFrom = null;
const fastStart = async () => { fastFrom = Date.now() / 1000; await badge(true); };
const fastEnd = async () => { fastSpans.push([fastFrom, Date.now() / 1000]); fastFrom = null; await badge(false); };
async function badge(on) {
  await page.evaluate((o) => {
    let b = document.getElementById('wt-ff');
    if (!b) {
      b = document.createElement('div'); b.id = 'wt-ff'; b.textContent = '⏩ sped up';
      b.style.cssText = 'position:fixed;top:118px;right:12px;z-index:99999;pointer-events:none;background:rgba(23,43,61,.85);color:#fff;font:600 12px Roboto,sans-serif;padding:5px 10px;border-radius:12px;display:none';
      document.body.appendChild(b);
    }
    b.style.display = o ? 'block' : 'none';
  }, on);
}

try {
  // Intro card
  mark('intro'); await wait(3000);
  await card('', false); await wait(400);

  // Home
  mark('home');
  await caption('Home', 'Recovery dashboard and the weekly check-in questionnaire');
  await wait(1700); await scrollBy(420); await wait(1000); await scrollBy(-420, 6);

  // Monitor › Today
  mark('today');
  await tapLocator(tab('Monitor')); await wait(500);
  await caption('Monitor › Today', 'Heart rate from the chest sensor — a new reading every 10 seconds');
  await wait(3000);
  await scrollBy(560);
  await caption('Every measurement, in plain words', 'Pulse, skin response, movement and wrist temperature — last 30 minutes');
  await wait(2600);
  await scrollBy(1500, 12);
  await caption('Recording status & check sessions', 'Shows whether both sensors recorded, plus seated heart-rate checks');
  await wait(2000);
  await scrollBy(-2100, 6);

  // Trends
  mark('trends');
  await tapLocator(tab('Trends')); await wait(400);
  await caption('Monitor › Trends', 'Longer history — 1 hour, 24 hours or the whole monitoring course');
  await wait(2000);
  await tapAt(332, 132); await wait(1700);   // "Course"
  await tapAt(180, 173);                      // "Movement" chip
  await caption('Gaps stay gaps', 'Missing readings are never filled in; coverage is shown below');
  await wait(2200);

  // Live
  mark('live');
  await tapLocator(tab('Live')); await wait(400);
  await caption('Monitor › Live', 'Press Start to see the sensors’ signals as they arrive');
  await wait(1400);
  await tapLocator(page.getByRole('button', { name: 'Start' }));
  await wait(2800);
  await scrollBy(330);
  await caption('Chest sensor', 'Heartbeat (ECG) — each tall spike is one beat — and chest movement');
  await wait(3000);
  await scrollBy(1050, 12);
  await caption('Wrist sensor', 'Pulse wave (PPG), skin response, movement and skin temperature');
  await wait(2600);
  await scrollBy(1300, 12);
  await wait(1000);

  // Back to Today — shared stream kept running
  mark('today again');
  await tapLocator(tab('Today'));
  await caption('Still live', 'Today kept updating while you looked at other tabs');
  await wait(2200);

  // Chat, Help, Profile
  mark('chat');
  await tapLocator(tab('Chat'));
  await caption('Chat', 'An AI support assistant — tap a suggestion or type how you feel');
  await wait(1800);
  const box = page.getByRole('textbox', { name: 'Type a message...', exact: true });
  const msg = 'I really want a drink right now';
  for (let i = 0; i < 3; i++) {
    await tapLocator(box); await wait(250);
    await page.keyboard.press('Control+A'); await page.keyboard.press('Backspace');
    await page.keyboard.type(msg, { delay: 40 });
    if ((await box.inputValue()) === msg) break;
  }
  await wait(300);
  await tapLocator(page.getByRole('button', { name: 'Send', exact: true }));
  await page.mouse.move(W / 2, 300);
  await caption('It replies in real time', 'For a craving, it offers a quick, optional check-in');
  await fastStart();
  await chip('Not nearby').waitFor({ timeout: 60000 });
  await wait(600);
  await fastEnd();
  await wait(1600);
  await scrollBy(520, 8);
  await wait(500);
  await caption('Quick check-in', 'A few taps tell the assistant what kind of support would help');
  await tapLocator(chip('Not nearby')); await wait(600);
  await tapLocator(chip('Medium')); await wait(600);
  await tapLocator(chip('Grounding')); await wait(800);
  await tapLocator(page.getByRole('button', { name: 'Submit', exact: true }).last());
  await caption('Personalised support', 'The answer is tailored to the check-in — skipping is always fine');
  await fastStart();
  await wait(1500);
  // Wait until the assistant's follow-up has arrived (the card's Submit button goes away).
  await page.getByRole('button', { name: 'Submit', exact: true })
    .waitFor({ state: 'detached', timeout: 60000 }).catch(() => {});
  await wait(5000);
  await fastEnd();
  await scrollBy(1500, 8);
  await wait(3800);
  mark('help');
  await tapLocator(tab('Help'));
  await caption('Help', 'Crisis lines, a personal safety plan and resources');
  await wait(2600);
  mark('profile');
  await tapLocator(tab('Profile'));
  await caption('Profile', 'Account, preferences and history');
  await wait(2200);

  // Outro
  mark('outro');
  await hideCaption();
  await card(`<h1>HealthMate</h1><p>Today · Trends · Live monitoring</p><p>Check-ins · Chat · Help</p>
    <p style="margin-top:18px;font-size:13.5px;opacity:.8">Fictional case P-014 · demo data</p>`, true);
  await wait(2600);
  mark('end');
} catch (e) {
  console.log('FAILED:', e.message.split('\n')[0]);
  await page.screenshot({ path: path.join(OUT, '_failure.png') });
  process.exitCode = 1;
} finally {
  recording = false;
  await captureLoop;
  // Duration list for ffmpeg's concat demuxer (last frame held 0.5 s).
  const lines = ['ffconcat version 1.0'];
  frames.forEach((f, i) => {
    const next = frames[i + 1];
    let dur = next ? Math.max(0.001, next.t - f.t) : 0.5;
    if (fastSpans.some(([a, b]) => f.t >= a && f.t < b)) dur /= FAST;
    lines.push(`file '${f.name}'`, `duration ${dur.toFixed(4)}`);
  });
  if (frames.length) lines.push(`file '${frames.at(-1).name}'`);
  fs.writeFileSync(path.join(OUT, 'frames.ffconcat'), lines.join('\n'));
  const span = frames.length ? frames.at(-1).t - frames[0].t : 0;
  console.log(`frames: ${frames.length}, span ${span.toFixed(1)} s, ${(frames.length / Math.max(span, 1)).toFixed(1)} fps, dir ${OUT}`);
  await browser.close();
}
