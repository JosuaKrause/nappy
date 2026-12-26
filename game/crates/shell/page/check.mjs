#!/usr/bin/env node
// Plays the shell's try-out page in a headless Chrome and holds it to what only a browser can show: keys and fingers, the
// store with a full and a broken save, the old game's files, sheets that come and do not, a surface that is taken away, a window
// that changes its size, and a fault. The page draws through the card, so what it says of pixels is said of the card too.
//
//   tools/game.sh page one_box
//   node game/crates/shell/page/check.mjs --browser /path/to/chrome [--profile <new folder>]
//
// It serves game/target/page/one_box itself, on a port the system gives. It needs nothing but Node 22 or later.
import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const USAGE = 'usage: node check.mjs [--help|-h] --browser CHROME [--profile FOLDER]';
const words = process.argv.slice(2), asked = {};
if (words.includes('--help') || words.includes('-h')) { console.log(USAGE); process.exit(0); }
while (words.length) {
  const name = words.shift(), value = words.shift();
  if (!['--browser', '--profile'].includes(name) || !value) { console.error(`check.mjs: not understood: ${name}\n${USAGE}`); process.exit(2); }
  asked[name.slice(2)] = value;
}
if (!asked.browser) { console.error(USAGE); process.exit(2); }

const root = join(dirname(fileURLToPath(import.meta.url)), '../../..');
const page = join(root, 'target/page/one_box');
const sheet = await readFile(join(root, '../icon.png'));
const KINDS = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm' };
const fetched = {};
const server = createServer(async (request, answer) => {
  const name = new URL(request.url, 'http://x').pathname.slice(1) || 'index.html';
  fetched[name] = (fetched[name] ?? 0) + 1;
  try {
    const body = name === 'sheet.png' || name === 'noise.png' ? sheet : await readFile(join(page, name.replaceAll('..', '')));
    answer.writeHead(200, { 'content-type': KINDS[name.split('.').pop()] ?? 'image/png', 'cache-control': 'no-store' }).end(body);
  } catch { answer.writeHead(404).end(); }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const at = `http://127.0.0.1:${server.address().port}/`;

const profile = asked.profile ?? (await mkdtemp(join(tmpdir(), 'nappy-shell-')));
const chrome = spawn(asked.browser, ['--headless=new', '--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader', '--use-angle=swiftshader',
  '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
let errors = '';
const debug = await new Promise((done, failed) => {
  chrome.once('error', failed);
  chrome.once('exit', () => failed(new Error(`Chrome ended: ${errors}`)));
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
  const { id, result, error } = JSON.parse(data);
  waiting.get(id)?.(error ? Promise.reject(new Error(error.message)) : result);
  waiting.delete(id);
});
let calls = 0;
const send = (method, params = {}) => new Promise((done) => { waiting.set(++calls, done); socket.send(JSON.stringify({ id: calls, method, params })); });
const ask = async (expression) => {
  const { result, exceptionDetails } = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
  if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
  return result.value;
};
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const until = async (expression, what, ms = 40000) => {
  for (const end = Date.now() + ms; Date.now() < end; await wait(50)) if (await ask(expression).catch(() => false)) return true;
  throw new Error(`waited in vain for ${what}; the page says ${await ask(says).catch(String)}`);
};
const says = 'document.getElementById("says").textContent';
const open = async (query = '') => {
  await send('Page.navigate', { url: `${at}?${query}` });
  await until(`location.search === ${JSON.stringify(query ? `?${query}` : '')} && ${says} !== "Loading the game"`, 'the first picture');
};
// Where the box is, in px of the page: the page's own picture is read in the same frame it is drawn in.
const box = () => ask(`new Promise((done) => requestAnimationFrame(() => {
  const gl = document.getElementById("picture").getContext("webgl2"), w = gl.drawingBufferWidth, h = gl.drawingBufferHeight, px = new Uint8Array(w * h * 4);
  gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, px);
  let n = 0, x = 0, y = 0;
  for (let i = 0; i < px.length; i += 4) if (px[i] > 200 && px[i + 1] > 150 && px[i + 2] < 110) { const p = i / 4; n++; x += p % w; y += h - 1 - Math.floor(p / w); }
  done(n ? [x / n / devicePixelRatio, y / n / devicePixelRatio] : null);
}))`);
// The color of one px of the picture, counted in the picture's px from its upper left corner, from the right where `x` is below zero.
const pixel = (x, y) => ask(`new Promise((done) => requestAnimationFrame(() => {
  const gl = document.getElementById("picture").getContext("webgl2"), px = new Uint8Array(4);
  gl.readPixels(${x} < 0 ? gl.drawingBufferWidth + ${x} : ${x}, gl.drawingBufferHeight - 1 - ${y}, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px);
  done([...px.slice(0, 3)]);
}))`);
const near = (seen, color) => color.every((part, at) => Math.abs(seen[at] - part) < 8);
const GROUND = [23, 23, 28];
// The box's color with red and blue changed over, as the patch that reads the copied canvas shows it.
const COPIED = [77, 191, 242];
const canvasSize = () => ask('[document.getElementById("picture").width, document.getElementById("picture").height]');
const saved = async (name) => {
  await ask(`document.getElementById("${name}").click()`);
  await until('window.savedFile', 'the file');
  return ask('(() => { const file = decodeURIComponent(savedFile.split(",")[1]); savedFile = ""; return file; })()');
};
// The log once it has `text` in it, or as it is after five seconds.
const logged = async (text) => {
  for (const end = Date.now() + 5000; ; await wait(100)) {
    const log = await saved('log');
    if (log.includes(text) || Date.now() > end) return log;
  }
};
const key = (type, code) => send('Input.dispatchKeyEvent', { type, code, key: code });

let wrong = 0;
const holds = (what, yes, seen = '') => { wrong += yes ? 0 : 1; console.log(`${yes ? 'ok  ' : 'FAIL'}  ${what}${yes ? '' : `: ${JSON.stringify(seen)}`}`); };
const cases = [
  async function keys() {
    await open();
    const from = await box();
    await key('rawKeyDown', 'ArrowRight');
    await wait(700);
    await ask('dispatchEvent(new Event("blur"))');
    await wait(100);
    const there = await box();
    holds('a held key moves the box', there[0] > from[0] + 60 && Math.abs(there[1] - from[1]) < 1, [from, there]);
    await wait(300);
    const later = await box();
    holds('a page that lost the keyboard lets go of the key', Math.abs(later[0] - there[0]) < 1, [there, later]);
    await key('keyUp', 'ArrowRight');
    const figures = JSON.parse(await saved('figures'));
    holds('the figures are saved as a file', figures.build === 'one box' && figures.steps > 15 && figures.pictures > 15 && figures.reached.first_picture_ms > 0, figures);
    console.log(`      first picture after ${figures.reached.first_picture_ms} ms, ${figures.work_a_picture_ms} ms of work a picture`);
  },
  async function an_upright_phone() {
    await send('Emulation.setDeviceMetricsOverride', { width: 400, height: 860, deviceScaleFactor: 2.5, mobile: true });
    await send('Emulation.setTouchEmulationEnabled', { enabled: true });
    await open();
    const size = await canvasSize();
    holds('the picture has the px of the screen', size[0] === 1000 && size[1] === 2150, size);
    await send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: 120, y: 300, id: 0 }] });
    await send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x: 280, y: 600, id: 0 }] });
    await wait(4500);
    const there = await box();
    await send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    holds('the box comes under the finger', Math.hypot(there[0] - 280, there[1] - 600) < 2, there);
    await send('Emulation.setTouchEmulationEnabled', { enabled: false });
    await send('Emulation.clearDeviceMetricsOverride');
  },
  async function the_store() {
    await open('save=one');
    await until('Object.keys(localStorage).length', 'the save');
    await open();
    holds('a text is there at the next visit', (await saved('log')).includes('kept one'));
    await ask('(() => { for (let size = 4e6; size >= 1; size = Math.floor(size / 2)) try { for (let i = 0; ; i++) localStorage.setItem("full" + size + i, "x".repeat(size)); } catch {} })()');
    await open('save=another-and-longer-one');
    const log = await logged('settled');
    holds('a full store says so and the game goes on', log.includes('settled') && log.includes('refused: Some') && (await box()) !== null, log);
    await ask('localStorage.clear()');
  },
  async function the_old_games_files() {
    await open('old=save.json');
    const nothing = await logged('old save.json');
    holds('no old game: nothing is read', nothing.includes('old save.json: None'), nothing);
    holds('and no database is left behind', (await ask('indexedDB.databases().then((all) => all.length)')) === 0);
    await ask(`new Promise((done, failed) => { const open = indexedDB.open("/userfs", 21); open.onerror = failed;
      open.onupgradeneeded = () => open.result.createObjectStore("FILE_DATA").createIndex("timestamp", "timestamp");
      open.onsuccess = () => { const all = open.result.transaction("FILE_DATA", "readwrite"), store = all.objectStore("FILE_DATA");
        for (const [name, contents] of [["save.json", new TextEncoder().encode('{"day": 3}')], ["broken.json", new Uint8Array([0xff, 0xfe, 0x7b])]])
          store.put({ timestamp: new Date(), mode: 33206, contents }, "/userfs/" + name);
        all.oncomplete = () => { open.result.close(); done(); }; }; })`);
    for (const [name, text] of [['save.json', 'Some("{\\"day\\": 3}")'], ['broken.json', 'None'], ['away.json', 'None']]) {
      await open(`old=${name}`);
      const log = await logged(`old ${name}`);
      holds(`the old game's ${name} is read as it is`, log.includes(`old ${name}: ${text}`), log);
    }
    await ask('new Promise((done) => { indexedDB.deleteDatabase("/userfs").onsuccess = done; }).then(() => 1)');
  },
  async function sheets_and_a_lost_surface() {
    await open('sheet=sheet.png&noise=noise.png');
    await until(`${says} === ""`, 'the sheet and the noise');
    const now = JSON.parse(await saved('figures'));
    holds('a sheet that came is counted as large as it is decoded, the noise too', now.sheets_held === 2 && now.sheets_megabytes > 0, now);
    const patches = async () => [await pixel(-24, 24), await pixel(-72, 24)];
    const drawn = await patches();
    holds('a sheet and the noise are drawn from', drawn.every((seen) => !near(seen, GROUND) && !near(seen, [0, 0, 0])), drawn);
    const before = [fetched['sheet.png'], fetched['noise.png']];
    await ask('(window.taker = document.getElementById("picture").getContext("webgl2").getExtension("WEBGL_lose_context")).loseContext()');
    await wait(300);
    await ask('taker.restoreContext()');
    await wait(700);
    const after = JSON.parse(await saved('figures'));
    holds('a surface that was taken away is built again with its sheets', after.surfaces_lost === 1 && after.sheets_held === 2 && fetched['sheet.png'] === before[0] + 1 && fetched['noise.png'] === before[1] + 1, [after, before, fetched]);
    holds('its kept picture and its programs are made again', (await box()) !== null);
    const again = await patches();
    holds('and the sheets are drawn from as before', again.every((seen, at) => near(seen, drawn[at])), [drawn, again]);
    holds('and the canvas is copied again', near(await pixel(10, 10), COPIED), await pixel(10, 10));
    await open('sheet=nowhere.png');
    const log = await logged('did not load');
    holds('a sheet that does not come is asked for twice, said, and stops nothing',
      fetched['nowhere.png'] === 2 && log.includes('nowhere.png did not load: the server answered 404') && (await box()) !== null, [fetched, log]);
    holds('and the page says what it waits for', (await ask(says)) === 'Loading the pictures', await ask(says));
  },
  async function a_window_that_changes_its_size() {
    await open();
    holds('a call that reads the canvas reads what was drawn before it', near(await pixel(10, 10), COPIED), await pixel(10, 10));
    await send('Emulation.setDeviceMetricsOverride', { width: 640, height: 360, deviceScaleFactor: 1.5, mobile: false });
    await wait(700);
    const size = await canvasSize(), there = await box();
    holds('the picture follows the window', size[0] === 960 && size[1] === 540 && there !== null && Math.hypot(there[0] - 180, there[1] - 180) < 2, [size, there]);
    holds('and the copy of the canvas is as large as it', near(await pixel(10, 10), COPIED), await pixel(10, 10));
    holds('with no fault of WebGL', (await ask('document.getElementById("picture").getContext("webgl2").getError()')) === 0);
    await send('Emulation.clearDeviceMetricsOverride');
  },
  async function a_fault() {
    await open('break=20');
    await until('document.getElementById("says").dataset.over', 'the fault');
    holds('a fault is said in one sentence', (await ask(says)).startsWith('Something in the game broke'), await ask(says));
    await ask('history.replaceState(null, "", "/"); dispatchEvent(new Event("pointerup"))');
    await until(`location.search === "" && ${says} === ""`, 'the new start');
    const log = await saved('log');
    holds('the next start knows of it, once', /fault at .*one_box\.rs:\d+:\d+ in one box: broken on purpose/.test(log) && !(await ask('localStorage.getItem("nappy-rust-fault")')), log);
  },
  async function a_page_without_its_code() {
    await send('Network.enable');
    await send('Network.setBlockedURLs', { urls: ['*page_bg.wasm*'] });
    await send('Page.navigate', { url: at });
    await until('document.getElementById("says").dataset.over', 'the sentence');
    holds('a game that does not load says so', (await ask(says)) === 'The game did not load: tap to try again.', await ask(says));
    await send('Network.setBlockedURLs', { urls: [] });
  },
];
try {
  await send('Page.enable');
  await send('Page.addScriptToEvaluateOnNewDocument', { source: 'HTMLAnchorElement.prototype.click = new Proxy(HTMLAnchorElement.prototype.click, { apply(own, link, args) { if (link.download) window.savedFile = link.href; else Reflect.apply(own, link, args); } });' });
  for (const one of cases) await one().catch((error) => holds(one.name.replaceAll('_', ' '), false, error.message));
} finally {
  chrome.removeAllListeners('exit');
  await Promise.race([send('Browser.close'), wait(2000)]).catch(() => {});
  chrome.kill();
  server.close();
  await wait(300);
  if (!asked.profile) await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
console.log(wrong ? `${wrong} WRONG` : 'OK');
process.exit(wrong ? 1 : 0);
