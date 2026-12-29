#!/usr/bin/env node
// The one server of the built page of the new game, packed as GitHub's pages are, on a port of this machine alone.
// look.mjs, try.mjs and kept.mjs serve with `servePage()`; `tools/game.sh serve` runs this file.
import { createServer } from 'node:http';
import { gzipSync } from 'node:zlib';
import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const USAGE = `usage: node serve.mjs [--help|-h] FOLDER [--port NUMBER] [--until-stdin-closes]

  FOLDER                a built page (tools/game.sh page)
  --port NUMBER         the port asked for first; where it is taken, or none is given, the system gives a free one
  --until-stdin-closes  ends when what started it goes, however it ends`;

// Only these are packed: a picture is packed already.
const KINDS = { html: 'text/html', js: 'text/javascript', wasm: 'application/wasm', json: 'application/json', txt: 'text/plain' };
const PICTURES = { webp: 'image/webp', png: 'image/png' };

// A script for `Page.addScriptToEvaluateOnNewDocument`: every new run of a page opened after it draws this city. A run draws
// its city by the browser's own chance (`Chance`, crates/ports), the one thing that would make two runs of a check differ, so
// each check says which it means. It works on a published page too, whose address names no city.
export const everyRunDraws = (city) => `Math.random = () => ${city} / 2 ** 32;`;

// Serves `page` and answers its address once it listens. `onSent` is told the bytes of each answer as they went over
// the line, `onMissing` each name that was asked for and is not there.
export async function servePage(page, { port = 0, onSent = () => {}, onMissing = () => {} } = {}) {
  const packed = new Map();
  const server = createServer(async (request, answer) => {
    // What is asked for may be no address at all (`//`), which is not found and not the end of the server.
    let name = null;
    try {
      name = new URL(request.url, 'http://x').pathname.slice(1) || 'index.html';
      const ending = name.split('.').pop();
      const kind = KINDS[ending];
      const file = await readFile(join(page, name.replaceAll('..', '')));
      if (kind && !packed.has(name)) packed.set(name, gzipSync(file));
      const body = packed.get(name) ?? file;
      onSent(body.length);
      answer.writeHead(200, { 'content-type': kind ?? PICTURES[ending] ?? 'application/octet-stream', 'cache-control': 'no-store', ...(kind && { 'content-encoding': 'gzip' }) }).end(body);
    } catch {
      if (name !== null && name !== 'favicon.ico') onMissing(name);
      answer.writeHead(404).end();
    }
  });
  const listen = (at) => new Promise((done, broke) => {
    server.once('error', broke);
    server.listen(at, '127.0.0.1', () => { server.off('error', broke); done(); });
  });
  await listen(port).catch((why) => {
    if (why.code !== 'EADDRINUSE') throw why;
    return listen(0);
  });
  return {
    address: `http://127.0.0.1:${server.address().port}`,
    close: () => { server.close(); server.closeAllConnections(); },
  };
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const refuse = (what) => { console.error(`serve.mjs: ${what}\n${USAGE}`); process.exit(2); };
  const words = process.argv.slice(2);
  if (words.includes('--help') || words.includes('-h')) { console.log(USAGE); process.exit(0); }
  let page = null, port = 0, isBound = false;
  while (words.length) {
    const word = words.shift();
    if (word === '--port' && /^\d+$/.test(words[0] ?? '') && Number(words[0]) < 65536) port = Number(words.shift());
    else if (word === '--until-stdin-closes') isBound = true;
    else if (!word.startsWith('-') && page === null) page = word;
    else refuse(`not understood: ${word}`);
  }
  if (page === null) refuse('no folder to serve');
  await readFile(join(page, 'index.html')).catch(() => refuse(`no page in ${page} (tools/game.sh page builds it)`));
  console.log((await servePage(page, { port })).address);
  if (isBound) process.stdin.on('end', () => process.exit(0)).resume();
}
