// Runtime check of the patient Monitor (Today/Trends) fixture stream in the
// real web build. Creates a throwaway local account, opens the Monitor tab
// with ?stream=fixture and records what the UI shows over time.
//
// Usage: PLAYWRIGHT_CORE=<path> node tool/verify_patient_stream.mjs
//        (APP_URL default http://localhost:5050; screenshots -> screenshots/stream)

import { createRequire } from 'node:module';
import fs from 'node:fs';
import path from 'node:path';

const require = createRequire(import.meta.url);
const { chromium } = require(process.env.PLAYWRIGHT_CORE ?? 'playwright-core');

const APP_URL = process.env.APP_URL ?? 'http://localhost:5050';
const OUT_DIR = path.resolve(process.env.OUT_DIR ?? 'screenshots/stream');
fs.mkdirSync(OUT_DIR, { recursive: true });

const browser = await chromium.launch({ channel: 'chrome' });
const context = await browser.newContext({ viewport: { width: 412, height: 915 }, deviceScaleFactor: 2 });
const page = await context.newPage();
const errors = [];
page.on('pageerror', (e) => errors.push(String(e)));
page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text().slice(0, 400)); });

const t0 = Date.now();
const el = () => ((Date.now() - t0) / 1000).toFixed(1).padStart(6);
const log = (...a) => console.log(`[${el()}s]`, ...a);
let n = 0;
const shot = async (name) => {
  await page.mouse.move(0, 0);
  const f = path.join(OUT_DIR, `${String(++n).padStart(2, '0')}_${name}.png`);
  await page.screenshot({ path: f });
  log('screenshot', path.basename(f));
};
const button = (name, exact = false) => page.getByRole('button', { name, exact });
const visible = (t) => page.locator(`[aria-label*="${t}"]`).or(page.getByText(t)).first();

async function typeInto(label, value) {
  const box = page.getByRole('textbox', { name: label, exact: true });
  for (let i = 0; i < 3; i++) {
    await box.click(); await page.waitForTimeout(250);
    await page.keyboard.press('Control+A'); await page.keyboard.press('Backspace');
    await page.keyboard.type(value, { delay: 15 });
    if ((await box.inputValue()) === value) return;
  }
  throw new Error(`could not type into ${label}`);
}

// All visible semantics text (Flutter web renders text into aria-labels / spans).
async function uiText() {
  return page.evaluate(() => {
    const out = [];
    for (const e of document.querySelectorAll('flt-semantics-host *')) {
      const l = e.getAttribute('aria-label');
      if (l) out.push(l);
      if (e.children.length === 0 && e.textContent.trim()) out.push(e.textContent.trim());
    }
    return [...new Set(out)].join(' | ');
  });
}
// Tap at CSS-pixel coordinates (Flutter segmented buttons are not exposed by text).
const tapAt = (x, y) => page.mouse.click(x, y);
async function state() {
  const t = await uiText();
  const asOf = t.match(/As of [^|]*?(\d\d:\d\d:\d\d) IST/)?.[1] ?? t.match(/Latest recorded data[^|]*/)?.[0];
  const win = t.match(/10-s estimate · (\d\d:\d\d:\d\d)–(\d\d:\d\d:\d\d)/);
  const hrIdx = t.indexOf('Heart rate');
  const big = hrIdx >= 0 ? t.slice(hrIdx).match(/\b(\d{2,3}\.\d)\b/)?.[1] : undefined;
  const minute = t.match(/Minute median ([\d.]+) bpm · (\d\d:\d\d)–(\d\d:\d\d)/);
  const skin = t.match(/Skin-surface temp[^|]*?([\d.]+)[^|]*?°C/);
  return { asOf, win: win?.[2], hr10: big, minute: minute ? `${minute[1]}@${minute[3]}` : undefined, skin: skin?.[1], text: t };
}

try {
  log('open app with ?stream=fixture');
  await page.goto(`${APP_URL}/?stream=fixture`);
  await button('Sign in').waitFor({ timeout: 30000 });
  await button('Create an account').click();
  await page.getByRole('textbox', { name: 'Full name' }).waitFor();
  const email = `stream.demo.${Date.now()}@example.test`;
  await typeInto('Full name', 'Stream Check');
  await typeInto('Email', email);
  await typeInto('Password', 'Recovery!2026');
  await typeInto('Confirm password', 'Recovery!2026');
  await button('Create Account').click();
  await visible('Alcohol Use Screening').waitFor({ timeout: 30000 });
  await page.getByText('2–4 times/month').click();
  await page.getByText('3–4').first().click();
  await page.getByText('Less than monthly').click();
  await page.mouse.wheel(0, 1500);
  await button('Complete Setup').click();
  await page.getByRole('tab', { name: 'Monitor', exact: true }).waitFor({ timeout: 30000 });

  log('open Monitor tab');
  await page.getByRole('tab', { name: 'Monitor', exact: true }).click();
  await visible('Case P-014').waitFor({ timeout: 20000 });
  let s = await state();
  log('INITIAL', JSON.stringify({ ...s, text: undefined }));
  if (!/74\.9/.test(s.text)) log('WARN: m4319 minute median 74.9 not found');
  fs.writeFileSync(path.join(OUT_DIR, 'ui_text_opening.txt'), s.text);
  await shot('today_opening');

  log('observe 1x for 65 s (no interaction)');
  const samples = [];
  for (let i = 0; i <= 13; i++) {
    s = await state();
    samples.push(s);
    log('t', JSON.stringify({ asOf: s.asOf, win: s.win, hr10: s.hr10, minute: s.minute, skin: s.skin }));
    if (i === 3) await shot('today_live_20s');
    if (i < 13) await page.waitForTimeout(5000);
  }
  await shot('today_after_minute');
  const wins = [...new Set(samples.map((x) => x.win))];
  const mins = [...new Set(samples.map((x) => x.minute))];
  log(`distinct 10-s windows seen: ${wins.length} ${JSON.stringify(wins)}`);
  log(`distinct minute summaries seen: ${mins.length} ${JSON.stringify(mins)}`);

  log('Today -> Trends -> Today');
  const before = (await state()).asOf;
  await page.getByRole('tab', { name: 'Trends' }).click();
  await page.waitForTimeout(1500);
  await shot('trends_24h');
  await tapAt(332, 132); // "Course" segment
  await page.waitForTimeout(1200);
  await shot('trends_course');
  await tapAt(79, 132); // "1 h" segment
  await page.waitForTimeout(500);
  await tapAt(180, 173); // "Movement" chip
  await page.waitForTimeout(1200);
  await shot('trends_1h_movement');
  await page.waitForTimeout(6000);
  await page.getByRole('tab', { name: 'Today' }).click();
  await page.waitForTimeout(1000);
  const after = await state();
  log(`asOf before Trends ${before} -> after return ${after.asOf}`);

  log('background policy: hide tab for 15 s');
  const pre = (await state()).asOf;
  const other = await context.newPage();
  await other.goto('about:blank');
  await other.bringToFront();
  await page.evaluate(() => document.visibilityState).then((v) => log('visibilityState while away:', v));
  await other.waitForTimeout(15000);
  await page.bringToFront();
  await other.close();
  await page.waitForTimeout(1500);
  log(`asOf before hide ${pre} -> after return ${(await state()).asOf}`);

  log('presenter: long-press title, 6x, start at 08:13');
  const title = page.getByText('Monitor', { exact: true }).first();
  const box = await title.boundingBox();
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
  await page.mouse.down(); await page.waitForTimeout(900); await page.mouse.up();
  await visible('Presenter playback').waitFor({ timeout: 5000 });
  await shot('presenter_sheet');
  await button('6×').click();
  await button('Start at 08:13').click();
  await page.keyboard.press('Escape');
  await page.waitForTimeout(500);
  const seq = [];
  for (let i = 0; i < 9; i++) {
    const st = await state();
    if (seq.at(-1) !== st.minute) seq.push(st.minute);
    if (i === 4) await shot('today_6x_progression');
    await page.waitForTimeout(5000);
  }
  log('6x minute-median sequence:', JSON.stringify(seq));

  log('reset to 08:00');
  await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
  await page.mouse.down(); await page.waitForTimeout(900); await page.mouse.up();
  await button('1×').click();
  await button('Reset to 08:00').click();
  await page.keyboard.press('Escape');
  await page.waitForTimeout(1000);
  log('after reset', JSON.stringify({ ...(await state()), text: undefined }));
  await shot('today_after_reset');
} catch (e) {
  log('FAILED:', e.message);
  await shot('failure');
  process.exitCode = 1;
} finally {
  log('console/page errors:', errors.length ? errors : 'none');
  await browser.close();
}
