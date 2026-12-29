#!/usr/bin/env node
// Plays the shell's try-out page in a headless Chrome and holds it to what only a browser can show: keys and fingers, the
// store with a full and a broken save, the old game's files, sheets that come and do not, a surface that is taken away and one
// that stays away, a window that changes its size, another script's error, and a fault. The page draws through the card, so
// what it says of pixels is said of the card too.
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
import { crc32, deflateSync } from 'node:zlib';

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
// The form of the database the old game's web page keeps its save in, as one was read from it.
const [oldDatabase] = JSON.parse(await readFile(join(root, 'recordings/shell/old-database.json'), 'utf8'));
// A picture wider than any card takes: 20,000 px by 1, of one gray.
const wide = (() => {
  const chunk = (name, data) => {
    const body = Buffer.concat([Buffer.from(name), data]), out = Buffer.alloc(body.length + 8);
    out.writeUInt32BE(data.length, 0);
    body.copy(out, 4);
    out.writeUInt32BE(crc32(body), body.length + 4);
    return out;
  };
  const head = Buffer.alloc(13);
  head.writeUInt32BE(20000, 0);
  head.writeUInt32BE(1, 4);
  head.set([8, 0, 0, 0, 0], 8);
  return Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 13, 10, 26, 10]), chunk('IHDR', head), chunk('IDAT', deflateSync(Buffer.concat([Buffer.from([0]), Buffer.alloc(20000, 128)]))), chunk('IEND', Buffer.alloc(0))]);
})();
const KINDS = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm' };
const fetched = {};
// What the server takes and never answers, and another version of the page it has instead of the one the browser holds:
// for the page's own question alone, for a visit as well, or by turns: `turns` says for each request in order whether it is
// the newer one's, and goes round.
let isSilentOn = '', newer = null;
const isNewerHere = (request) => {
  if (!newer) return false;
  if (newer.turns) return newer.turns[newer.asked++ % newer.turns.length];
  return newer.isVisited || request.headers['sec-fetch-dest'] !== 'document';
};
const NAMES = '<script type="application/json" id="names">';
const server = createServer(async (request, answer) => {
  const name = new URL(request.url, 'http://x').pathname.slice(1) || 'index.html';
  fetched[name] = (fetched[name] ?? 0) + 1;
  if (name === 'never.png' || name === isSilentOn) return;
  if (name === 'index.html' && isNewerHere(request)) {
    const text = newer.isAnotherGames ? '<!DOCTYPE html><title>another game</title>' : await readFile(join(page, name), 'utf8');
    return answer.writeHead(200, { 'content-type': 'text/html', 'cache-control': 'no-store' }).end(text.replace(`${NAMES}{}`, `${NAMES}{"index.html":"newer"}`));
  }
  // One that answers while the page itself stands still.
  if (name === 'late.png') await wait(2000);
  // A line that falls silent in the middle of a sheet, and a slow one on which it keeps coming.
  if (name === 'half.png' || name === 'slow.png') {
    answer.writeHead(200, { 'content-type': 'image/png', 'content-length': sheet.length, 'cache-control': 'no-store' });
    if (name === 'half.png') return answer.write(sheet.subarray(0, sheet.length >> 1));
    const piece = Math.ceil(sheet.length / 10);
    for (let from = 0; from < sheet.length; from += piece) {
      await wait(3800);
      answer.write(sheet.subarray(from, from + piece));
    }
    return answer.end();
  }
  try {
    const made = { 'sheet.png': sheet, 'late.png': sheet, 'noise.png': sheet, 'wide.png': wide }[name];
    const body = made ?? await readFile(join(page, name.replaceAll('..', '')));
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
const isSeen = (id) => ask(`document.getElementById("${id}").checkVisibility()`);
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
// The log once it has `text` in it, or as it is after 40 seconds.
const logged = async (text) => {
  for (const end = Date.now() + 40000; ; await wait(100)) {
    const log = await saved('log');
    if (log.includes(text) || Date.now() > end) return log;
  }
};
const key = (type, code, autoRepeat = false) => send('Input.dispatchKeyEvent', { type, code, key: code, autoRepeat });
const over = 'document.getElementById("says").dataset.over';
const press = () => ask('dispatchEvent(new PointerEvent("pointerdown")); dispatchEvent(new PointerEvent("pointerup"))');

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
  async function a_file_of_the_games_own() {
    const hidden = () => ask('document.getElementById("game-file").hidden');
    await open();
    holds('a game that keeps no file has no link to one', await hidden(), await hidden());
    await open('file=1');
    holds('a game that keeps one has a link in its own words', !(await hidden()) && await ask('document.getElementById("game-file").textContent') === 'Save the steps', await hidden());
    await until('window.nappyPictures > 30', 'some pictures');
    const file = JSON.parse(await saved('game-file'));
    const name = await ask('window.savedName');
    const named = /^box-steps-\d{4}-\d\d-\d\dT\d\d-\d\d-\d\d\.json$/.test(name);
    holds('its text is saved as it is when the link is tapped, under its name with the time of day', file.steps > 0 && named, [file, name]);
  },
  async function an_upright_phone() {
    await send('Emulation.setDeviceMetricsOverride', { width: 400, height: 860, deviceScaleFactor: 2.5, mobile: true });
    await send('Emulation.setTouchEmulationEnabled', { enabled: true });
    await open();
    const size = await canvasSize();
    holds('the picture has the px of the screen', size[0] === 1000 && size[1] === 2150, size);
    await send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: 120, y: 300, id: 0 }] });
    await send('Input.dispatchTouchEvent', { type: 'touchMove', touchPoints: [{ x: 280.9, y: 600.9, id: 0 }] });
    // The box is on its way for as long as the machine takes to draw its steps, so it is asked for until it is there.
    const short = (at) => (at ? Math.hypot(at[0] - 280.9, at[1] - 600.9) : Infinity);
    let there = await box();
    for (const end = Date.now() + 40000; short(there) >= 0.6 && Date.now() < end; there = await box()) await wait(100);
    await send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    holds('the box comes under the finger, to a fraction of a px', short(there) < 0.6, there);
    await send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: 60, y: 200, id: 1 }] });
    await wait(300);
    await send('Input.dispatchTouchEvent', { type: 'touchCancel', touchPoints: [] });
    await wait(200);
    const after = await box();
    await wait(400);
    const later = await box();
    holds('a touch the phone takes away steers no longer', Math.hypot(later[0] - after[0], later[1] - after[1]) < 1, [after, later]);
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
    holds('no old game: nothing is read', nothing.includes('old save.json: NotThere'), nothing);
    holds('and no database is left behind', (await ask('indexedDB.databases().then((all) => all.length)')) === 0);
    // The database as the old page keeps it, with its folders, and beside the recorded save the release's and a broken one.
    const [store] = oldDatabase.stores;
    const folder = store.files.filter((file) => file.fields.contents).map((file) => file.key.slice(0, file.key.lastIndexOf('/')))[0];
    const saves = { 'save-rc.json': '{"day": 3, "who": "é"}', 'save.json': '{"day": 5}' };
    const record = store.files.find((file) => file.fields.contents);
    holds('the recorded save is the candidate\'s, in bytes with a sign', record.key.endsWith('/save-rc.json') && record.fields.contents === 'Int8Array', record);
    const written = [...Object.entries(saves).map(([name, text]) => [name, [...Buffer.from(text)]]), ['broken.json', [0xff, 0xfe, 0x7b]]];
    // A browser keeps a view with its whole buffer, and the old engine's may begin before the file and end behind it.
    const inside = '{"day": 9}', around = [...Buffer.from(`##${inside}##`)];
    await ask(`new Promise((done, failed) => {
      const form = ${JSON.stringify(oldDatabase)}, store = form.stores[0];
      const open = indexedDB.open(form.name, form.version); open.onerror = failed;
      open.onupgradeneeded = () => { const made = open.result.createObjectStore(store.name); for (const index of store.indexes) made.createIndex(index.name, index.keyPath, { unique: index.unique }); };
      open.onsuccess = () => {
        const all = open.result.transaction(store.name, "readwrite"), into = all.objectStore(store.name);
        for (const file of store.files.filter((file) => !file.fields.contents)) into.put({ timestamp: new Date(), mode: file.fields.mode }, file.key);
        for (const [name, bytes] of ${JSON.stringify(written)})
          into.put({ timestamp: new Date(), mode: ${record.fields.mode}, contents: new ${record.fields.contents}(new Uint8Array(bytes).buffer) }, ${JSON.stringify(folder)} + "/" + name);
        into.put({ timestamp: new Date(), mode: ${record.fields.mode}, contents: new ${record.fields.contents}(new Uint8Array(${JSON.stringify(around)}).buffer, 2, ${inside.length}) }, ${JSON.stringify(folder)} + "/inside.json");
        // Bytes are all the old game puts there: a record with a text in their place is none of its files.
        into.put({ timestamp: new Date(), mode: ${record.fields.mode}, contents: ${JSON.stringify(inside)} }, ${JSON.stringify(folder)} + "/text.json");
        all.oncomplete = () => { open.result.close(); done(); };
      };
    })`);
    const everything = () => ask(`new Promise((done) => { const open = indexedDB.open("/userfs"); open.onsuccess = () => {
      const from = open.result.transaction("FILE_DATA").objectStore("FILE_DATA"), keys = from.getAllKeys(), values = from.getAll();
      values.onsuccess = () => { const version = open.result.version; open.result.close();
        done(JSON.stringify([version, keys.result, values.result.map((value) => [value.timestamp, value.mode, value.contents && [value.contents.constructor.name, ...value.contents]])])); };
    }; })`);
    const before = await everything();
    for (const [name, text] of [...Object.entries(saves).map(([name, text]) => [name, `There(${JSON.stringify(text)})`]), ['inside.json', `There(${JSON.stringify(inside)})`], ['text.json', 'DidNotCome("it is kept as no file is")'], ['broken.json', 'DidNotCome("what it holds is no text")'], ['away.json', 'NotThere']]) {
      await open(`old=${name}`);
      const log = await logged(`old ${name}`);
      holds(`the old game's ${name} is read as it is`, log.includes(`old ${name}: ${text}`), log);
    }
    holds('and the old database is as it was', (await everything()) === before, [before, await everything()]);
    const away = () => ask('new Promise((done) => { indexedDB.deleteDatabase("/userfs").onsuccess = done; }).then(() => 1)');
    await away();
    // A database of the same name and another shape: a version of its own, and no store of files in it.
    const other = 'indexedDB.databases().then((all) => JSON.stringify(all))';
    await ask(`new Promise((done) => { const open = indexedDB.open("/userfs", 3); open.onupgradeneeded = () => open.result.createObjectStore("OTHER"); open.onsuccess = () => { open.result.close(); done(1); }; })`);
    await open('old=save.json');
    const odd = await logged('old save.json');
    holds('a database of another shape is said to be one', odd.includes('old save.json: DidNotCome('), odd);
    holds('and stays as it is', (await ask(other)) === '[{"name":"/userfs","version":3}]', await ask(other));
    await away();
    // Private windows of some browsers have no database at all.
    const { identifier } = await send('Page.addScriptToEvaluateOnNewDocument', { source: 'IDBFactory.prototype.open = () => { throw new DOMException("it is not allowed here", "SecurityError"); };' });
    await open('old=save.json');
    const refused = await logged('old save.json');
    holds('a browser that hands over no database says why', refused.includes('old save.json: DidNotCome("it is not allowed here")'), refused);
    await send('Page.removeScriptToEvaluateOnNewDocument', { identifier });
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
    holds('and the page knows what it waits for and shows nobody', (await ask(says)) === 'Loading the pictures' && !(await isSeen('says')) && !(await isSeen('files')), await ask(says));
    await open('sheet=nowhere.png&debug=1');
    holds('but a developer', (await ask(says)) === 'Loading the pictures' && (await isSeen('says')), await ask(says));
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
  async function a_sheet_the_card_refuses() {
    await open('sheet=wide.png');
    const log = await logged('did not load');
    const figures = JSON.parse(await saved('figures'));
    holds('a sheet larger than the card takes is not counted as here', log.includes('wide.png did not load: it is larger than the') && figures.sheets_held === 0, [log, figures]);
  },
  async function a_sheet_on_a_slow_line() {
    await open('sheet=slow.png');
    const from = Date.now();
    await until(`${says} === ""`, 'the slow sheet', 60000);
    const took = Date.now() - from, figures = JSON.parse(await saved('figures')), log = await saved('log');
    holds('a sheet that keeps coming for longer than the limit arrives, fetched once',
      took > 31000 && fetched['slow.png'] === 1 && figures.sheets_held === 1 && !log.includes('did not load'), [took, fetched, figures, log]);
  },
  async function a_page_that_stands_still() {
    await open('sheet=late.png');
    await ask('new Promise((done) => setTimeout(() => { for (const from = Date.now(); Date.now() - from < 33000;); done(); }, 0))');
    await until(`${says} === ""`, 'the sheet that came meanwhile', 5000);
    holds('a sheet that comes while the page stands still for longer than the limit is taken and not asked for again', fetched['late.png'] === 1, fetched);
  },
  async function a_fetch_that_falls_silent() {
    await open('sheet=never.png&noise=half.png');
    await wait(5000);
    holds('a fetch under way is waited for', fetched['never.png'] === 1 && fetched['half.png'] === 1, fetched);
    for (const end = Date.now() + 40000; (fetched['never.png'] < 2 || fetched['half.png'] < 2) && Date.now() < end; await wait(200));
    holds('one nobody answers and one that stops in the middle are given up and tried again', fetched['never.png'] === 2 && fetched['half.png'] === 2, fetched);
  },
  async function a_surface_that_does_not_come_back() {
    await open();
    await ask('document.getElementById("picture").getContext("webgl2").getExtension("WEBGL_lose_context").loseContext()');
    await wait(500);
    holds('while the surface is away the page says that it waits', (await ask(says)) === 'Waiting for the picture to come back' && (await isSeen('says')) && !(await ask(over)), await ask(says));
    await until(over, 'the page giving up', 12000);
    holds('and after a while that a press begins anew', (await ask(says)).startsWith('Something in the game broke'), await ask(says));
    await ask('window.sameVisit = true');
    await wait(1100);
    await press();
    await until(`!window.sameVisit && ${says} === ""`, 'the new start');
    holds('the next start knows why', (await saved('log')).includes('the drawing surface did not come back'));
  },
  async function another_scripts_error() {
    await open();
    await ask('setTimeout(() => { throw new Error("a script that is not the game\'s"); })');
    await wait(2000);
    holds('another script\'s error is left alone while pictures come', !(await ask(over)) && (await box()) !== null, await ask(says));
    await ask('window.requestAnimationFrame = () => 0');
    // The picture that was already asked for still comes.
    await wait(300);
    await ask('setTimeout(() => { throw new Error("stopped"); })');
    await until(over, 'the sentence', 5000);
    holds('an error after which no picture comes is said', (await ask(says)).startsWith('Something in the game broke'), await ask(says));
    await ask('localStorage.clear()');
  },
  async function a_fault() {
    await open('break=40');
    await key('rawKeyDown', 'ArrowRight');
    await ask('dispatchEvent(new PointerEvent("pointerdown"))');
    await until(over, 'the fault');
    holds('a fault is said in one sentence', (await ask(says)).startsWith('Something in the game broke'), await ask(says));
    await ask('window.sameVisit = true; history.replaceState(null, "", "/")');
    await press();
    await wait(1100);
    await ask('dispatchEvent(new PointerEvent("pointerup"))');
    for (let i = 0; i < 5; i++) await key('rawKeyDown', 'ArrowRight', true);
    await wait(500);
    holds('a press at once, the finger that steered and a held key leave the sentence to be read', await ask('window.sameVisit === true'));
    await key('keyUp', 'ArrowRight');
    await key('rawKeyDown', 'ArrowRight');
    await until(`!window.sameVisit && location.search === "" && ${says} === ""`, 'the new start');
    await key('keyUp', 'ArrowRight');
    const log = await saved('log');
    holds('the next start knows of it, once', /fault at .*one_box\.rs:\d+:\d+ in one box: broken on purpose/.test(log) && !(await ask('localStorage.getItem("nappy-rust-trial/fault")')), log);
  },
  async function a_picture_cut_to_a_part_of_the_canvas() {
    await send('Emulation.setDeviceMetricsOverride', { width: 800, height: 450, deviceScaleFactor: 1, mobile: false });
    await open('cut=yes');
    // 40 px from the left and 100 from the top, 200 wide and 100 high.
    const within = [await pixel(41, 101), await pixel(238, 198)], beside = [await pixel(38, 150), await pixel(150, 98), await pixel(241, 150), await pixel(150, 201)];
    holds('what is drawn is cut to the part the picture names, counted from the upper left', within.every((seen) => near(seen, GROUND)) && beside.every((seen) => near(seen, [0, 0, 0])), [within, beside]);
    await send('Emulation.clearDeviceMetricsOverride');
  },
  async function a_newer_page_on_the_server() {
    const link = '!document.getElementById("newer").hidden';
    await open();
    holds('a page that is the newest says nothing', !(await ask(link)));
    newer = { isVisited: true };
    await ask('window.sameVisit = true; document.dispatchEvent(new Event("visibilitychange"))');
    await until(link, 'the line about a newer page');
    holds('a page that was left open says that there is a newer one, and goes on', (await ask('window.sameVisit')) && (await box()) !== null);
    await ask('document.querySelector("#newer a").click()');
    await until(`!window.sameVisit && ${says} === ""`, 'the newer page');
    holds('which a tap on the line loads', (await ask('document.getElementById("names").textContent')).includes('newer') && !(await ask(link)));
    // The browser goes on being handed the old page: it is asked for once more, and not for ever.
    newer = { isVisited: false };
    await ask('sessionStorage.clear()');
    const before = fetched['index.html'];
    await send('Page.navigate', { url: `${at}?sheet=never.png` });
    await until(link, 'the line about a newer page');
    await wait(1000);
    // The first visit and its question, and the second's.
    holds('a page that is still loading is loaded anew by itself, once', fetched['index.html'] - before === 4, fetched['index.html'] - before);
    // A server that hands out the two in pairs, so that each visit is told of the other one: once for each of them.
    newer = { turns: [false, true, true, false], asked: 0 };
    await ask('sessionStorage.clear()');
    const from = fetched['index.html'];
    await send('Page.navigate', { url: `${at}?sheet=never.png` });
    await until(link, 'the line about the other page', 15000);
    await wait(1500);
    holds('of two pages handed out by turns each is loaded for once, and then the line is there', fetched['index.html'] - from === 6 && (await ask(link)), fetched['index.html'] - from);
    // The old game's page is put back there, which says nothing of files.
    newer = null;
    await ask('sessionStorage.clear()');
    await open();
    newer = { isVisited: true, isAnotherGames: true };
    await ask('document.dispatchEvent(new Event("visibilitychange"))');
    await until(link, 'the line about another page');
    await ask('document.querySelector("#newer a").click()');
    await until('document.title === "another game"', 'the other game');
    holds('a page that was left open is told of another game at its address too', true);
    newer = null;
  },
  async function a_program_nobody_answers_for() {
    for (const file of ['page_bg.wasm', 'page.js']) {
      isSilentOn = file;
      await send('Page.navigate', { url: at });
      await wait(5000);
      holds(`${file} is waited for, and nobody is told`, (await ask(says)) === 'Loading the game' && !(await isSeen('says')) && !(await ask(over)), await ask(says));
      await until(over, 'the sentence', 40000);
      holds('and after a while the page says that a press tries again', (await ask(says)) === 'The game did not load: tap to try again.' && (await isSeen('says')), await ask(says));
      isSilentOn = '';
      await wait(1100);
      await press();
      await until(`${says} === ""`, 'the new start');
      holds('which it does', (await box()) !== null);
    }
  },
  async function a_page_without_its_code() {
    await send('Network.enable');
    await send('Network.setBlockedURLs', { urls: ['*page_bg.wasm*'] });
    await send('Page.navigate', { url: at });
    await until('document.getElementById("says").dataset.over', 'the sentence');
    holds('a game that does not load says so', (await ask(says)) === 'The game did not load: tap to try again.' && (await isSeen('says')), await ask(says));
    await send('Network.setBlockedURLs', { urls: [] });
  },
];
try {
  await send('Page.enable');
  await send('Page.addScriptToEvaluateOnNewDocument', { source: 'HTMLAnchorElement.prototype.click = new Proxy(HTMLAnchorElement.prototype.click, { apply(own, link, args) { if (link.download) { window.savedFile = link.href; window.savedName = link.download; } else Reflect.apply(own, link, args); } });' });
  for (const one of cases) await one().catch((error) => holds(one.name.replaceAll('_', ' '), false, error.message));
} finally {
  chrome.removeAllListeners('exit');
  await Promise.race([send('Browser.close'), wait(2000)]).catch(() => {});
  chrome.kill();
  server.closeAllConnections();
  server.close();
  await wait(300);
  if (!asked.profile) await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
console.log(wrong ? `${wrong} WRONG` : 'OK');
process.exit(wrong ? 1 : 0);
