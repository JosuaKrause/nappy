(() => {
  const C = window.__lag = { rows: [], marks: [], cur: null, nodraw: NODRAW, blobs: [], big: [] };
  const fresh = () => ({ draws: 0, inst: 0, tex: 0, texB: 0, buf: 0, bufB: 0, prog: 0, progMs: 0, sync: 0, syncMs: 0, texMs: 0 });
  C.cur = fresh();
  const P = WebGL2RenderingContext.prototype;
  const texel = (f, t) => (t === 0x1406 ? 4 : t === 0x140B ? 2 : 1) * (f === 0x1908 ? 4 : f === 0x1907 ? 3 : f === 0x1903 ? 1 : f === 0x8227 ? 2 : 4);
  for (const n of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced']) {
    const o = P[n];
    P[n] = function (...a) { C.cur.draws++; C.cur.inst += n.endsWith('Instanced') ? a[a.length - 1] : 1; if (!C.nodraw) return o.apply(this, a); };
  }
  for (const n of ['texImage2D', 'texSubImage2D']) {
    const o = P[n];
    P[n] = function (...a) {
      const t = performance.now(); const r = o.apply(this, a); const ms = performance.now() - t;
      const sub = n === 'texSubImage2D'; const w = sub ? a[4] : a[3], h = sub ? a[5] : a[4];
      const has = a.length < 9 || a[8] != null;
      const b = has ? w * h * texel(sub ? a[6] : a[6], sub ? a[7] : a[7]) : 0;
      C.cur.tex++; C.cur.texB += b; C.cur.texMs += ms;
      if (w * h > 60000) C.big.push([+performance.now().toFixed(1), n, w, h, b, +ms.toFixed(1)]);
      return r;
    };
  }
  for (const n of ['compressedTexImage2D', 'compressedTexSubImage2D']) { const o = P[n]; P[n] = function (...a) { C.cur.tex++; return o.apply(this, a); }; }
  for (const n of ['bufferData', 'bufferSubData']) {
    const o = P[n];
    P[n] = function (...a) {
      C.cur.buf++; const v = a[n === 'bufferData' ? 1 : 2]; const len = a[4] || a[3];
      C.cur.bufB += typeof v === 'number' ? 0 : (n === 'bufferData' ? (a[4] || (v ? v.byteLength : 0)) : (a[4] || (v ? v.byteLength : 0)));
      return o.apply(this, a);
    };
  }
  for (const n of ['compileShader', 'linkProgram', 'getProgramParameter', 'getShaderParameter']) {
    const o = P[n];
    P[n] = function (...a) { const t = performance.now(); const r = o.apply(this, a); if (n === 'linkProgram') C.cur.prog++; C.cur.progMs += performance.now() - t; return r; };
  }
  for (const n of ['readPixels', 'clientWaitSync', 'getBufferSubData', 'finish', 'getError', 'checkFramebufferStatus']) {
    const o = P[n];
    P[n] = function (...a) { const t = performance.now(); const r = o.apply(this, a); C.cur.sync++; C.cur.syncMs += performance.now() - t; return r; };
  }
  const raf = window.requestAnimationFrame.bind(window);
  window.requestAnimationFrame = cb => raf(ts => {
    C.cur = fresh(); const t = performance.now(); cb(ts); const e = performance.now();
    C.rows.push({ t: +t.toFixed(2), cpu: +(e - t).toFixed(2), ...C.cur });
  });
  for (const n of ['log', 'warn', 'error']) { const o = console[n].bind(console); console[n] = (...a) => { C.marks.push([+performance.now().toFixed(1), a.join(' ').slice(0, 300)]); o(...a); }; }
  const cu = URL.createObjectURL.bind(URL);
  URL.createObjectURL = b => { if (b instanceof Blob && b.type.includes('json')) b.text().then(x => C.blobs.push(x)); return cu(b); };
})();
