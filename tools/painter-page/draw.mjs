#!/usr/bin/env node
// Has a headless Chrome draw the lists of scenes.json and the buttons of ../../game/recordings/controls/buttons.json with
// the built page, by software, and keeps the pictures.
import { createServer } from 'node:http';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { spawn } from 'node:child_process';
import { join } from 'node:path';

const USAGE = `usage: draw.mjs [--card] [--screens] BUILT ROOT OUT CHROME [PROFILE]
BUILT holds what wasm-bindgen wrote, ROOT is the checkout, OUT gets N.png, buttons/N.png and told.txt. PROFILE is a folder of Chrome's own.
The sheets and their table are those of tools/bake-atlases.sh --without-godot in ROOT.
With --screens it draws the game's screens with their letters instead, as three windows show them, into
OUT/WINDOW-NAME.png, and times the painter on each.
The pictures are drawn by software, or with --card by the graphics card. compare.sh calls it.`;
const args = process.argv.slice(2);
if (args.includes('--help') || args.includes('-h')) { console.log(USAGE); process.exit(0); }
const card = args[0] === '--card' && args.shift() !== undefined;
const screens = args[0] === '--screens' && args.shift() !== undefined;
if (args.length < 4 || args.length > 5 || args.some(arg => arg.startsWith('-'))) { console.error(USAGE); process.exit(2); }
const [built, root, out, chrome, profile] = args;

const page = `<!doctype html><title>painter</title><canvas width="1280" height="720"></canvas><img src="/until-done"><script type="module">
import init, { Page, read_table } from '/built/painter_page.js';
const tell = text => fetch('/told', { method: 'POST', body: text });
const text = async path => (await fetch(path)).text();
const bitmap = async path => createImageBitmap(await (await fetch(path)).blob(), { premultiplyAlpha: 'none', colorSpaceConversion: 'none' });
try {
  await init();
  const canvas = document.querySelector('canvas');
  const table = await text('/root/build/bake-without-godot/pictures.txt');
  const before = performance.now();
  read_table(table);
  await tell('the table read: ' + (performance.now() - before).toFixed(0) + ' ms');
  if (${screens}) {
    const none = '[]';
    // The two ways a phone is held, at its 2.25 px to a point, and a window of a computer.
    for (const [window, wide, high, touch] of [['448x811', 1008, 1825, true], ['811x448', 1825, 1008, true], ['1280x720', 1280, 720, false]]) {
      const canvas = Object.assign(document.createElement('canvas'), { width: wide, height: high });
      const page = new Page(canvas, table, none, none);
      let sheets = 0;
      for (let name; (name = page.sheet(sheets)) !== undefined; sheets++) {
        page.add_sheet(sheets, await bitmap('/root/build/bake-without-godot/' + name + '.png'));
      }
      page.add_sheet(sheets, await bitmap('/root/build/bake-without-godot/letters.png'));
      for (let n = 0, told; (told = page.screen(n, touch)) !== undefined; n++) {
        const picture = new Promise(done => canvas.toBlob(done));
        page.paint_the_screen(200);
        const from = performance.now();
        page.paint_the_screen(1000);
        await tell(window + ' ' + told + ', painter ' + ((performance.now() - from) / 1000).toFixed(3) + ' ms');
        await fetch('/picture/' + window + '-' + told.split(':')[0], { method: 'POST', body: await picture });
      }
    }
    throw 'over';
  }
  const begun = performance.now();
  const page = new Page(canvas, table, await text('/root/game/recordings/painter/scenes.json'), await text('/root/game/recordings/controls/buttons.json'));
  await tell('the table read again and the programs made: ' + (performance.now() - begun).toFixed(0) + ' ms');
  for (let n = 0, name; (name = page.sheet(n)) !== undefined; n++) page.add_sheet(n, await bitmap('/root/build/bake-without-godot/' + name + '.png'));
  page.add_noise(await bitmap('/root/assets/shaders/harbor_noise.png'));
  const gl = canvas.getContext('webgl2');
  for (let n = 0, told; (told = page.draw(n)) !== undefined; n++) {
    // Asked for before anything is waited for: a canvas drawn by a card is empty once the browser has shown it.
    const picture = new Promise(done => canvas.toBlob(done));
    const fault = gl.getError();
    await tell('scene ' + n + ': ' + told + (fault ? ', WebGL fault ' + fault : ''));
    await fetch('/picture/' + n, { method: 'POST', body: await picture });
  }
  for (let n = 0, told; (told = page.buttons(n)) !== undefined; n++) {
    const picture = new Promise(done => canvas.toBlob(done));
    const fault = gl.getError();
    await tell('buttons ' + n + ': ' + told + (fault ? ', WebGL fault ' + fault : ''));
    await fetch('/picture/buttons/' + n, { method: 'POST', body: await picture });
  }
  const info = gl.getExtension('WEBGL_debug_renderer_info');
  await tell('drawn by ' + gl.getParameter(info ? info.UNMASKED_RENDERER_WEBGL : gl.RENDERER));
  const px = new Uint8Array(4), wait = () => gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px);
  for (const sheets of [8, 20]) {
    const told = page.long_list(2000, sheets);
    page.paint_only(200); page.again(2); wait();
    let from = performance.now(); page.paint_only(1000); const painting = (performance.now() - from) / 1000;
    from = performance.now(); page.again(10); const handing = (performance.now() - from) / 10; wait();
    const whole = (performance.now() - from) / 10;
    await tell('2000 pictures, ' + told + ': painter ' + painting.toFixed(3) + ' ms, with the calls to WebGL ' + handing.toFixed(3) + ' ms, until drawn ' + whole.toFixed(2) + ' ms');
  }
} catch (fault) { if (fault !== 'over') await tell('FAULT ' + (fault.stack || fault)); }
await fetch('/done', { method: 'POST' });
</script>`;

const told = [];
let held = null;
const server = createServer(async (request, answer) => {
  const parts = [];
  for await (const part of request) parts.push(part);
  const body = Buffer.concat(parts), path = decodeURIComponent(request.url);
  try {
    if (path === '/') return answer.setHeader('content-type', 'text/html').end(page);
    if (path === '/until-done') { held = answer; return; }
    if (path === '/told') { told.push(body.toString()); console.log(body.toString()); return answer.end(); }
    if (path === '/done') { answer.end(); held?.end(); return; }
    if (path.startsWith('/picture/buttons/')) {
      await mkdir(join(out, 'buttons'), { recursive: true });
      await writeFile(join(out, 'buttons', `${Number(path.slice(17))}.png`), body);
      return answer.end();
    }
    if (path.startsWith('/picture/')) { await writeFile(join(out, `${path.slice(9).replace(/[^a-z0-9-]/g, '')}.png`), body); return answer.end(); }
    if (path.includes('..')) throw new Error('outside');
    const [folder, rest] = path.startsWith('/built/') ? [built, path.slice(7)] : [root, path.slice(6)];
    if (path.endsWith('.js')) answer.setHeader('content-type', 'text/javascript');
    if (path.endsWith('.wasm')) answer.setHeader('content-type', 'application/wasm');
    answer.end(await readFile(join(folder, rest)));
  } catch { answer.statusCode = 404; answer.end(); }
});
// A list drawn by software takes seconds, in which nothing is asked; the browser counts on the connection being there after.
server.keepAliveTimeout = 600000;
server.listen(0, '127.0.0.1', () => {
  // It goes once the page has loaded, and the page is held loading by a picture that is answered last.
  const drawn = card ? ['--ignore-gpu-blocklist'] : ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'];
  const browser = spawn(chrome, ['--headless=new', ...drawn, '--no-first-run', '--disable-extensions', ...(profile ? [`--user-data-dir=${profile}`] : []), '--dump-dom', '--timeout=300000',
    `http://localhost:${server.address().port}/`], { stdio: 'ignore' });
  browser.on('exit', async () => {
    await writeFile(join(out, 'told.txt'), told.join('\n') + '\n');
    server.close(); server.closeAllConnections();
    process.exit(told.length && !told.some(line => line.includes('FAULT') || line.includes('fault')) ? 0 : 1);
  });
});
