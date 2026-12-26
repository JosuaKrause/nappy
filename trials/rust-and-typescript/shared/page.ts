// The page the Rust and the TypeScript slice share: loading, WebGL and the measuring. What a language does itself is
// `Walkers`: the step, the choice of the pictures, the order by the feet and the numbers of every drawn person.
import { ASLEEP_MS, HOW_TO_MEASURE, Recorder, round, spread, type Which } from "./record.ts";
export const WATCHED_SECONDS = 8, STEP = 1000 / 30, FRAMES_IN_ONE = 20, NUMBERS = 8, SHEETS = 10;
const { counts: COUNTS, warm_steps: WARM_STEPS, most_steps: MOST_STEPS, longest_ms: LONGEST_MS, block_ms: BLOCK_MS, most_in_one: MOST_IN_ONE } = HOW_TO_MEASURE;
export interface Walkers {
  people(count: number): void;
  step(times: number): void;
  /** Writes who is drawn, `into` of the way through the tick, of the sheets that are there (a bit each). */
  fill(into: number, sheets: number): { count: number; numbers: Float32Array; wanted: number; x: number; y: number };
}
const W = 26, H = 42, COLUMNS = 33;
const VERTEX = `#version 300 es
in vec2 corner; in vec4 a; in vec4 b; uniform vec4 view; uniform float solid, turned; out vec2 uv; flat out vec3 tint;
void main() {
  vec2 at;
  if (solid > 0.5) { at = a.xy + corner * a.zw; uv = vec2(0); }
  else { at = a.xy + vec2((corner.x - 0.5) * ${W}.0, (corner.y - 1.0) * ${H}.0); uv = vec2((a.z + (b.x > 0.5 ? 1.0 - corner.x : corner.x)) / ${COLUMNS}.0, a.w + corner.y * 0.5); }
  tint = b.yzw; at = (at - view.xy) * view.zw; gl_Position = vec4(turned > 0.5 ? -at.yx : vec2(at.x, -at.y), 0, 1);
}`;
const FRAGMENT = `#version 300 es
precision highp float; in vec2 uv; flat in vec3 tint; uniform sampler2D sheet; uniform float solid; out vec4 c;
void main() {
  if (solid > 0.5) { c = vec4(tint, 1); return; }
  vec2 at = vec2(uv.x, uv.y / ${SHEETS}.0);
  vec4 body = texture(sheet, at) * vec4(tint, 1), trim = texture(sheet, at + vec2(0, 0.5 / ${SHEETS}.0));
  c = trim + body * (1.0 - trim.a);
}`;
// building, sidewalk, road, crossing, park, square, alley, playground, home
const GROUND = [0x7d6f63, 0xb7b1a4, 0x5b5e63, 0x8b8d8f, 0x74895f, 0xa79f90, 0x6d675f, 0x8f8a68, 0x8a6f5e];

export type Get = <T>(file: string, what: string, read: (answer: Response) => Promise<T>) => Promise<T>;

export async function run(which: Which, load: (bytes: Promise<ArrayBuffer>, get: Get) => Promise<Walkers>) {
  const recorder = new Recorder(which), record = recorder.record, says = document.querySelector("p")!;
  record.code_running_ms = round(performance.now());
  // An address no other page and no other run has, so that nothing comes from the browser's cache.
  const fresh = `${new URLSearchParams(location.search).get("run") ?? Date.now().toString(36)}-${which}`;
  const get: Get = async (file, what, read) => {
    for (const again of ["", "-again"]) {
      try {
        const answer = await fetch(`${file}?fresh=${fresh}${again}`, { cache: "no-store", signal: AbortSignal.timeout(30000) });
        if (!answer.ok) throw new Error(`the server answered ${answer.status}`);
        return await read(answer);
      } catch (error) {
        const why = error instanceof Error ? error.message : String(error);
        if (again) throw new Error(`${what} did not load, tried twice: ${why}`);
        record.tried_again.push(`${what}: ${why}`);
      }
    }
    throw new Error(what);
  };
  // The time until the next picture; one that takes seconds is a phone asleep.
  let last = performance.now();
  const frame = async () => {
    const now = await new Promise<number>((done) => requestAnimationFrame(() => done(performance.now())));
    if (now - last > ASLEEP_MS) recorder.wasAway();
    return (last = now);
  };
  // What was drawn is on the screen once a frame has gone by after the one it was drawn in.
  const shown = async () => { await frame(); return frame(); };
  try {
    const canvas = document.querySelector("canvas")!, data = get("../slice.bin", "The ground's file", (a) => a.arrayBuffer());
    const [bytes, walkers] = await Promise.all([data, load(data, get)]);
    const stage = new Stage(canvas, bytes);
    let there = 0, asked = 0, missing = 0;
    const ask = (wanted: number) => {
      for (let i = 0; i < SHEETS; i++) {
        if (!(wanted & (1 << i)) || asked & (1 << i)) continue;
        asked |= 1 << i;
        get(`../pictures/${i}.png`, `Sheet ${i + 1} of the pictures`, async (a) => createImageBitmap(await a.blob(), { premultiplyAlpha: "premultiply" }))
          .then((picture) => { stage.take(i, picture); there |= 1 << i; })
          .catch((error: unknown) => { missing |= 1 << i; record.problems.push(error instanceof Error ? error.message : String(error)); recorder.save(); });
      }
    };
    const draw = (into: number) => {
      const people = walkers.fill(into, there);
      stage.draw(people);
      return people;
    };
    walkers.people(COUNTS[0]);
    stage.draw({ ...walkers.fill(1, 0), count: 0 });
    record.canvas = stage.size();
    last = performance.now();
    record.first_thing_seen_ms = round(await shown());
    recorder.save();
    walkers.step(1);
    record.first_step_ms = round(performance.now());
    for (;;) {
      const given = there, { wanted } = draw(1);
      ask(wanted);
      if (wanted && (wanted & ~given) === 0) { record.all_pictures_there_ms = round(await shown()); break; }
      if (wanted && (wanted & ~(there | missing)) === 0 && missing) break; // the people of the missing sheet are never drawn
      await frame();
      walkers.step(1);
    }
    for (const count of COUNTS) {
      recorder.comesTo(`${count} people`);
      recorder.save();
      says.textContent = `${count} people`;
      walkers.people(count);
      const frames: number[] = [], drawn: number[] = [];
      let before = await frame(), left = 0, sum = 0, n = 0, people = 0;
      const began = before, until = began + WATCHED_SECONDS * 1000;
      while (before < until) {
        const now = await frame();
        frames.push(now - before);
        left = Math.min(left + now - before, STEP * 4);
        before = now;
        while (left >= STEP) { walkers.step(1); left -= STEP; }
        const from = performance.now(), picture = draw(left / STEP);
        sum += performance.now() - from;
        ask(picture.wanted);
        people += picture.count;
        if (++n === FRAMES_IN_ONE) { drawn.push(sum / n); sum = n = 0; }
      }
      // The same steps from the start with nothing drawn, in measurements long enough for the browser's clock.
      const block = howManyInOne(walkers, count);
      walkers.people(count);
      walkers.step(WARM_STEPS);
      const steps: number[] = [], start = performance.now();
      let done = 0;
      while (done < MOST_STEPS && performance.now() - start < LONGEST_MS) {
        const at = performance.now();
        walkers.step(block); steps.push((performance.now() - at) / block); done += block;
      }
      last = performance.now();
      await frame(); // the browser says now if the page was hidden meanwhile
      record.counts.push({
        people: count, people_drawn_on_average: round(people / frames.length), step_ms: spread(steps), steps_in_one_measurement: block,
        steps_measured: done, draw_ms_processor_only: spread(drawn), frames_in_one_measurement: FRAMES_IN_ONE, frame_ms: spread(frames),
        pictures_a_second: round((frames.length * 1000) / (before - began)), seconds_watched: WATCHED_SECONDS,
      });
    }
    says.textContent = "Done";
    recorder.end();
  } catch (error) {
    const why = error instanceof Error ? error.message : String(error);
    says.textContent = `Stopped. ${why}`;
    recorder.end(why);
  }
}
/** How many steps make one measurement the clock can tell. */
function howManyInOne(walkers: Walkers, count: number) {
  walkers.people(count);
  walkers.step(WARM_STEPS);
  for (let n = 10; ; n *= 2) {
    const from = performance.now();
    walkers.step(n);
    const took = performance.now() - from;
    if (took >= BLOCK_MS || n >= MOST_IN_ONE) return Math.min(MOST_IN_ONE, Math.max(1, Math.ceil((n * BLOCK_MS) / Math.max(took, 0.001))));
  }
}

class Stage {
  private gl: WebGL2RenderingContext; private program: WebGLProgram; private people: WebGLBuffer; private ground: WebGLBuffer;
  private quads: number; private view: WebGLUniformLocation; private solid: WebGLUniformLocation; private turned: WebGLUniformLocation;
  private box = { width: 0, height: 0, view_width: 0, view_height: 0, turned: false };
  constructor(private canvas: HTMLCanvasElement, bytes: ArrayBuffer) {
    const gl = canvas.getContext("webgl2", { alpha: false, antialias: false });
    if (!gl) throw new Error("no WebGL 2 here");
    this.gl = gl;
    const program = (this.program = gl.createProgram()!);
    for (const [kind, text] of [[gl.VERTEX_SHADER, VERTEX], [gl.FRAGMENT_SHADER, FRAGMENT]] as const) {
      const shader = gl.createShader(kind)!;
      gl.shaderSource(shader, text); gl.compileShader(shader); gl.attachShader(program, shader);
    }
    ["corner", "a", "b"].forEach((name, i) => gl.bindAttribLocation(program, i, name));
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(`the shader does not link: ${gl.getProgramInfoLog(program)}`);
    gl.useProgram(program);
    this.view = gl.getUniformLocation(program, "view")!; this.solid = gl.getUniformLocation(program, "solid")!;
    this.turned = gl.getUniformLocation(program, "turned")!;
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([0, 0, 1, 0, 0, 1, 1, 1]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    for (const i of [1, 2]) { gl.enableVertexAttribArray(i); gl.vertexAttribDivisor(i, 1); }
    const quads = groundQuads(bytes);
    this.quads = quads.length / NUMBERS;
    this.ground = gl.createBuffer()!;
    gl.bindBuffer(gl.ARRAY_BUFFER, this.ground); gl.bufferData(gl.ARRAY_BUFFER, quads, gl.STATIC_DRAW);
    this.people = gl.createBuffer()!;
    gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
    gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, W * COLUMNS, H * 2 * SHEETS);
    for (const p of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, p, gl.LINEAR);
    for (const p of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T]) gl.texParameteri(gl.TEXTURE_2D, p, gl.CLAMP_TO_EDGE);
    gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
  }
  take(sheet: number, picture: ImageBitmap) {
    const gl = this.gl;
    gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, sheet * H * 2, gl.RGBA, gl.UNSIGNED_BYTE, picture);
  }
  size() { return this.box; }
  /** The canvas is the whole window in the screen's own px, as the game's is, and the view as large as fits it. Held upright
   * the view is turned a quarter, as the game turns its own there, so that the same ground and people are drawn. */
  private fit() {
    const width = Math.floor(innerWidth * devicePixelRatio), height = Math.floor(innerHeight * devicePixelRatio);
    if (this.box.width === width && this.box.height === height) return;
    const turned = height > width, long = Math.max(width, height), short = Math.min(width, height), by = Math.min(long / 640, short / 360);
    const w = Math.round((turned ? 360 : 640) * by), h = Math.round((turned ? 640 : 360) * by);
    this.box = { width, height, view_width: w, view_height: h, turned };
    this.canvas.width = width; this.canvas.height = height;
    this.gl.viewport((width - w) >> 1, (height - h) >> 1, w, h);
  }
  draw(shown: { count: number; numbers: Float32Array; x: number; y: number }) {
    const gl = this.gl;
    this.fit();
    gl.enable(gl.SCISSOR_TEST);
    gl.scissor((this.box.width - this.box.view_width) >> 1, (this.box.height - this.box.view_height) >> 1, this.box.view_width, this.box.view_height);
    gl.uniform4f(this.view, shown.x, shown.y, 2 / 640, 2 / 360);
    gl.uniform1f(this.turned, this.box.turned ? 1 : 0);
    gl.uniform1f(this.solid, 1);
    gl.bindBuffer(gl.ARRAY_BUFFER, this.ground); this.point();
    gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, this.quads);
    if (!shown.count) return;
    gl.uniform1f(this.solid, 0);
    gl.bindBuffer(gl.ARRAY_BUFFER, this.people);
    gl.bufferData(gl.ARRAY_BUFFER, shown.numbers.subarray(0, shown.count * NUMBERS), gl.STREAM_DRAW); this.point();
    gl.drawArraysInstanced(gl.TRIANGLE_STRIP, 0, 4, shown.count);
  }
  private point() {
    this.gl.vertexAttribPointer(1, 4, this.gl.FLOAT, false, NUMBERS * 4, 0);
    this.gl.vertexAttribPointer(2, 4, this.gl.FLOAT, false, NUMBERS * 4, 16);
  }
}
/** The ground as plain rectangles, a row of like tiles each. */
function groundQuads(bytes: ArrayBuffer): Float32Array {
  const n = new DataView(bytes).getUint32(4, true), d = new Float64Array(bytes, 8, n), types = new Uint8Array(bytes, 8 + n * 8);
  const [w, h] = d, out: number[] = [];
  const starts = (at: number, count: number) => {
    const s = [0];
    for (let i = 0; i < count; i++) s.push(s[i] + d[at + 5 + (i % d[at])]);
    return s;
  };
  const xs = starts(d[8], w), ys = starts(d[9], h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; ) {
    let end = x + 1;
    const type = types[y * w + x], c = GROUND[type] ?? GROUND[0];
    while (end < w && types[y * w + end] === type) end++;
    out.push(xs[x], ys[y], xs[end] - xs[x], ys[y + 1] - ys[y], 0, (c >> 16) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255);
    x = end;
  }
  return new Float32Array(out);
}
