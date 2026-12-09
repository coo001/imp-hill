// Usage: node demo.js <base realm url> <phase: pre|post> <out dir> [round id]
// pre: home, submit page, edit the preview form, open the preview page.
// post: home after the Submit, the new warrior, a replay with frames.
// Records a video of the session (Playwright recordVideo) and screenshots.
const { chromium } = require(process.env.PLAYWRIGHT_CORE || 'playwright-core');
const [base, phase, out, roundId] = process.argv.slice(2);
const warrior = ';name Lantern Clear\nSPL 0, }1\nMOV.I @2, >-1\nDJN.F -1, }-2';
const pause = (ms) => new Promise((r) => setTimeout(r, ms));
(async () => {
  const browser = await chromium.launch({ channel: 'chrome', headless: true });
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 800 }, recordVideo: { dir: out + '/video-' + phase, size: { width: 1280, height: 800 } } });
  const page = await ctx.newPage();
  const go = async (p) => { await page.goto(base + p, { waitUntil: 'networkidle' }); await pause(1500); };
  const scroll = async () => { for (let i = 0; i < 6; i++) { await page.mouse.wheel(0, 350); await pause(500); } };
  if (phase === 'pre') {
    await go('');
    await page.screenshot({ path: out + '/1-home.png', fullPage: true });
    await scroll();
    await go(':starter/t/28');
    await go(':starter/t/57');
    await go(':submit');
    await page.screenshot({ path: out + '/2-submit.png', fullPage: true });
    const forms = await page.$$('form.gno-form');
    const ta = await forms[0].$('textarea');
    await ta.fill('');
    await ta.type(warrior, { delay: 15 });
    await pause(800);
    const btn = await forms[0].$('button, input[type=submit]');
    await Promise.all([page.waitForNavigation({ waitUntil: 'networkidle' }), btn.click()]);
    await pause(1500);
    console.log('preview url', page.url());
    const txt = await page.innerText('body');
    for (const re of [/If you submit now:[^\n]*/, /Expected cost of this Submit:[^\n]*/, /Score \d+/]) console.log((txt.match(re) || ['MISSING ' + re])[0]);
    const f = await page.$$('form.gno-form');
    for (const form of f) {
      const vals = await form.$$eval('textarea, input[type=text], input:not([type])', (els) => els.map((e) => e.name + '=' + JSON.stringify(e.value)));
      console.log('form', vals.join(' | '));
    }
    await page.screenshot({ path: out + '/3-preview.png', fullPage: true });
    await scroll();
  } else {
    await go('');
    await page.screenshot({ path: out + '/4-home-after.png', fullPage: true });
    const txt = await page.innerText('body');
    console.log((txt.match(/Recent challenges[\s\S]{0,300}/) || [''])[0]);
    await scroll();
    await go(':b/' + roundId);
    await page.screenshot({ path: out + '/5-round.png', fullPage: true });
    for (const k of [0, 10, 20]) await go(':b/' + roundId + '/t/' + k);
    await go(':b/' + roundId + '/t/800');
    const t2 = await page.innerText('body');
    console.log((t2.match(/Core at cycle \d+ of \d+[^\n]*/) || ['MISSING frame'])[0]);
    await page.screenshot({ path: out + '/6-round-end.png', fullPage: true });
  }
  await ctx.close();
  await browser.close();
})();
