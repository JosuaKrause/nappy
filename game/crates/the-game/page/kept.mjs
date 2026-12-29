#!/usr/bin/env node
// Plays the page of the new game in a headless Chrome, closes it and opens it again, and holds it to what only a browser can
// show of a kept run: that it is there after a reload, that a private window has none and leaves this one's alone, that a
// browser which keeps nothing costs no play, that a run the old game saved in the same browser goes on where the page is
// published and is left alone where it is not, that the old game's save stays as it is either way, and that the page sends
// nobody anything. **It holds of a page built with no channel, as `release` or as `rc`** (NAPPY_CHANNEL), which it reads off
// the page. The compiler builds the last two only with `THE_NEW_GAME_HAS_TAKEN_OVER` set (the-game/src/page.rs).
//
//   tools/game.sh page
//   node game/crates/the-game/page/kept.mjs --browser /path/to/chrome [--page FOLDER] [--pictures FOLDER]
//
// It serves game/target/page/game or the page it is given itself (serve.mjs), on a port the system gives, and needs nothing but Node 22 or later.
import { spawn } from 'node:child_process';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { everyRunDraws, servePage } from './serve.mjs';

const USAGE = `usage: node kept.mjs [--help|-h] --browser CHROME [--page FOLDER] [--pictures FOLDER]

  --browser CHROME     the browser to play it in, with a new profile of its own
  --page FOLDER        the built page; game/target/page/game where it is left out
  --pictures FOLDER    keeps a picture of each moment there, which has to be a folder already`;
const words = process.argv.slice(2), asked = {};
if (words.includes('--help') || words.includes('-h')) { console.log(USAGE); process.exit(0); }
while (words.length) {
  const name = words.shift(), value = words.shift();
  if (!['--browser', '--page', '--pictures'].includes(name) || !value) { console.error(`kept.mjs: not understood: ${name}\n${USAGE}`); process.exit(2); }
  asked[name.slice(2)] = value;
}
if (!asked.browser) { console.error(`kept.mjs: --browser is missing\n${USAGE}`); process.exit(2); }

const root = join(dirname(fileURLToPath(import.meta.url)), '../../..');
const page = asked.page ?? join(root, 'target/page/game');
// The old game's database as its own web page left it, at two moments of a run and once by the release before the new game
// (recordings/shell/old-runs.json; recordings/README.md says how they were made).
const oldRuns = JSON.parse(await readFile(join(root, 'recordings/shell/old-runs.json'), 'utf8'));
const server = await servePage(page);
const here = server.address;

// The city each new run of it draws.
const CITY = 4242;
// Where the page keeps its save, which its own script says beside the name of a fault: under the trial's names or the
// released game's, and the release candidate's apart from the other's.
let SAVE = null;
const FAULTS = ['nappy-rust-trial/fault', 'nappy-rust-trial/fault-rc', 'nappy-game/fault', 'nappy-game/fault-rc'];
const EARLIER = 'nappy-rust/save';
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
let held = 0;
const holds = (what, is, found = '') => { if (!is) throw new Error(`does not hold: ${what} ${found}`); held += 1; console.log(`  holds: ${what}`); };

const profile = await mkdtemp(join(tmpdir(), 'nappy-kept-'));
const chrome = spawn(asked.browser, ['--headless=new', '--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader', '--use-angle=swiftshader',
  // The released page brings a counter's script, which nothing here may reach.
  '--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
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
    // A counter that is there, so that a page which counts is heard. The released page puts an object of its own under the
    // name for the counter's script to fill, which is not let through here.
    await send('Page.addScriptToEvaluateOnNewDocument', { source: `window.counted = []; {
      const count = (what) => window.counted.push(what);
      let counter = { count };
      Object.defineProperty(window, 'goatcounter', { get: () => counter, set: (own) => { counter = { ...own, count }; } });
    } ${everyRunDraws(CITY)}${script ?? ''}` });
    const press = async (code, key = code === 'Space' ? ' ' : code) => {
      const named = { key, code };
      await send('Input.dispatchKeyEvent', { type: 'keyDown', ...named });
      await wait(120);
      await send('Input.dispatchKeyEvent', { type: 'keyUp', ...named });
      await wait(250);
    };
    const save = async () => JSON.parse(await ask(`localStorage.getItem(${JSON.stringify(SAVE)})`));
    // Puts the old game's database into this browser, `files` in place of the files that hold a run.
    const leaveTheOldGame = (database, files) => ask(`new Promise((done, failed) => {
      const form = ${JSON.stringify(database)}, files = ${JSON.stringify(files)}, store = form.stores[0];
      const folder = store.files.find((file) => file.kind).key.replace(/[^/]*$/, '');
      const open = indexedDB.open(form.name, form.version); open.onerror = failed;
      open.onupgradeneeded = () => { const made = open.result.createObjectStore(store.name); for (const index of store.indexes) made.createIndex(index.name, index.keyPath, { unique: index.unique }); };
      open.onsuccess = () => {
        const put = open.result.transaction(store.name, 'readwrite'), into = put.objectStore(store.name);
        for (const file of store.files) if (!file.kind) into.put({ timestamp: new Date(0), mode: file.mode }, file.key);
        for (const [name, text] of Object.entries(files)) into.put({ timestamp: new Date(0), mode: 33206, contents: new Int8Array(new TextEncoder().encode(text).buffer) }, folder + name);
        put.oncomplete = () => { open.result.close(); done(1); }; put.onerror = failed;
      };
    })`);
    const oldFiles = () => ask(`new Promise((done) => { const open = indexedDB.open('/userfs'); open.onsuccess = () => {
      const files = open.result.transaction('FILE_DATA').objectStore('FILE_DATA'), keys = files.getAllKeys(), all = files.getAll();
      all.onsuccess = () => { const version = open.result.version; open.result.close(); done(JSON.stringify([version, all.result.map((file, line) => [keys.result[line], +file.timestamp, file.mode, file.contents && new TextDecoder().decode(file.contents)])])); }; }; })`);
    return {
      ask, press, save, leaveTheOldGame, oldFiles,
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

  // What the release before the new game left in this browser: a run whose cities the new game does not build.
  const one = await openWindow();
  await one.visit();
  const fault = await one.ask('window.nappyFaultName');
  holds('a fault is kept under a name the page has for its channel', FAULTS.includes(fault), fault);
  SAVE = fault.replace('fault', 'save');
  const isPublished = await one.ask('document.getElementById("first-look").hidden');
  holds("a published page keeps under the released game's names", !isPublished || fault.startsWith('nappy-game/'), fault);
  const mayCount = isPublished && fault === 'nappy-game/fault';
  // The mark that says which run of the old game's goes on: a published page has one from its first look on.
  const OLD_RUN = `${SAVE}-old-run`;
  await one.ask('localStorage.clear()');
  await one.leaveTheOldGame(oldRuns.released.database, { 'save.json': oldRuns.released.save });
  const oldBefore = await one.oldFiles();

  // What a try of the trial left under the name it had then, which nobody reads any more.
  await one.ask(`localStorage.setItem(${JSON.stringify(EARLIER)}, 'an earlier try')`);

  await one.visit();
  await one.picture('1-a-new-run');
  holds('a page that is only looked at keeps nothing', (await one.save()) === null);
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
  const LOGS = SAVE.replace(/save.*/, 'nappy-log-');
  const keys = await one.ask(`JSON.stringify(Object.keys(localStorage).filter((name) => !name.startsWith(${JSON.stringify(LOGS)})).sort())`);
  // Its own file is not there for the candidate's page, which leaves its mark; the release's is of another format.
  const names = [SAVE, EARLIER, ...(isPublished && SAVE.endsWith('-rc') ? [OLD_RUN] : [])];
  holds('nothing but the log is kept under any other name', keys === JSON.stringify(names.sort()), keys);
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
  const refusing = await openWindow(strict, 'window.refused = []; Storage.prototype.setItem = (...of) => { window.refused.push(of); throw new DOMException("the quota has been exceeded", "QuotaExceededError"); };');
  await refusing.visit();
  const log = () => refusing.ask(`new Promise((done) => {
    const click = HTMLAnchorElement.prototype.click;
    HTMLAnchorElement.prototype.click = function () { HTMLAnchorElement.prototype.click = click; done(decodeURIComponent(this.href)); };
    document.getElementById('log').dispatchEvent(new MouseEvent('click', { cancelable: true }));
  })`);
  // Nothing in the store says that she is out, but what the page tried to put there does.
  await refusing.walkOut(() => refusing.ask(`window.refused.some(([name, text]) => name === ${JSON.stringify(SAVE)} && JSON.parse(text).day_under_way)`));
  await refusing.picture('6-a-browser-that-keeps-nothing');
  holds('a browser that keeps nothing stops nobody', (await refusing.save()) === null);
  // A page a player gets keeps no log once the new game has taken over; the released one counts it then.
  const refused = mayCount ? await refusing.ask('window.counted.filter((what) => what.path === "nappy-fault-save-not-kept").length') : (await log()).split('did not keep the save (').length - 1;
  if (mayCount || fault.startsWith('nappy-rust-trial/')) holds('and that is said once', refused === 1, `${refused}`);

  holds("the old game's save is as it was", (await one.oldFiles()) === oldBefore);

  // A run the old game's own page saved in the middle of its tenth day, under the names of both channels.
  const { late, lateGoneOn } = oldRuns;
  const { browserContextId: ofTheOldGame } = await call('Target.createBrowserContext');
  const moved = await openWindow(ofTheOldGame, 'window.asksForADatabase = 0; const open = IDBFactory.prototype.open; IDBFactory.prototype.open = function (...of) { window.asksForADatabase += 1; return open.apply(this, of); };');
  await moved.visit();
  await moved.ask('localStorage.clear()');
  await moved.leaveTheOldGame(late.database, { 'save.json': late.save, 'save-rc.json': late.save });
  const lateBefore = await moved.oldFiles();
  await moved.visit();
  await moved.picture('7-a-run-of-the-old-game');
  if (isPublished) {
    // What the old page made of the same file when it was opened again, but for the build's own name.
    const [here, there] = [await moved.save(), JSON.parse(lateGoneOn.save)].map(({ build, ...run }) => JSON.stringify(run));
    holds('a run of the old game goes on, to the last value as the old game itself goes on with it', here === there, `${here}\n${there}`);
    await moved.walkOut(isUnderWay(moved));
    await moved.picture('8-its-day');
    // Escape and R throw it away, and the page is on a new run's title.
    await moved.press('Escape');
    await moved.ask('new Promise((done) => setTimeout(done, 1000))');
    for (const from = Date.now(); (await moved.save()) !== null; await wait(500)) {
      if (Date.now() - from > 60000) throw new Error('the run is not thrown away');
      await moved.press('KeyR', 'r');
    }
    await moved.visit();
    await moved.picture('9-it-does-not-come-back');
    holds('thrown away it does not come back', (await moved.save()) === null && (await moved.ask('window.asksForADatabase')) === 0);
    await moved.walkOut(isUnderWay(moved));
    holds('and a new run begins', (await moved.save()).state.day === 1);
  } else {
    holds('a page that is not published asks for no old game', (await moved.save()) === null && (await moved.ask('window.asksForADatabase')) === 0);
  }
  holds("and the old game's own files are as they were", (await moved.oldFiles()) === lateBefore);

  const counted = await one.ask('window.counted.length');
  holds(mayCount ? 'the released page counts' : 'nothing is counted', counted > 0 === mayCount, `${counted}`);
  const COUNTER = 'https://gc.zgo.at/count.js';
  const away = requests.filter((url) => !url.startsWith(here) && !/^(data|blob|about):/.test(url) && !(mayCount && url === COUNTER));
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
