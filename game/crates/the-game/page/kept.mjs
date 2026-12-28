#!/usr/bin/env node
// Plays the page of the new game in a headless Chrome, closes it and opens it again, and holds it to what only a browser can
// show of a kept run: that it is there after a reload, that a private window has none and leaves this one's alone, that a
// browser which keeps nothing costs no play, that the old game's save in the same browser stays as it is, and that the page
// sends nobody anything.
//
//   tools/game.sh page
//   node game/crates/the-game/page/kept.mjs --browser /path/to/chrome [--pictures FOLDER]
//
// It serves game/target/page/game itself, on a port the system gives, and needs nothing but Node 22 or later.
import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const USAGE = `usage: node kept.mjs [--help|-h] --browser CHROME [--pictures FOLDER]

  --browser CHROME     the browser to play it in, with a new profile of its own
  --pictures FOLDER    keeps a picture of each moment there, which has to be a folder already`;
const words = process.argv.slice(2), asked = {};
if (words.includes('--help') || words.includes('-h')) { console.log(USAGE); process.exit(0); }
while (words.length) {
  const name = words.shift(), value = words.shift();
  if (!['--browser', '--pictures'].includes(name) || !value) { console.error(`kept.mjs: not understood: ${name}\n${USAGE}`); process.exit(2); }
  asked[name.slice(2)] = value;
}
if (!asked.browser) { console.error(`kept.mjs: --browser is missing\n${USAGE}`); process.exit(2); }

const root = join(dirname(fileURLToPath(import.meta.url)), '../../..');
const page = join(root, 'target/page/game');
const [oldDatabase] = JSON.parse(await readFile(join(root, 'recordings/shell/old-database.json'), 'utf8'));
const KINDS = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm', json: 'application/json', txt: 'text/plain' };
const server = createServer(async (request, answer) => {
  const name = new URL(request.url, 'http://x').pathname.slice(1) || 'index.html';
  try {
    const file = await readFile(join(page, name.replaceAll('..', '')));
    answer.writeHead(200, { 'content-type': KINDS[name.split('.').pop()] ?? 'image/webp', 'cache-control': 'no-store' }).end(file);
  } catch { answer.writeHead(404).end(); }
});
await new Promise((done) => server.listen(0, '127.0.0.1', done));
const here = `http://127.0.0.1:${server.address().port}`;

const SAVE = 'nappy-rust-trial/save';
const EARLIER = 'nappy-rust/save';
// A page built as the release candidate keeps a save of its own, under this name in place of the other.
const CANDIDATE_SAVE = `${SAVE}-rc`;
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
let held = 0;
const holds = (what, is, found = '') => { if (!is) throw new Error(`does not hold: ${what} ${found}`); held += 1; console.log(`  holds: ${what}`); };

const profile = await mkdtemp(join(tmpdir(), 'nappy-kept-'));
const chrome = spawn(asked.browser, ['--headless=new', '--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader', '--use-angle=swiftshader',
  '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
let failed = true;
try {
  let errors = '';
  const address = await new Promise((done, broke) => {
    chrome.once('error', broke);
    chrome.once('exit', () => broke(new Error(`Chrome ended: ${errors}`)));
    chrome.stderr.on('data', (text) => { errors += text; const found = errors.match(/ws:\/\/\S+/); if (found) done(found[0]); });
  });
  const socket = new WebSocket(address);
  await new Promise((done) => socket.addEventListener('open', done, { once: true }));
  const waiting = new Map(), requests = [];
  let calls = 0;
  socket.addEventListener('message', ({ data }) => {
    const { id, result, error, method, params } = JSON.parse(data);
    if (method === 'Network.requestWillBeSent') requests.push(params.request.url);
    if (method === 'Runtime.exceptionThrown') console.error(params.exceptionDetails.exception?.description ?? params.exceptionDetails.text);
    if (!id) return;
    const { done, broke } = waiting.get(id);
    waiting.delete(id);
    error ? broke(new Error(error.message)) : done(result);
  });
  const call = (method, params = {}, sessionId) => new Promise((done, broke) => {
    waiting.set(++calls, { done, broke });
    socket.send(JSON.stringify({ id: calls, method, params, ...(sessionId && { sessionId }) }));
  });

  // A window of the browser, or of a private one.
  const openWindow = async (browserContextId, script) => {
    const { targetId } = await call('Target.createTarget', { url: 'about:blank', ...(browserContextId && { browserContextId }) });
    const { sessionId } = await call('Target.attachToTarget', { targetId, flatten: true });
    const send = (method, params) => call(method, params, sessionId);
    const ask = async (expression) => {
      const { result, exceptionDetails } = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
      if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
      return result.value;
    };
    await send('Runtime.enable');
    await send('Page.enable');
    await send('Network.enable');
    await send('Emulation.setDeviceMetricsOverride', { width: 1280, height: 720, deviceScaleFactor: 1, mobile: false });
    // A counter that is there, so that a page which counted would be heard.
    await send('Page.addScriptToEvaluateOnNewDocument', { source: `window.counted = []; window.goatcounter = { count: (what) => window.counted.push(what) };${script ?? ''}` });
    const press = async (key) => {
      const named = { key: key === 'Space' ? ' ' : key, code: key };
      await send('Input.dispatchKeyEvent', { type: 'keyDown', ...named });
      await wait(120);
      await send('Input.dispatchKeyEvent', { type: 'keyUp', ...named });
      await wait(250);
    };
    const save = async () => {
      const text = await ask(`localStorage.getItem(${JSON.stringify(SAVE)}) ?? localStorage.getItem(${JSON.stringify(CANDIDATE_SAVE)})`);
      return text === null ? null : JSON.parse(text);
    };
    return {
      ask, press, save,
      visit: async () => {
        await send('Page.navigate', { url: `${here}/` });
        for (const from = Date.now(); ; await wait(100)) {
          const says = await ask('document.getElementById("says").textContent').catch(() => null);
          if (says === '') break;
          if (/broke|did not load/.test(says ?? '') || Date.now() - from > 240000) throw new Error(`the page says: ${says}`);
        }
        await wait(1000);
      },
      // She is out of her door, which the save says.
      walkOut: async (isOut) => {
        for (const from = Date.now(); !(await isOut()); await press('Space')) if (Date.now() - from > 120000) throw new Error('she never walks');
        await wait(500);
      },
      picture: async (name) => {
        const { data } = await send('Page.captureScreenshot', { format: 'png' });
        if (asked.pictures) await writeFile(join(asked.pictures, `${name}.png`), Buffer.from(data, 'base64'));
      },
      close: () => call('Target.closeTarget', { targetId }),
    };
  };
  const isUnderWay = (window) => async () => (await window.save())?.day_under_way === true;

  // The old game's save, as its own page leaves it in this browser: a run on its ninth day.
  const one = await openWindow();
  await one.visit();
  const [store] = oldDatabase.stores;
  await one.ask(`new Promise((done, failed) => {
    const form = ${JSON.stringify(oldDatabase)}, store = form.stores[0];
    const open = indexedDB.open(form.name, form.version); open.onerror = failed;
    open.onupgradeneeded = () => { const made = open.result.createObjectStore(store.name); for (const index of store.indexes) made.createIndex(index.name, index.keyPath, { unique: index.unique }); };
    open.onsuccess = () => {
      const put = open.result.transaction(store.name, 'readwrite'), files = put.objectStore(store.name);
      for (const file of store.files) files.put({ timestamp: new Date(0), mode: file.fields.mode }, file.key);
      files.put({ timestamp: new Date(0), mode: 33206, contents: new TextEncoder().encode('{"format_version":7,"state":{"day":9}}') }, '/userfs/godot/app_userdata/Nappy/save.json');
      put.oncomplete = () => { open.result.close(); done(1); }; put.onerror = failed;
    };
  })`);
  const oldFiles = () => one.ask(`new Promise((done) => { const open = indexedDB.open(${JSON.stringify(oldDatabase.name)}); open.onsuccess = () => {
    const files = open.result.transaction(${JSON.stringify(store.name)}).objectStore(${JSON.stringify(store.name)}), keys = files.getAllKeys(), all = files.getAll();
    all.onsuccess = () => { open.result.close(); done(JSON.stringify(all.result.map((file, line) => [keys.result[line], +file.timestamp, file.contents && new TextDecoder().decode(file.contents)]))); }; }; })`);
  const oldBefore = await oldFiles();

  // What a try of the trial left under the name it had then, which nobody reads any more.
  await one.ask(`localStorage.setItem(${JSON.stringify(EARLIER)}, 'an earlier try')`);

  await one.visit();
  await one.picture('1-a-new-run');
  holds('a page that is only looked at keeps nothing', (await one.save()) === null);
  const fault = await one.ask('window.nappyFaultName');
  holds("a fault would be kept under the trial's own name", fault === 'nappy-rust-trial/fault', fault);
  await one.walkOut(isUnderWay(one));
  await one.picture('2-she-walks-and-it-is-kept');
  const first = await one.save();
  holds('as she steps out the day is under way in the save', first.day_under_way && first.state.day === 1);

  await one.visit();
  await one.picture('3-opened-again');
  const again = await one.save();
  holds('closed in the middle of the day the run is still there', again !== null);
  holds('closed in the middle of the day it costs one nerve', again.state.nerves === first.state.nerves - 1 && !again.day_under_way, JSON.stringify(again.state.nerves));
  await one.visit();
  holds('and opened once more at its title it costs none', (await one.save()).state.nerves === again.state.nerves);
  await one.press('Space');
  await wait(500);
  await one.picture('4-what-it-cost');
  await one.walkOut(isUnderWay(one));
  await one.picture('5-the-day-again');
  holds('the same run goes on', (await one.save()).state.nerves === again.state.nerves);
  // The run's log lies beside the save, in pieces.
  const LOGS = SAVE.replace('save', 'nappy-log-');
  const keys = await one.ask(`JSON.stringify(Object.keys(localStorage).filter((name) => !name.startsWith(${JSON.stringify(LOGS)})).sort())`);
  holds('nothing but the log is kept under any other name', [SAVE, CANDIDATE_SAVE].some((name) => keys === JSON.stringify([name, EARLIER])), keys);
  holds('what an earlier try left is as it was', (await one.ask(`localStorage.getItem(${JSON.stringify(EARLIER)})`)) === 'an earlier try');

  const { browserContextId } = await call('Target.createBrowserContext');
  const before = JSON.stringify(await one.save());
  const hidden = await openWindow(browserContextId);
  await hidden.visit();
  holds('a private window has no run to go on with', (await hidden.save()) === null);
  await hidden.walkOut(isUnderWay(hidden));
  holds('it keeps its own while it is open', (await hidden.save()).day_under_way);
  await hidden.visit();
  holds('and goes on with it', (await hidden.save()).state.nerves === first.state.nerves - 1);
  await call('Target.disposeBrowserContext', { browserContextId });
  holds('and leaves this one as it was', JSON.stringify(await one.save()) === before);

  const { browserContextId: strict } = await call('Target.createBrowserContext');
  const refusing = await openWindow(strict, 'Storage.prototype.setItem = () => { throw new DOMException("the quota has been exceeded", "QuotaExceededError"); };');
  await refusing.visit();
  const log = () => refusing.ask(`new Promise((done) => {
    const click = HTMLAnchorElement.prototype.click;
    HTMLAnchorElement.prototype.click = function () { HTMLAnchorElement.prototype.click = click; done(decodeURIComponent(this.href)); };
    document.getElementById('log').dispatchEvent(new MouseEvent('click', { cancelable: true }));
  })`);
  // Nothing in the store says that she is out, but the log does.
  await refusing.walkOut(async () => (await log()).includes('  save     wrote the save'));
  await refusing.picture('6-a-browser-that-keeps-nothing');
  const refused = (await log()).split('did not keep the save (').length - 1;
  holds('a browser that keeps nothing is said once, and she plays on', refused === 1 && (await refusing.save()) === null, `${refused}`);

  holds("the old game's save is as it was", (await oldFiles()) === oldBefore);
  const counted = await one.ask('window.counted.length');
  holds('nothing is counted', counted === 0, `${counted}`);
  const away = requests.filter((url) => !url.startsWith(here) && !/^(data|blob|about):/.test(url));
  holds(`and nothing is sent: all ${requests.length} requests were for the page's own files`, requests.length > 20 && away.length === 0, away.join(' '));
  console.log(`kept.mjs: ${held} hold`);
  failed = false;
} catch (why) {
  console.error(`kept.mjs: ${why.message ?? why}`);
} finally {
  chrome.kill();
  await new Promise((done) => { if (chrome.exitCode !== null || chrome.signalCode) done(); else chrome.once('exit', done); });
  server.close();
  await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
process.exit(failed ? 1 : 0);
