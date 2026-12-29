#!/usr/bin/env node
// Opens the page of the new game in a headless Chrome, walks her by keys, keeps pictures and says how long the start took.
//
//   tools/game.sh page
//   node game/crates/the-game/page/look.mjs --browser /path/to/chrome --picture door.png
//
// It serves game/target/page/game itself (serve.mjs), on a port the system gives. `tools/game.sh shot` takes its picture.
import { spawn } from 'node:child_process';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { everyRunDraws, servePage } from './serve.mjs';

// The steps of the game, thirty to a second (game/crates/shell, STEPS_A_SECOND), which --game-time counts.
const STEPS_A_SECOND = 30;

const USAGE = `usage: node look.mjs --browser CHROME [options]

  --page FOLDER        the built page; game/target/page/game where it is left out
  --query WORDS        what stands behind ? in the address: "daylight=0.1&at=700,1000"; without a seed= in it the city is
                       4242, so that two pictures are of one place. With starttimes=1 the line of the
                       start's seconds is held to what it owes: there before she walks, gone after, its file printed
  --size WIDTHxHEIGHT  the window in px of the page; 1280x720 where it is left out
  --ratio NUMBER       px of the picture for each px of the page; 1 where it is left out
  --touch              a phone: the page is told of a touchscreen
  --walk KEYS          keys held one after another, each with its milliseconds, two at once with a + between them:
                       "ArrowLeft:800,ArrowUp+ArrowRight:400"; aslant she slides along houses and gets far. Stand:500 holds none,
                       and ShiftLeft beside an arrow is a run.
                       Space, Enter, Escape and the keys of the debug view (KeyM, KeyP, KeyB, Digit1 to Digit7) are pressed for
                       a moment, and Tap@640@300:500 is a tap or a click on that place
                       of the page, each followed by its milliseconds
  --game-time          the times of --walk are counted in the game's own steps, so that a busy machine walks her as far as a
                       quiet one, and the last keys stay held for the picture
  --bare               the pictures show the game alone, without the page's own lines and links
  --each FILE          a picture after each of them, FILE-01.png and on
  --long FILE.json     what each picture of the walk that took over 50 ms was busy with, and the browser's whole trace of
                       it in FILE.json, which chrome://tracing shows
  --first FILE.png     the picture before the walk
  --picture FILE.png   the picture after the walk
  --slow               10 Mbit/s and a processor four times slower, as the old page's start was measured
  --card               drawn by this machine's graphics card where the browser has one, and else by the processor. Under
                       WSL Mesa's d3d12 driver (seen in 26.2.4) waits for a lock of its own and stands still in
                       some runs, whatever the page is
  --log                prints the page's log as well`;
const refuse = (what) => { console.error(`look.mjs: ${what}\n${USAGE}`); process.exit(2); };
const TAKE_A_VALUE = ['--browser', '--page', '--query', '--size', '--ratio', '--walk', '--first', '--picture', '--each', '--long'];
const TAKE_NONE = ['--touch', '--slow', '--card', '--log', '--game-time', '--bare'];
const words = process.argv.slice(2), asked = {};
if (words.includes('--help') || words.includes('-h')) { console.log(USAGE); process.exit(0); }
while (words.length) {
  const name = words.shift();
  if (TAKE_NONE.includes(name)) asked[name.slice(2)] = true;
  else if (TAKE_A_VALUE.includes(name) && words.length) asked[name.slice(2)] = words.shift();
  else refuse(`not understood: ${name}`);
}
if (!asked.browser) refuse('--browser is missing');
const size = /^(\d+)x(\d+)$/.exec(asked.size ?? '1280x720') ?? refuse(`no size: ${asked.size}`);
const [width, height] = [Number(size[1]), Number(size[2])];
const ratio = Number(asked.ratio ?? 1);
if (!(ratio > 0)) refuse(`no ratio: ${asked.ratio}`);
const walk = (asked.walk ?? '').split(',').filter(Boolean).map((one) => {
  const [named, ms] = one.split(':'), keys = named.split('+');
  const tap = /^Tap@(\d+)@(\d+)$/.exec(named);
  if (tap && Number(ms) > 0) return { keys: [], tap: [Number(tap[1]), Number(tap[2])], ms: Number(ms) };
  if (/^(Space|Enter|Escape|Key[MPB]|Digit[1-7])$/.test(named) && Number(ms) > 0) return { keys, isBrief: true, ms: Number(ms) };
  return (named === 'Stand' || keys.every((key) => /^(Arrow(Left|Right|Up|Down)|ShiftLeft)$/.test(key))) && Number(ms) > 0 ? { keys: named === 'Stand' ? [] : keys, ms: Number(ms) } : refuse(`no key with its time: ${one}`);
});

const CITY = 4242;
const page = asked.page ?? join(dirname(fileURLToPath(import.meta.url)), '../../../target/page/game');
let sent = 0;
const server = await servePage(page, { onSent: (bytes) => { sent += bytes; } });

// Two pictures more than 50 ms apart, and what the page's own thread did between them: how long it was at work, and the
// three longest things of it. Where it did little, the picture waited for another program of the browser or of the machine.
const tellTheLong = (trace) => {
  const fires = trace.filter((one) => one.name === 'FireAnimationFrame').sort((a, b) => a.ts - b.ts);
  const main = fires[0] && trace.filter((one) => one.pid === fires[0].pid && one.tid === fires[0].tid && one.ph === 'X' && one.dur > 2000);
  const long = fires.map((one, line) => [one.ts, fires[line + 1]?.ts]).filter(([from, to]) => to - from > 50000);
  console.log(`${fires.length} pictures walked, ${long.length} of them over 50 ms`);
  for (const [from, to] of long) {
    const within = main.filter((one) => one.ts >= from - 100 && one.ts < to);
    const tasks = within.filter((one) => /RunTask/.test(one.name));
    const sum = (key) => (tasks.reduce((all, one) => all + (one[key] ?? 0), 0) / 1000).toFixed(0);
    const things = within.filter((one) => !/RunTask/.test(one.name)).sort((a, b) => b.dur - a.dur).slice(0, 3);
    console.log(`  after ${((from - fires[0].ts) / 1e6).toFixed(1)} s ${((to - from) / 1000).toFixed(0)} ms: the page at work ${sum('dur')} ms, ${sum('tdur')} of them on a processor; ${things.map((one) => `${one.name} ${(one.dur / 1000).toFixed(0)}`).join(', ')}`);
  }
};

const profile = await mkdtemp(join(tmpdir(), 'nappy-look-'));
const drawn = asked.card ? ['--use-angle=gl-egl', '--ignore-gpu-blocklist'] : ['--enable-unsafe-swiftshader', '--use-angle=swiftshader'];
const chrome = spawn(asked.browser, ['--headless=new', '--no-sandbox', '--disable-dev-shm-usage', ...drawn, '--remote-debugging-port=0',
  `--user-data-dir=${profile}`, '--no-first-run', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
let failed = true;
try {
  let errors = '';
  const debug = await new Promise((done, broke) => {
    chrome.once('error', broke);
    chrome.once('exit', () => broke(new Error(`Chrome ended: ${errors}`)));
    chrome.stderr.on('data', (text) => {
      errors += text;
      const found = errors.match(/ws:\/\/[^/]+/);
      if (found) done(found[0].replace('ws:', 'http:'));
    });
  });
  const [target] = (await (await fetch(`${debug}/json/list`)).json()).filter((one) => one.type === 'page');
  const socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((done) => socket.addEventListener('open', done, { once: true }));
  const waiting = new Map(), trace = [];
  let traced;
  socket.addEventListener('message', ({ data }) => {
    const { id, result, error, method, params } = JSON.parse(data);
    if (method === 'Runtime.exceptionThrown') console.error(params.exceptionDetails.exception?.description ?? params.exceptionDetails.text);
    if (method === 'Tracing.dataCollected') trace.push(...params.value);
    if (method === 'Tracing.tracingComplete') traced();
    if (method === 'Runtime.consoleAPICalled') console.error(params.args.map((one) => one.value ?? one.description).join(' '));
    if (!id) return;
    const { done, broke } = waiting.get(id);
    waiting.delete(id);
    error ? broke(new Error(error.message)) : done(result);
  });
  let calls = 0;
  const send = (method, params = {}) => new Promise((done, broke) => { waiting.set(++calls, { done, broke }); socket.send(JSON.stringify({ id: calls, method, params })); });
  const ask = async (expression) => {
    const { result, exceptionDetails } = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
    if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
    return result.value;
  };
  const wait = (ms) => new Promise((done) => setTimeout(done, ms));
  const says = 'document.getElementById("says").textContent';

  const saved = async (link) => {
    // The page hands a file over by clicking a link of its own: its address is the file.
    const address = await ask(`new Promise((done) => {
      const click = HTMLAnchorElement.prototype.click;
      HTMLAnchorElement.prototype.click = function () { HTMLAnchorElement.prototype.click = click; done(this.href); };
      document.getElementById(${JSON.stringify(link)}).dispatchEvent(new MouseEvent('click', { cancelable: true }));
    })`);
    return decodeURIComponent(address.slice(address.indexOf(',') + 1));
  };

  await send('Runtime.enable');
  await send('Emulation.setDeviceMetricsOverride', { width, height, deviceScaleFactor: ratio, mobile: Boolean(asked.touch) });
  if (asked.touch) await send('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });
  if (asked.slow) {
    await send('Network.enable');
    await send('Network.emulateNetworkConditions', { offline: false, latency: 40, downloadThroughput: 1.25e6, uploadThroughput: 1.25e6 });
    await send('Emulation.setCPUThrottlingRate', { rate: 4 });
  }
  const from = Date.now();
  const told = [];
  await send('Page.addScriptToEvaluateOnNewDocument', { source: everyRunDraws(CITY) });
  await send('Page.navigate', { url: `${server.address}/?${asked.query ?? ''}` });
  for (;;) {
    const now = await ask(says).catch(() => null);
    if (now !== null && now !== told.at(-1)?.now) told.push({ now, at: Date.now() - from });
    if (now === '') { told.at(-1).now = 'the first picture is whole'; break; }
    if (now && (/broke|did not load/.test(now) || Date.now() - from > 180000)) {
      const kept = await ask('JSON.stringify(Object.entries(localStorage))').catch(String);
      // A page that broke hands over no file any more.
      const log = await Promise.race([saved('log').catch(String), wait(5000).then(() => 'no log')]);
      throw new Error(`the page says: ${now}\n  and has kept ${kept}\n  after ${told.map((one) => `${(one.at / 1000).toFixed(1)} s ${one.now}`).join(', ')}\n${log}`);
    }
    await wait(20);
  }
  const keepThePicture = async (file) => {
    if (asked.bare) await ask(`void (document.getElementById('bare') ?? document.head.insertAdjacentHTML('beforeend', '<style id="bare">#files,#newer{display:none!important}</style>'))`);
    const { data } = await send('Page.captureScreenshot', { format: 'png' });
    await writeFile(file, Buffer.from(data, 'base64'));
  };
  const startLine = () => ask('document.getElementById("nappy-start-times").checkVisibility() && document.getElementById("start-times").textContent');
  // With --game-time the walk's times count from here, from when she can walk.
  if (!asked['game-time']) await wait(400);
  // As try.mjs counts it, which holds the page to a bound: what was asked for before the picture from which she can walk
  // with no more loading. The title stands before that, while the day's pictures come.
  let reached;
  const outOfTime = Date.now() + 60000;
  while (!(reached = JSON.parse(await saved('figures')).reached.she_can_walk_ms)) {
    if (Date.now() > outOfTime) throw new Error('the pictures of the day do not come: she cannot walk after 60 s at the title');
    await wait(50);
  }
  told.push({ now: '', at: reached });
  const downloaded = await ask(`Object.values(Object.fromEntries([...performance.getEntriesByType('navigation'), ...performance.getEntriesByType('resource')]
    .filter((one) => one.startTime <= ${reached}).map((one) => [one.name, one.encodedBodySize]))).reduce((all, one) => all + one, 0)`);
  if (asked.first) await keepThePicture(asked.first);
  const asksForStartTimes = (asked.query ?? '').split('&').includes('starttimes=1');
  const line = await startLine();
  if (asksForStartTimes !== /^Since the page opened: city [0-9.]+ s, walking [0-9.]+ s$/.test(line)) throw new Error(`the line of the start's seconds: ${line}`);
  if (line) console.log(`${line}\n${await saved('save-start-times')}`);
  if (asked.long) await send('Tracing.start', { transferMode: 'ReportEvents', traceConfig: { includedCategories: ['devtools.timeline', 'toplevel', 'blink.user_timing', 'v8', 'disabled-by-default-v8.gc', 'gpu'] } });
  // The figures are handed over at the next picture, so a page that draws none never answers.
  const steps = async () => {
    let late;
    const none = new Promise((_, broke) => { late = setTimeout(() => broke(new Error('the game stands frozen: no picture for 60 s')), 60000); });
    try {
      return JSON.parse(await Promise.race([saved('figures'), none])).steps;
    } finally { clearTimeout(late); }
  };
  // With --game-time, the step of the game each entry of the walk ends at.
  let due = asked['game-time'] ? await steps() : 0;
  for (const [at, { keys, ms, tap, isBrief }] of walk.entries()) {
    const press = (type) => Promise.all(keys.map((key) => send('Input.dispatchKeyEvent', { type, key: key === 'Space' ? ' ' : key.replace('ShiftLeft', 'Shift'), code: key })));
    await press('keyDown');
    if (tap && asked.touch) {
      await send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: tap[0], y: tap[1] }] });
      await wait(80);
      await send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    } else if (tap) {
      for (const type of ['mousePressed', 'mouseReleased']) await send('Input.dispatchMouseEvent', { type, x: tap[0], y: tap[1], button: 'left', clickCount: 1 });
    }
    if (isBrief) {
      await wait(80);
      await press('keyUp');
    }
    if (asked['game-time']) {
      due += (ms * STEPS_A_SECOND) / 1000;
      while ((await steps()) < Math.round(due)) await wait(10);
    } else await wait(ms);
    if (asked.each) await keepThePicture(`${asked.each}-${String(at + 1).padStart(2, '0')}.png`);
    // Held into the picture, so that she is mid-stride in it as in the old game's.
    if (!isBrief && !(asked['game-time'] && at === walk.length - 1)) await press('keyUp');
  }
  if (asked.long) {
    const all = new Promise((done) => { traced = done; });
    await send('Tracing.end');
    await all;
    await writeFile(asked.long, JSON.stringify({ traceEvents: trace }));
    tellTheLong(trace);
  }
  if (asked.picture) await keepThePicture(asked.picture);
  // Keys held for less than a busy machine takes for a picture walk her nowhere, so only a longer walk is held to it.
  if (walk.reduce((all, { ms, keys }) => all + (keys[0]?.startsWith('Arrow') ? ms : 0), 0) >= 1000) {
    for (let tries = 0; await startLine(); tries++) {
      if (tries === 50) throw new Error('she walks and the line of the start is still there');
      await wait(100);
    }
  }
  for (const { now, at } of told) console.log(`${(at / 1000).toFixed(1)} s  ${now || 'she can walk'}`);
  console.log(`${(downloaded / 1e6).toFixed(2)} MB downloaded before she can walk, ${(sent / 1e6).toFixed(2)} MB in all`);
  if (asked.slow) {
    const came = await ask(`[...performance.getEntriesByType('paint'), ...performance.getEntriesByType('resource')]
      .map((one) => (one.startTime / 1000).toFixed(1) + ' to ' + ((one.startTime + one.duration) / 1000).toFixed(1) + ' s  ' + one.name.split('/').pop()).join('\\n')`);
    console.log(came);
  }
  console.log(await saved('figures'));
  if (asked.log) console.log(await saved('log'));
  failed = false;
} catch (why) {
  console.error(`look.mjs: ${why.message}`);
} finally {
  chrome.kill();
  await new Promise((done) => (chrome.exitCode !== null || chrome.signalCode ? done() : chrome.once('exit', done)));
  server.close();
  await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
process.exit(failed ? 1 : 0);
