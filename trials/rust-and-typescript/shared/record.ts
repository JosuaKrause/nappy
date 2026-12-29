// What the pages write down, and where: every run is kept in the browser's own store, and a run is written again after
// every part, so that one cut off keeps what it has. Nothing is sent anywhere.
declare const PAGE_VERSION: string;
const KEY = "nappy-trial-runs";
export const WHAT_THIS_IS = "This is a small part of the game: only people walking, with no city being built, no cars, events, sound, text or saves. "
  + "Rust and TypeScript load that part alone. Godot loads the whole game first, so its start is the whole game's and stands in lines of its own. "
  + "The time of a step compares, since all three move the same people to the same places. It is only the walking: the whole game does a lot more in every step and in every picture.";
export const ORDER = ["rust", "typescript", "godot"] as const;
export type Which = (typeof ORDER)[number];
export const NAMES: Record<Which, string> = { rust: "Rust", typescript: "TypeScript", godot: "Godot" };
export const STARTING = "the start";
/** How all three time a step: after the first steps, in measurements the browser's clock can tell. */
export const HOW_TO_MEASURE = { counts: [200, 400, 800], warm_steps: 60, most_steps: 6000, longest_ms: 6000, block_ms: 12, most_in_one: 600 };
export const ASLEEP_MS = 2000;
export interface Spread { middle: number; most_of_100_95: number; longest: number; mean: number; measured: number }
export interface Counted {
  people: number; step_ms: Spread; steps_in_one_measurement: number; steps_measured: number;
  /** Rust and TypeScript alone. The processor's part of the drawing: what the graphics chip does afterwards is not in it. */
  people_drawn_on_average?: number; draw_ms_processor_only?: Spread; frames_in_one_measurement?: number; frame_ms?: Spread;
  pictures_a_second?: number; seconds_watched?: number;
  /** Godot alone, as the other two were compared when they were built: whether everybody stood, at that second, bit for bit where
   * the editor's Godot has him. */
  everybody_in_place?: boolean; looked_at_second?: number;
}
/** The whole game's start, in ms from the moment its page was asked for. */
export interface GameStart {
  /** The page's own first picture, before the engine has one. */
  page_shows_something?: number; engine_and_game_downloaded?: number;
  /** The engine runs; it has the graphics; the game's scripts are read and its city is there; the title is on the screen. */
  engine_began: number; engine_ready?: number; city_there?: number; title_seen: number;
}
export interface Loaded { file: string; kind: string; bytes: number; over_the_network: number; from: "network" | "cache" | "not told" }
export interface PageRecord {
  /** Godot alone. */
  whole_game_start_ms?: GameStart;
  first_thing_seen_ms?: number; first_step_ms?: number; all_pictures_there_ms?: number; code_running_ms?: number;
  /** True only when the browser tells of every file that it came over the net. */
  loaded_cold?: boolean | null;
  /** The canvas as the game sizes its own, the window in the screen's px; the game's view in it; whether it is turned. */
  canvas?: { width: number; height: number; view_width: number; view_height: number; turned: boolean }; files?: Loaded[]; counts: Counted[];
  /** Whether the page was hidden or stood still, and in which parts of it: figures of those parts do not count. */
  was_hidden: boolean; hidden_or_asleep_during: string[];
  tried_again: string[]; problems: string[]; finished: boolean; error?: string;
}
export interface Run {
  run: string; order: Which[]; started: string; page_version: string; browser: string; screen: Record<string, unknown>;
  timer_resolution_ms: number; processor_cores?: number; memory_gb?: number; screen_kept_awake: boolean; finished: boolean;
  pages: Partial<Record<Which, PageRecord>>;
}
export function runs(): Run[] {
  try { const kept: unknown = JSON.parse(localStorage.getItem(KEY) ?? "[]"); return Array.isArray(kept) ? (kept as Run[]) : []; } catch { return []; }
}
export function write(run: Run) {
  const kept = runs(), at = kept.findIndex((r) => r.run === run.run);
  if (at >= 0) kept[at] = run; else kept.push(run);
  try { localStorage.setItem(KEY, JSON.stringify(kept)); } catch { /* the table then shows less */ }
}
/** Begins a run of these parts, which are in the order of `ORDER`. */
export function begin(parts: Which[]): Run {
  const nav = navigator as Navigator & { deviceMemory?: number }, last = runs().filter((r) => [...r.order].sort().join() === [...parts].sort().join()).at(-1);
  const run: Run = {
    // Whoever comes first pays for the graphics' own start, so the order turns round from one run to the next.
    run: Date.now().toString(36), order: last ? [...last.order].reverse() : parts, started: new Date().toISOString(),
    page_version: PAGE_VERSION, browser: navigator.userAgent,
    screen: { width: screen.width, height: screen.height, pixel_ratio: devicePixelRatio, window_width: innerWidth, window_height: innerHeight },
    timer_resolution_ms: resolution(), processor_cores: navigator.hardwareConcurrency, memory_gb: nav.deviceMemory, screen_kept_awake: false,
    finished: false, pages: {},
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
export const emptyRecord = (): PageRecord => ({ counts: [], was_hidden: false, hidden_or_asleep_during: [], tried_again: [], problems: [], finished: false });

/** One page's part of the run: what it saves goes into the run it was opened for, or nowhere if it was opened by hand. */
export class Recorder {
  readonly record = emptyRecord();
  private part = STARTING; private over = false;
  /** `page` is the window whose files are told of: the game's own in the frame it runs in, whose part the start page writes down. */
  constructor(private which: Which, private run = new URLSearchParams(location.search).get("run") ?? "", private page: () => Window = () => window) {
    document.addEventListener("visibilitychange", () => { if (document.hidden) this.wasAway(); });
    if (document.hidden) this.wasAway();
    this.save();
  }
  /** The part of the page whatever happens now belongs to. */
  comesTo(part: string) { this.part = part; }
  wasAway() {
    if (this.over) return;
    this.record.was_hidden = true;
    if (!this.record.hidden_or_asleep_during.includes(this.part)) this.record.hidden_or_asleep_during.push(this.part);
    this.save();
  }
  save() {
    // A frame in which the browser tells of a page that did not load lets nobody read it. What was read before stays.
    try { this.record.files = loaded(this.page().performance); } catch { this.record.files ??= []; }
    this.record.loaded_cold = this.record.files.some((f) => f.from === "cache") ? false : !this.record.files.length || this.record.files.some((f) => f.from === "not told") ? null : true;
    const run = runs().find((r) => r.run === this.run);
    if (run && !run.finished) { run.pages[this.which] = this.record; write(run); }
    this.say(false);
  }
  end(error?: string) {
    if (this.over) return;
    if (error) this.record.error = error; else this.record.finished = true;
    this.save();
    this.over = true;
    this.say(true);
  }
  private say(over: boolean) { if (parent !== window) parent.postMessage({ trial: this.run, page: this.which, over }, location.origin); }
}
function loaded(performance: Performance): Loaded[] {
  const entries = [...performance.getEntriesByType("navigation"), ...performance.getEntriesByType("resource")] as PerformanceResourceTiming[];
  return entries.map((e) => {
    const path = new URL(e.name).pathname, end = path.split(".").pop() ?? "", over = e.transferSize ?? 0, bytes = e.encodedBodySize ?? 0;
    const kind = end === "js" ? "code" : end === "wasm" ? "compiled code" : end === "png" ? "pictures" : end === "bin" || end === "pck" ? "data" : "page";
    const told = e.transferSize !== undefined && (over > 0 || bytes > 0);
    return { file: path.split("/").slice(-2).join("/"), kind, bytes, over_the_network: over, from: !told ? "not told" : over >= bytes ? "network" : "cache" };
  });
}
