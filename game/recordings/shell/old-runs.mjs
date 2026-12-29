#!/usr/bin/env node
// Plays web builds of the old game in a headless Chrome until their own page has saved a run, and writes down what the
// browser holds then: the database's form and the save's text. What it writes stands beside it as old-runs.json, which
// game/crates/the-game/page/kept.mjs and the page's rules read. No save of a player's is touched: the browser is new.
//
//   node game/recordings/shell/old-runs.mjs --browser /path/to/chrome --release FOLDER --candidate FOLDER > old-runs.json
//
// Four runs. `released`: the release before the new game, closed on day 1. `firstDay`: the candidate, closed on day 1.
// `late` and `lateHard`: day 10 with three tasks done and one missed, closed while she walks, in normal and in hard mode.
// **Nobody plays nine days for the last two**: the save of the first day is set forward here, and the old page then reads
// it, says it, begins its day and saves it, so the text kept is one the old page wrote. Beside each of the candidate's
// stands what the same page made of it when it was opened again (`...GoneOn`), the day lost for a nerve.
//
// It needs nothing but Node 22 or later.
import { spawn } from 'node:child_process';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { servePage } from '../../crates/the-game/page/serve.mjs';

const USAGE = `usage: node old-runs.mjs [--help|-h] --browser CHROME --release FOLDER --candidate FOLDER

  --release FOLDER     a web build of the old game's release, v0.29.2: the folder its index.html lies in
  --candidate FOLDER   the same of the old game as its release candidate (tools/export-web.sh with CHANNEL=rc)`;
const words = process.argv.slice(2), asked = {};
if (words.includes('--help') || words.includes('-h')) { console.log(USAGE); process.exit(0); }
while (words.length) {
  const name = words.shift(), value = words.shift();
  if (!['--browser', '--release', '--candidate'].includes(name) || !value) { console.error(`old-runs.mjs: not understood: ${name}\n${USAGE}`); process.exit(2); }
  asked[name.slice(2)] = value;
}
for (const name of ['browser', 'release', 'candidate']) if (!asked[name]) { console.error(`old-runs.mjs: --${name} is missing\n${USAGE}`); process.exit(2); }
for (const name of ['release', 'candidate']) await readFile(join(asked[name], 'index.html')).catch(() => { console.error(`old-runs.mjs: no page in ${asked[name]}`); process.exit(2); });

const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const profile = await mkdtemp(join(tmpdir(), 'nappy-old-runs-'));
// The release's page brings a counter's script, which nothing here may reach.
const chrome = spawn(asked.browser, ['--headless=new', '--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader', '--use-angle=swiftshader',
  '--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });
const servers = [];
let failed = true;
try {
  let errors = '';
  const debug = await new Promise((done, broke) => {
    chrome.once('error', broke);
    chrome.once('exit', () => broke(new Error(`Chrome ended: ${errors}`)));
    chrome.stderr.on('data', (text) => { errors += text; const found = errors.match(/ws:\/\/[^/]+/); if (found) done(found[0].replace('ws:', 'http:')); });
  });
  const [target] = (await (await fetch(`${debug}/json/list`)).json()).filter((one) => one.type === 'page');
  const socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((done) => socket.addEventListener('open', done, { once: true }));
  const waiting = new Map(), said = [];
  let calls = 0;
  socket.addEventListener('message', ({ data }) => {
    const { id, result, error, method, params } = JSON.parse(data);
    if (method === 'Runtime.consoleAPICalled') said.push(params.args.map((one) => one.value ?? one.description).join(' '));
    if (!id) return;
    const { done, broke } = waiting.get(id);
    waiting.delete(id);
    error ? broke(new Error(error.message)) : done(result);
  });
  const send = (method, params = {}) => new Promise((done, broke) => { waiting.set(++calls, { done, broke }); socket.send(JSON.stringify({ id: calls, method, params })); });
  const ask = async (expression) => {
    const { result, exceptionDetails } = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
    if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
    return result.value;
  };
  await send('Runtime.enable');
  await send('Page.enable');

  // Opens the page up to its title.
  const open = async (address) => {
    const from = said.length;
    await send('Page.navigate', { url: `${address}/` });
    for (const end = Date.now() + 600_000; ; await wait(500)) {
      if (said.slice(from).some((line) => /day \d+ started/.test(line)) && (await ask('document.getElementById("status") === null'))) break;
      if (Date.now() > end) throw new Error(`the old page does not start: ${said.slice(-5).join(' | ')}`);
    }
    await wait(3000);
  };
  // The database as it stands: its form, without the engine's cache of shaders, and the text of the one save in it.
  const kept = async () => {
    const [database] = await ask(`(async () => {
      const answer = [];
      for (const { name, version } of await indexedDB.databases()) {
        const base = await new Promise((done, broke) => { const open = indexedDB.open(name); open.onsuccess = () => done(open.result); open.onerror = () => broke(open.error); });
        const stores = [];
        for (const storeName of base.objectStoreNames) {
          const store = base.transaction(storeName, 'readonly').objectStore(storeName);
          const all = (what) => new Promise((done) => { const got = store[what](); got.onsuccess = () => done(got.result); });
          const indexes = [...store.indexNames].map((index) => ({ name: index, keyPath: store.index(index).keyPath, unique: store.index(index).unique }));
          const [keys, values] = await Promise.all([all('getAllKeys'), all('getAll')]);
          const files = keys.map((key, at) => ({ key, mode: values[at].mode, ...(values[at].contents && { kind: values[at].contents.constructor.name, text: new TextDecoder().decode(values[at].contents) }) }));
          stores.push({ name: storeName, indexes, files: files.filter((file) => !file.key.includes('/shader_cache')) });
        }
        base.close();
        answer.push({ name, version, stores });
      }
      return answer;
    })()`);
    const file = database?.stores[0].files.find((one) => /\/save[^/]*\.json$/.test(one.key));
    if (!file) return null;
    const { text } = file;
    delete file.text;
    return { database, save: text };
  };
  const press = async () => {
    for (const type of ['rawKeyDown', 'keyUp']) { await send('Input.dispatchKeyEvent', { type, code: 'Space', key: ' ', windowsVirtualKeyCode: 32 }); await wait(200); }
  };
  // Presses until the page has saved the day she walks.
  const walked = async () => {
    for (const end = Date.now() + 600_000; Date.now() < end; await wait(2000)) {
      const now = await kept();
      if (now && JSON.parse(now.save).day_under_way) return now;
      await press();
    }
    throw new Error('the old page saves no day');
  };

  const release = await servePage(asked.release), candidate = await servePage(asked.candidate);
  servers.push(release, candidate);
  await open(release.address);
  const released = await walked();
  await open(candidate.address);
  const firstDay = await walked();
  await open(candidate.address);
  const firstDayGoneOn = await kept();

  // The run of the first day as it could stand on `day`.
  const { state, ...around } = JSON.parse(firstDayGoneOn.save);
  const setTo = (day, nerves, done, missed, of) => {
    const progress = done.filter((step) => step % 2 === 0).length;
    const settled = Array.from({ length: day - 1 }, (_, at) => ({ day: at + 1, x: 3 + ((at * 7) % 9), y: 5 + ((at * 5) % 9) }));
    return { ...state, ...of, day, nerves, completed_resistance_steps: done, _dawn_completed_steps: done, failed_resistance_steps: missed, _dawn_failed_steps: missed,
      resistance_progress: progress, _dawn_progress: progress, play_seconds: day * 190.5, settled_in: settled };
  };
  const later = async (isHard) => {
    const of = isHard ? { run_seed: 909090909, player_is_male: !state.player_is_male } : {};
    const now = setTo(10, 3, [1, 2, 3, 4, 5, 6], [7, 8], of);
    const { format_version, build, day_under_way, section_under_way, hard_mode, checkpoint, ...run } = around;
    const file = { ...around, hard_mode: isHard, state: now, checkpoint: isHard ? {} : { ...run, state: setTo(8, 5, [1, 2, 3, 4], [], of) } };
    // From a page of the same address with no game on it, which would write its own over it.
    await send('Page.navigate', { url: `${candidate.address}/index.icon.png` });
    await wait(1000);
    await ask(`new Promise((done, broke) => { const open = indexedDB.open('/userfs'); open.onerror = broke; open.onsuccess = () => {
      const put = open.result.transaction('FILE_DATA', 'readwrite');
      put.objectStore('FILE_DATA').put({ timestamp: new Date(), mode: 33206, contents: new Int8Array(new TextEncoder().encode(${JSON.stringify(JSON.stringify(file))}).buffer) }, '/userfs/godot/app_userdata/Nappy/save-rc.json');
      put.oncomplete = () => { open.result.close(); done(1); }; }; })`);
    await open(candidate.address);
    const closed = await walked();
    await open(candidate.address);
    return [closed, await kept()];
  };
  const [late, lateGoneOn] = await later(false), [lateHard, lateHardGoneOn] = await later(true);
  const textOf = ({ save }) => ({ save });
  console.log(JSON.stringify({ released, late, lateGoneOn: textOf(lateGoneOn), lateHard: textOf(lateHard), lateHardGoneOn: textOf(lateHardGoneOn), firstDay: textOf(firstDay), firstDayGoneOn: textOf(firstDayGoneOn) }, null, 1));
  failed = false;
} catch (why) {
  console.error(`old-runs.mjs: ${why.message ?? why}`);
} finally {
  chrome.removeAllListeners('exit');
  const gone = new Promise((done) => { if (chrome.exitCode !== null || chrome.signalCode) done(); else chrome.once('exit', done); });
  chrome.kill();
  await gone;
  for (const server of servers) server.close();
  await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
process.exit(failed ? 1 : 0);
