#!/usr/bin/env node
// Plays a web build of the old game to its first save in a headless Chrome and writes down the form of the database it
// keeps the save in: the names, the stores, the path of every file and what its record holds. The bytes themselves are
// not written, nor the engine's own cache of shaders. What it writes stands beside it as old-database.json, which
// game/crates/shell/page/check.mjs builds its old database from. It reads the page and changes nothing of it.
//
//   node game/recordings/shell/old-database.mjs --browser /path/to/chrome [--url URL] [--profile <new folder>]
//
// It needs nothing but Node 22 or later. It writes nothing to disk but what stands on its output.
import { spawn } from 'node:child_process';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const USAGE = `usage: node old-database.mjs [--help|-h] --browser CHROME [--url URL] [--profile FOLDER]
URL is a page of the old game, the release candidate where none is named. FOLDER is a folder of Chrome's own that holds
nothing yet, in Chrome's spelling.
  node game/recordings/shell/old-database.mjs --browser /usr/bin/google-chrome > game/recordings/shell/old-database.json`;
const words = process.argv.slice(2), asked = { url: 'https://nappy.josuakrause.com/rc/' };
if (words.includes('--help') || words.includes('-h')) { console.log(USAGE); process.exit(0); }
while (words.length) {
  const name = words.shift(), value = words.shift();
  if (!['--browser', '--url', '--profile'].includes(name) || !value) { console.error(`old-database.mjs: not understood: ${name}\n${USAGE}`); process.exit(2); }
  asked[name.slice(2)] = value;
}
if (!asked.browser) { console.error(USAGE); process.exit(2); }

const profile = asked.profile ?? (await mkdtemp(join(tmpdir(), 'nappy-old-')));
const chrome = spawn(asked.browser, ['--headless=new', '--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader',
  '--use-angle=swiftshader', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', 'about:blank'],
{ stdio: ['ignore', 'ignore', 'pipe'] });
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

// The form of every database of the page, with nothing of what the files say.
const form = `(async () => {
  const answer = [];
  for (const { name, version } of await indexedDB.databases()) {
    const db = await new Promise((done, failed) => { const open = indexedDB.open(name); open.onsuccess = () => done(open.result); open.onerror = () => failed(open.error); });
    const stores = [];
    for (const storeName of db.objectStoreNames) {
      const store = db.transaction(storeName, 'readonly').objectStore(storeName);
      const all = (what) => new Promise((done) => { const got = store[what](); got.onsuccess = () => done(got.result); });
      const indexes = [...store.indexNames].map((index) => ({ name: index, keyPath: store.index(index).keyPath, unique: store.index(index).unique }));
      const [keys, values] = await Promise.all([all('getAllKeys'), all('getAll')]);
      const files = keys.map((key, at) => ({ key, fields: Object.fromEntries(Object.entries(values[at]).map(([field, value]) =>
        [field, ArrayBuffer.isView(value) ? value.constructor.name : value instanceof Date ? 'Date' : field === 'mode' ? value : typeof value])) }))
        .filter((file) => !file.key.includes('/shader_cache'));
      stores.push({ name: storeName, keyPath: store.keyPath, autoIncrement: store.autoIncrement, indexes, files });
    }
    db.close();
    answer.push({ name, version, stores });
  }
  return answer;
})()`;

let found = null;
try {
  await send('Page.enable');
  await send('Page.navigate', { url: asked.url });
  // The title takes a key once the game is up, which takes a while drawn by software; it is pressed until a save is there.
  for (const end = Date.now() + 600000; Date.now() < end && !found; await wait(5000)) {
    for (const type of ['rawKeyDown', 'keyUp']) await send('Input.dispatchKeyEvent', { type, code: 'Space', key: ' ', windowsVirtualKeyCode: 32 });
    await wait(1000);
    const now = await ask(form).catch(() => []);
    if (now.some((db) => db.stores.some((store) => store.files.some((file) => /\/save[^/]*\.json$/.test(file.key))))) found = now;
  }
} finally {
  chrome.removeAllListeners('exit');
  await Promise.race([send('Browser.close'), wait(2000)]).catch(() => {});
  chrome.kill();
  await wait(300);
  if (!asked.profile) await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
if (!found) { console.error('old-database.mjs: no save was written in ten minutes'); process.exit(1); }
console.log(JSON.stringify(found, null, 1));
process.exit(0);
