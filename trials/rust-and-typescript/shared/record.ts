// What the three pages write down, and where: one entry of the browser's own store for a whole run, written again after
// every part, so that a run cut off keeps what it has. Nothing is sent anywhere.
declare const PAGE_VERSION: string;
const KEY = "nappy-trial";
export const ORDER = ["rust", "typescript"] as const;
export type Which = (typeof ORDER)[number];
export interface Spread { middle: number; most_of_100_95: number; longest: number; mean: number; measured: number }
export interface Counted {
  people: number; step_ms: Spread; steps_in_one_measurement: number; steps_measured: number;
  draw_ms: Spread; frames_in_one_measurement: number; frame_ms: Spread; pictures_a_second: number; seconds_watched: number;
}
export interface PageRecord {
  first_thing_seen_ms?: number; first_step_ms?: number; all_pictures_there_ms?: number; code_running_ms?: number;
  bytes?: Record<string, { files: number; bytes: number; over_the_network: number; from_the_cache: number }>;
  counts: Counted[]; was_hidden?: boolean; finished?: boolean; error?: string; notes?: Record<string, unknown>;
}
export interface Run {
  run: string; order: Which[]; started: string; page_version: string; browser: string; screen: Record<string, unknown>;
  timer_resolution_ms: number; processor_cores?: number; memory_gb?: number; finished: boolean; pages: Partial<Record<Which, PageRecord>>;
}
export function read(): Run | null {
  try { return JSON.parse(localStorage.getItem(KEY) ?? "null") as Run | null; } catch { return null; }
}
export function write(run: Run) { try { localStorage.setItem(KEY, JSON.stringify(run)); } catch { /* the table then shows less */ } }
export function begin(): Run {
  const nav = navigator as Navigator & { deviceMemory?: number };
  const run: Run = {
    // Whoever comes first pays for the graphics' own start, so the order turns round from one run to the next.
    run: Date.now().toString(36), order: read()?.order?.slice().reverse() ?? [...ORDER], started: new Date().toISOString(), page_version: PAGE_VERSION, browser: navigator.userAgent,
    screen: { width: screen.width, height: screen.height, pixel_ratio: devicePixelRatio, window_width: innerWidth, window_height: innerHeight },
    timer_resolution_ms: resolution(), processor_cores: navigator.hardwareConcurrency, memory_gb: nav.deviceMemory, finished: false, pages: {},
  };
  write(run);
  return run;
}
function resolution(): number {
  let least = Infinity;
  for (let i = 0; i < 20; i++) {
    const from = performance.now();
    let to = from;
    while (to === from) to = performance.now();
    least = Math.min(least, to - from);
  }
  return Math.round(least * 10000) / 10000;
}
export function spread(values: number[]): Spread {
  const v = [...values].sort((a, b) => a - b), at = (s: number) => round(v[Math.min(v.length - 1, Math.floor(v.length * s))] ?? 0);
  return { middle: at(0.5), most_of_100_95: at(0.95), longest: at(1), mean: round(v.reduce((a, b) => a + b, 0) / Math.max(1, v.length)), measured: v.length };
}
export const round = (v: number) => Math.round(v * 10000) / 10000;

/** One page's part of the run: what it saves goes into the run it was opened for, or nowhere if it was opened by hand. */
export class Recorder {
  readonly record: PageRecord = { counts: [] };
  private run: Run | null;
  readonly fresh: string;
  constructor(private which: Which) {
    this.fresh = new URLSearchParams(location.search).get("run") ?? "";
    const run = read();
    this.run = run && run.run === this.fresh && !run.finished ? run : null;
    addEventListener("visibilitychange", () => { if (document.hidden) { this.record.was_hidden = true; this.save(); } });
    this.save();
  }
  save() {
    this.record.bytes = loaded();
    if (this.run) { this.run.pages[this.which] = this.record; write(this.run); }
  }
  fail(error: unknown) { this.record.error = String(error); this.save(); this.goOn(); }
  finish() { this.record.finished = true; this.save(); this.goOn(); }
  private goOn() {
    if (!this.run) return;
    const next = this.run.order[this.run.order.indexOf(this.which) + 1];
    if (!next) { this.run.finished = true; write(this.run); }
    setTimeout(() => location.replace(next ? `../${next}/?run=${this.fresh}` : "../?done=1"), 300);
  }
}
function loaded() {
  const kinds: NonNullable<PageRecord["bytes"]> = {};
  const entries = [...performance.getEntriesByType("navigation"), ...performance.getEntriesByType("resource")] as PerformanceResourceTiming[];
  for (const e of entries) {
    const end = new URL(e.name).pathname.split(".").pop() ?? "";
    const kind = end === "js" ? "code" : end === "wasm" ? "compiled code" : end === "png" ? "pictures" : end === "pck" ? "game file" : end === "bin" ? "data" : "page";
    const k = (kinds[kind] ??= { files: 0, bytes: 0, over_the_network: 0, from_the_cache: 0 });
    k.files++; k.bytes += e.encodedBodySize; k.over_the_network += e.transferSize;
    if (e.transferSize === 0 && e.encodedBodySize > 0) k.from_the_cache++;
  }
  return kinds;
}
