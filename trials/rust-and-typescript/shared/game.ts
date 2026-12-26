// The game's own page as the third part of a run: it loads as always, in the frame the other two run in, and with this query
// times the same people on its own classes once its title is seen (src/dev/walking_trial.gd). What it tells is written down here.
import { ASLEEP_MS, HOW_TO_MEASURE, Recorder, round, spread } from "./record.ts";
export interface Told {
  title_seen_ms?: number; engine_age_ms?: number; comes_to?: number; over?: boolean;
  people?: number; steps_ms?: number[]; steps_in_one?: number; steps_measured?: number; second?: number; places?: string; two_frames_after_ms?: number;
}
type GameWindow = Window & typeof globalThis & { nappyTrial?: { ground: Uint8Array; how: typeof HOW_TO_MEASURE } };

export class GamePart {
  private recorder: Recorder; private printed: { at: number; line: string }[] = []; private places: Record<string, string[]> = {};
  /** `frame` is on the page already and empty. */
  constructor(private frame: HTMLIFrameElement, private run: string, private over: (error?: string) => void) {
    this.recorder = new Recorder("godot", run, () => this.window());
    frame.src = `../?debug=1&trial=walking&run=${run}`;
  }
  private window() { return this.frame.contentWindow as GameWindow; }
  /** Gives the engine's two large files an address of this run, as every file of the other two has, and notes when the game prints
   * what. Without it (a browser quicker than this) the record says what came from the cache. */
  async takeTheWindow() {
    const turn = new MessageChannel();
    while (this.frame.isConnected && this.window().location.href === "about:blank")
      await new Promise((next) => { turn.port1.onmessage = next; turn.port2.postMessage(0); });
    if (!this.frame.isConnected) return;
    const game = this.window(), fetched = game.fetch.bind(game), log = game.console.log.bind(game.console);
    game.fetch = (what, how) => typeof what === "string" && /\.(wasm|pck)$/.test(what) ? fetched(`${what}?fresh=${this.run}-godot`, { ...how, cache: "no-store" }) : fetched(what, how);
    game.console.log = (...words: unknown[]) => { this.printed.push({ at: game.performance.now(), line: String(words[0]) }); log(...words); };
  }
  async hear(told: Told) {
    const { recorder } = this, { record } = recorder;
    try {
      if (told.title_seen_ms !== undefined) {
        this.start(told.title_seen_ms, told.engine_age_ms ?? 0);
        recorder.save();
        const [ground, places] = await Promise.all([this.get("slice.bin").then((a) => a.arrayBuffer()), this.get("places.json").then((a) => a.json())]);
        this.places = places as Record<string, string[]>;
        // The game takes a typed array of its own window's.
        this.window().nappyTrial = { ground: new (this.window().Uint8Array)(ground), how: HOW_TO_MEASURE };
      }
      if (told.comes_to !== undefined) { recorder.comesTo(`${told.comes_to} people`); recorder.save(); }
      if (told.people !== undefined) {
        if (told.two_frames_after_ms! > ASLEEP_MS) recorder.wasAway();
        const should = this.places[told.people]?.[told.second! - 1], stand = await sumOf(told.places!);
        record.counts.push({
          people: told.people, step_ms: spread(told.steps_ms!), steps_in_one_measurement: told.steps_in_one!, steps_measured: told.steps_measured!,
          everybody_in_place: stand === should, looked_at_second: told.second!,
        });
        recorder.save();
      }
      if (told.over) { recorder.end(); this.over(); }
    } catch (error) {
      const why = error instanceof Error ? error.message : String(error);
      recorder.end(why); this.over(why);
    }
  }
  /** What the page had when it is taken away before its end. */
  stop(why: string) { this.recorder.end(why); }
  private start(title: number, age: number) {
    const page = this.window().performance, said = (what: string) => this.printed.find((p) => p.line.includes(what))?.at;
    const files = (page.getEntriesByType("resource") as PerformanceResourceTiming[]).filter((f) => /\.(js|wasm|pck)$/.test(new URL(f.name).pathname));
    const shows = page.getEntriesByName("first-contentful-paint")[0]?.startTime, or = (v?: number) => (v === undefined ? undefined : round(v));
    this.recorder.record.whole_game_start_ms = {
      page_shows_something: or(shows), engine_and_game_downloaded: files.length ? round(Math.max(...files.map((f) => f.responseEnd))) : undefined,
      engine_began: round(title - age), engine_ready: or(said("OpenGL API")), city_there: or(said("[Main] city generated")), title_seen: round(title),
    };
  }
  private async get(file: string): Promise<Response> {
    for (const again of ["", "-again"]) {
      try {
        const answer = await fetch(`${file}?fresh=${this.run}-godot${again}`, { cache: "no-store", signal: AbortSignal.timeout(30000) });
        if (!answer.ok) throw new Error(`the server answered ${answer.status}`);
        return answer;
      } catch (error) {
        const why = error instanceof Error ? error.message : String(error);
        if (again) throw new Error(`${file} did not load, tried twice: ${why}`);
        this.recorder.record.tried_again.push(`${file}: ${why}`);
      }
    }
    throw new Error(file);
  }
}
/** The first 16 digits of the places' SHA-256, as places.py writes them of the proof's own files. */
async function sumOf(places: string) {
  const bytes = Uint8Array.from(atob(places), (c) => c.charCodeAt(0));
  return [...new Uint8Array(await crypto.subtle.digest("SHA-256", bytes))].slice(0, 8).map((b) => b.toString(16).padStart(2, "0")).join("");
}
