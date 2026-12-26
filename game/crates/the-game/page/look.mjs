#!/usr/bin/env node
// Opens the page of the new game in a headless Chrome, walks her by keys, keeps pictures and says how long the start took.
//
//   tools/game.sh page
//   node game/crates/the-game/page/look.mjs --browser /path/to/chrome --picture door.png
//
// It serves game/target/page/game itself, compressed as GitHub's pages are, on a port the system gives.
import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { gzipSync } from 'node:zlib';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const USAGE = `usage: node look.mjs --browser CHROME [options]

  --query WORDS        what stands behind ? in the address: "daylight=0.1&at=700,1000"
  --size WIDTHxHEIGHT  the window in px of the page; 1280x720 where it is left out
  --ratio NUMBER       px of the picture for each px of the page; 1 where it is left out
  --touch              a phone: the page is told of a touchscreen
  --walk KEYS          keys held one after another, each with its milliseconds: "ArrowLeft:800,ArrowUp:400"
  --picture FILE.png   the picture after the walk
  --slow               10 Mbit/s and a processor four times slower, as the old page's start was measured
  --card               drawn by this machine's graphics card where the browser has one, and else by the processor
  --log                prints the page's log as well`;
const refuse = (what) => { console.error(`look.mjs: ${what}\n${USAGE}`); process.exit(2); };
const TAKE_A_VALUE = ['--browser', '--query', '--size', '--ratio', '--walk', '--picture'];
const TAKE_NONE = ['--touch', '--slow', '--card', '--log'];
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
  const [key, ms] = one.split(':');
  return /^Arrow(Left|Right|Up|Down)$/.test(key) && Number(ms) > 0 ? { key, ms: Number(ms) } : refuse(`no key with its time: ${one}`);
});

const page = join(dirname(fileURLToPath(import.meta.url)), '../../../target/page/game');
const KINDS = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm', json: 'application/json', txt: 'text/plain' };
const packed = new Map();
let sent = 0;
const server = createServer(async (request, answer) => {
  const name = new URL(request.url, 'http://x').pathname.slice(1) || 'index.html';
  try {
    const kind = KINDS[name.split('.').pop()];
    const file = await readFile(join(page, name.replaceAll('..', '')));
    if (kind && !packed.has(name)) packed.set(name, gzipSync(file));
    const body = packed.get(name) ?? file;
    sent += body.length;
    answer.writeHead(200, { 'content-type': kind ?? 'image/png', 'cache-control': 'no-store', ...(kind && { 'content-encoding': 'gzip' }) }).end(body);
  } catch { answer.writeHead(404).end(); }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));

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
  const waiting = new Map();
  socket.addEventListener('message', ({ data }) => {
    const { id, result, error, method, params } = JSON.parse(data);
    if (method === 'Runtime.exceptionThrown') console.error(params.exceptionDetails.exception?.description ?? params.exceptionDetails.text);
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
  await send('Page.navigate', { url: `http://127.0.0.1:${server.address().port}/?${asked.query ?? ''}` });
  for (;;) {
    const now = await ask(says).catch(() => null);
    if (now !== null && now !== told.at(-1)?.now) told.push({ now, at: Date.now() - from });
    if (now === '') break;
    if (now && (/broke|did not load/.test(now) || Date.now() - from > 180000)) {
      const kept = await ask('JSON.stringify(Object.entries(localStorage))').catch(String);
      throw new Error(`the page says: ${now}\n  and has kept ${kept}`);
    }
    await wait(20);
  }
  const downloaded = sent;
  await wait(400);
  for (const { key, ms } of walk) {
    const press = (type) => send('Input.dispatchKeyEvent', { type, key, code: key });
    await press('keyDown');
    await wait(ms);
    await press('keyUp');
  }
  if (asked.picture) {
    const { data } = await send('Page.captureScreenshot', { format: 'png' });
    await writeFile(asked.picture, Buffer.from(data, 'base64'));
  }
  for (const { now, at } of told) console.log(`${(at / 1000).toFixed(1)} s  ${now || 'she can walk'}`);
  console.log(`${(downloaded / 1e6).toFixed(2)} MB downloaded until then, ${(sent / 1e6).toFixed(2)} MB in all`);
  if (asked.slow) {
    const came = await ask(`[...performance.getEntriesByType('paint'), ...performance.getEntriesByType('resource')]
      .map((one) => (one.startTime / 1000).toFixed(1) + ' to ' + ((one.startTime + one.duration) / 1000).toFixed(1) + ' s  ' + one.name.split('/').pop()).join('\\n')`);
    console.log(came);
  }
  const saved = async (link) => {
    // The page hands a file over by clicking a link of its own: its address is the file.
    const address = await ask(`new Promise((done) => {
      const click = HTMLAnchorElement.prototype.click;
      HTMLAnchorElement.prototype.click = function () { HTMLAnchorElement.prototype.click = click; done(this.href); };
      document.getElementById(${JSON.stringify(link)}).dispatchEvent(new MouseEvent('click', { cancelable: true }));
    })`);
    return decodeURIComponent(address.slice(address.indexOf(',') + 1));
  };
  console.log(await saved('figures'));
  if (asked.log) console.log(await saved('log'));
  failed = false;
} catch (why) {
  console.error(`look.mjs: ${why.message}`);
} finally {
  chrome.kill();
  await new Promise((done) => (chrome.exitCode !== null || chrome.signalCode ? done() : chrome.once('exit', done)));
  server.close();
  server.closeAllConnections();
  await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
process.exit(failed ? 1 : 0);
