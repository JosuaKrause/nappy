// node run.mjs --browser CHROME --site DIR --query Q --out FILE --throttle N --plan 'press:Space;wait:3000;mark:x;hold:ArrowRight:8000;until:TEXT;shot:NAME'
import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { readFile, writeFile, mkdtemp, rm } from 'node:fs/promises';
import { join, resolve, extname, sep } from 'node:path';
import { parseArgs } from 'node:util';
import { tmpdir, loadavg } from 'node:os';
const o = parseArgs({ options: { site: { type: 'string' }, query: { type: 'string', default: '' }, out: { type: 'string' }, throttle: { type: 'string', default: '1' }, plan: { type: 'string' }, nodraw: { type: 'boolean', default: false }, dpr: { type: 'string', default: '2.625' }, size: { type: 'string', default: '412x860' }, gl: { type: 'string', default: 'swiftshader' }, profile: { type: 'boolean', default: false }, browser: { type: 'string' } } }).values;
const here = import.meta.dirname, root = resolve(o.site);
const pause = ms => new Promise(r => setTimeout(r, ms));
const server = createServer(async (q, s) => { try { const p = resolve(root, '.' + new URL(q.url, 'http://x').pathname); const f = p === root ? join(root, 'index.html') : p; if (f !== root && !f.startsWith(root + sep)) throw 0; const b = await readFile(f); s.setHeader('Cross-Origin-Opener-Policy','same-origin');s.setHeader('Cross-Origin-Embedder-Policy','require-corp');s.setHeader('Content-Type', ({ '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm' })[extname(f)] || 'application/octet-stream'); s.end(b); } catch { s.writeHead(404); s.end(); } });
await new Promise(r => server.listen(0, '127.0.0.1', r));
const url = `http://127.0.0.1:${server.address().port}`;
const profile = await mkdtemp(join(tmpdir(), 'nappy-lag-'));
const args = ['--headless=new', '--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader', `--use-angle=${o.gl}`, '--disable-background-timer-throttling', '--disable-renderer-backgrounding', '--disable-backgrounding-occluded-windows', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', '--disable-gpu-vsync', '--ignore-gpu-blocklist', 'about:blank'];
const browser = spawn(o.browser, args, { stdio: ['ignore', 'ignore', 'pipe'] });
let blog = ''; browser.stderr.on('data', d => blog += d);
const logs = [], errors = [];
let ws, seq = 0; const pend = new Map();
const call = (m, p = {}) => new Promise((r, j) => { const id = ++seq; pend.set(id, [r, j]); ws.send(JSON.stringify({ id, method: m, params: p })); });
const ev = async e => { const r = await call('Runtime.evaluate', { expression: e, returnByValue: true, awaitPromise: true }); if (r.exceptionDetails) throw new Error(JSON.stringify(r.exceptionDetails)); return r.result.value; };
const until = async (f, label, ms = 420000) => { const t = Date.now(); while (Date.now() - t < ms) { const r = await f(); if (r) return r; await pause(100); } throw new Error('timeout ' + label + '\n' + logs.slice(-8).join('\n') + blog.slice(-800)); };
const K = { Space: [' ', 32], ArrowRight: ['ArrowRight', 39], ArrowLeft: ['ArrowLeft', 37], ArrowUp: ['ArrowUp', 38], ArrowDown: ['ArrowDown', 40] };
const down = c => call('Input.dispatchKeyEvent', { type: 'keyDown', key: K[c][0], code: c, windowsVirtualKeyCode: K[c][1] });
const up = c => call('Input.dispatchKeyEvent', { type: 'keyUp', key: K[c][0], code: c, windowsVirtualKeyCode: K[c][1] });
let failed = null; const load0 = loadavg()[0];
try {
  const port = await until(async () => { try { return (await readFile(join(profile, 'DevToolsActivePort'), 'utf8')).split('\n')[0]; } catch { return 0; } }, 'cdp', 60000);
  const target = await (await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, { method: 'PUT' })).json();
  ws = new WebSocket(target.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
  ws.onmessage = e => { const m = JSON.parse(e.data); if (m.id) { const [r, j] = pend.get(m.id); pend.delete(m.id); m.error ? j(new Error(JSON.stringify(m.error))) : r(m.result); } else if (m.method === 'Runtime.consoleAPICalled') logs.push(m.params.args.map(a => a.value ?? a.description ?? '').join(' ')); else if (m.method === 'Runtime.exceptionThrown') errors.push(JSON.stringify(m.params.exceptionDetails).slice(0, 500)); };
  await call('Runtime.enable'); await call('Page.enable'); await call('Network.enable');
  await call('Network.setBlockedURLs', { urls: ['https://*', 'http://*.com/*'] });
  const [w, h] = o.size.split('x').map(Number);
  await call('Emulation.setDeviceMetricsOverride', { width: w, height: h, deviceScaleFactor: +o.dpr, mobile: true });
  await call('Emulation.setTouchEmulationEnabled', { enabled: true });
  await call('Page.addScriptToEvaluateOnNewDocument', { source: (await readFile(join(here, 'shim.js'), 'utf8')).replace('NODRAW', String(o.nodraw)) });
  const t0 = Date.now();
  await call('Page.navigate', { url: `${url}/${o.query}` });
  let seen = 0;
  for (const step of o.plan.split(';')) {
    const [verb, a, b] = step.split(':');
    if (verb === 'wait') await pause(+a);
    else if (verb === 'until') { await until(() => { const i = logs.findIndex((l, k) => k >= seen && l.includes(a)); if (i < 0) return false; seen = i + 1; return true; }, a); }
    else if (verb === 'throttle') await call('Emulation.setCPUThrottlingRate', { rate: +(a || o.throttle) });
    else if (verb === 'press') { await down(a); await pause(100); await up(a); }
    else if (verb === 'hold') { await down(a); await pause(+b); await up(a); }
    else if (verb === 'mark') await ev(`__lag.marks.push([performance.now(), 'MARK ${a}'])`);
    else if (verb === 'nodraw') await ev(`__lag.nodraw=${a}`);
    else if (verb === 'eval') await ev(step.slice(5));
    else if (verb === 'profile') { if (a === 'on') { await call('Profiler.enable'); await call('Profiler.start'); } else { const p = await call('Profiler.stop'); await writeFile(o.out.replace('.json', '.cpuprofile'), JSON.stringify(p.profile)); } }
    else if (verb === 'shot') { const c = await call('Page.captureScreenshot', { format: 'jpeg', quality: 70 }); await writeFile(o.out.replace('.json', `-${a}.jpg`), Buffer.from(c.data, 'base64')); }
    process.stdout.write(`${((Date.now() - t0) / 1000).toFixed(1)}s ${step}\n`);
  }
} catch (e) { failed = String(e.stack || e); console.error(failed); }
try { await call('Emulation.setCPUThrottlingRate', { rate: 1 }); const d = await ev('JSON.stringify({rows:__lag.rows,marks:__lag.marks,big:__lag.big,blobs:__lag.blobs,isolated:window.crossOriginIsolated,logs:null,canvas:[document.querySelector("canvas").width,document.querySelector("canvas").height],heap:performance.memory&&performance.memory.usedJSHeapSize})'); const x = JSON.parse(d); x.opts = o; x.load = [load0, loadavg()[0]]; x.errors = errors; x.logs = logs.slice(0,200); x.failed = failed; await writeFile(o.out, JSON.stringify(x)); } catch (e) { console.error('no data', e.message); }
try { await call('Browser.close'); } catch {}
await pause(1500); browser.kill('SIGKILL'); server.closeAllConnections(); server.close();
await rm(profile, { recursive: true, force: true, maxRetries: 5, retryDelay: 300 });
process.exit(failed ? 1 : 0);
