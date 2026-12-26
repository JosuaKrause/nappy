// The page the Rust and the TypeScript slice share: loading, WebGL and the measuring. What a language does itself is
// `Walkers`: the step, the choice of the pictures, the order by the feet and the numbers of every drawn person.
import { Recorder, round, spread, type Which } from "./record.ts";
export const COUNTS = [200, 400, 800], WATCHED_SECONDS = 8, STEP = 1000 / 30, FRAMES_IN_ONE = 20, NUMBERS = 8, SHEETS = 10;
const WARM_STEPS = 60, MOST_STEPS = 900, LONGEST_MS = 6000;
export interface Walkers {
  people(count: number, upright: boolean): void;
  step(times: number): void;
  /** Writes who is drawn, `into` of the way through the tick, of the sheets that are there (a bit each). */
  fill(into: number, sheets: number): { count: number; numbers: Float32Array; wanted: number; x: number; y: number };
}
const W = 26, H = 42, COLUMNS = 33;
const VERTEX = `#version 300 es
in vec2 corner; in vec4 a; in vec4 b; uniform vec4 view; uniform float solid; out vec2 uv; flat out vec3 tint;
void main() {
  vec2 at;
  if (solid > 0.5) { at = a.xy + corner * a.zw; uv = vec2(0); }
  else { at = a.xy + vec2((corner.x - 0.5) * ${W}.0, (corner.y - 1.0) * ${H}.0); uv = vec2((a.z + (b.x > 0.5 ? 1.0 - corner.x : corner.x)) / ${COLUMNS}.0, a.w + corner.y * 0.5); }
  tint = b.yzw; gl_Position = vec4((at - view.xy) * view.zw, 0, 1);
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

export async function run(which: Which, load: (bytes: ArrayBuffer, code?: Response) => Promise<Walkers>, codeFile?: string) {
  const recorder = new Recorder(which), record = recorder.record;
  record.code_running_ms = round(performance.now());
  const get = async (file: string) => {
    const answer = await fetch(recorder.fresh ? `${file}?fresh=${recorder.fresh}` : file);
    if (!answer.ok) throw new Error(`${file}: ${answer.status}`);
    return answer;
  };
  try {
    const canvas = document.querySelector("canvas")!, says = document.querySelector("p")!;
    const code = codeFile ? get(codeFile) : undefined;
    const bytes = await (await get("../slice.bin")).arrayBuffer();
    const walkers = await load(bytes, await code);
    const stage = new Stage(canvas, bytes), upright = innerHeight > innerWidth;
    let there = 0, asked = 0;
    const ask = (wanted: number) => {
      for (let i = 0; i < SHEETS; i++) {
        if (!(wanted & (1 << i)) || asked & (1 << i)) continue;
        asked |= 1 << i;
        void get(`../pictures/${i}.png`).then((a) => a.blob()).then((b) => createImageBitmap(b, { premultiplyAlpha: "premultiply" }))
          .then((picture) => { stage.take(i, picture); there |= 1 << i; });
      }
    };
    const draw = (into: number) => {
      const shown = walkers.fill(into, there);
      stage.draw(shown, upright);
      return shown.wanted;
    };
    walkers.people(COUNTS[0], upright);
    stage.draw({ ...walkers.fill(1, 0), count: 0 }, upright);
    record.first_thing_seen_ms = round(await frame());
    walkers.step(1);
    record.first_step_ms = round(performance.now());
    for (;;) {
      const wanted = draw(1);
      ask(wanted);
      const now = await frame();
      if (wanted && (wanted & ~there) === 0) { record.all_pictures_there_ms = round(now); break; }
      walkers.step(1);
    }
    recorder.save();
    for (const count of COUNTS) {
      says.textContent = `${count} people`;
      walkers.people(count, upright);
      const frames: number[] = [], drawn: number[] = [];
      let last = await frame(), left = 0, sum = 0, n = 0;
      const until = last + WATCHED_SECONDS * 1000, began = last;
      while (last < until) {
        const now = await frame();
        frames.push(now - last);
        left = Math.min(left + now - last, STEP * 4);
        last = now;
        while (left >= STEP) { walkers.step(1); left -= STEP; }
        const from = performance.now();
        ask(draw(left / STEP));
        sum += performance.now() - from;
        if (++n === FRAMES_IN_ONE) { drawn.push(sum / n); sum = n = 0; }
      }
      // The same steps from the start with nothing drawn, in measurements long enough for the browser's clock.
      walkers.people(count, false);
      let at = performance.now();
      walkers.step(WARM_STEPS);
      const one = Math.max(0.0005, (performance.now() - at) / WARM_STEPS), block = Math.min(150, Math.max(1, Math.ceil(12 / one)));
      const steps: number[] = [], start = performance.now();
      let done = 0;
      while (done < MOST_STEPS && performance.now() - start < LONGEST_MS) {
        at = performance.now(); walkers.step(block); steps.push((performance.now() - at) / block); done += block;
      }
      record.counts.push({
        people: count, step_ms: spread(steps), steps_in_one_measurement: block, steps_measured: done,
        draw_ms: spread(drawn), frames_in_one_measurement: FRAMES_IN_ONE, frame_ms: spread(frames),
        pictures_a_second: round((frames.length * 1000) / (last - began)), seconds_watched: WATCHED_SECONDS,
      });
      recorder.save();
    }
    says.textContent = "Done";
    recorder.finish();
  } catch (error) { recorder.fail(error); }
}
const frame = () => new Promise<number>((done) => requestAnimationFrame(() => done(performance.now())));

class Stage {
  private gl: WebGL2RenderingContext; private program: WebGLProgram; private people: WebGLBuffer; private ground: WebGLBuffer;
  private quads: number; private view: WebGLUniformLocation; private solid: WebGLUniformLocation;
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
  draw(shown: { count: number; numbers: Float32Array; x: number; y: number }, upright: boolean) {
    const gl = this.gl, w = upright ? 360 : 640, h = upright ? 640 : 360;
    const fit = Math.min(innerWidth / w, innerHeight / h), pw = Math.round(w * fit * devicePixelRatio), ph = Math.round(h * fit * devicePixelRatio);
    if (this.canvas.width !== pw || this.canvas.height !== ph) {
      this.canvas.width = pw; this.canvas.height = ph;
      this.canvas.style.width = `${w * fit}px`; this.canvas.style.height = `${h * fit}px`;
      gl.viewport(0, 0, pw, ph);
    }
    gl.uniform4f(this.view, shown.x, shown.y, 2 / w, -2 / h);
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
