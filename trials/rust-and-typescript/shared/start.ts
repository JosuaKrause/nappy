import { begin, emptyRecord, NAMES, ORDER, runs, STARTING, WHAT_THIS_IS, write, type PageRecord, type Run, type Which } from "./record.ts";
const NOTHING_HEARD_FOR = 100; // seconds the page is in front without a word of the part that runs
const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;
const go = $<HTMLButtonElement>("go"), save = $<HTMLButtonElement>("save"), table = $("table"), says = $("says"), kept = $("kept"), running = $("running"), awake = $("awake");
$("what").textContent = WHAT_THIS_IS;

/** Keeps the screen on while the test runs. Asked within the tap, which Safari wants; a lock goes when the page is hidden. */
class Awake {
  private lock: WakeLockSentinel | null = null; private wanted = false;
  constructor() { document.addEventListener("visibilitychange", () => { if (this.wanted && !document.hidden) void this.ask(); }); }
  async ask(): Promise<boolean> {
    this.wanted = true;
    try { this.lock = await navigator.wakeLock.request("screen"); } catch { this.lock = null; }
    awake.hidden = this.lock !== null;
    return this.lock !== null;
  }
  letGo() { this.wanted = false; void this.lock?.release(); this.lock = null; }
}
const screenOn = new Awake();

go.onclick = async () => {
  go.disabled = true;
  running.hidden = false;
  const asked = screenOn.ask(), run = begin();
  run.screen_kept_awake = await Promise.race([asked, new Promise<boolean>((no) => setTimeout(() => no(false), 1000))]);
  write(run);
  for (const which of run.order) await runOne(run.run, which);
  const all = runs().find((r) => r.run === run.run);
  if (all) { all.finished = true; write(all); }
  screenOn.letGo();
  running.hidden = true;
  go.disabled = false;
  show();
  says.scrollIntoView();
};
/** Opens one page in a frame of its own over this one, and waits until it is over or nothing is heard of it any more. */
function runOne(id: string, which: Which): Promise<void> {
  return new Promise((done) => {
    const frame = document.createElement("iframe");
    let quiet = 0;
    const over = (error?: string) => {
      clearInterval(clock); removeEventListener("message", hear); frame.remove();
      const run = runs().find((r) => r.run === id);
      if (error && run) { const page = (run.pages[which] ??= emptyRecord()); page.error ??= error; page.finished = false; write(run); }
      setTimeout(done, 300);
    };
    const hear = (e: MessageEvent<{ trial?: string; page?: string; over?: boolean; error?: string }>) => {
      if (e.source !== frame.contentWindow || e.data.trial !== id || e.data.page !== which) return;
      quiet = 0;
      if (e.data.over) over(e.data.error);
    };
    const clock = setInterval(() => { if (!document.hidden && ++quiet > NOTHING_HEARD_FOR) over(`Nothing was heard of the page for ${NOTHING_HEARD_FOR} seconds`); }, 1000);
    addEventListener("message", hear);
    frame.src = `${which}/?run=${id}`;
    running.append(frame);
  });
}
save.onclick = () => {
  const all = runs();
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([JSON.stringify({ what_this_is: WHAT_THIS_IS, runs: all }, null, 1)], { type: "application/json" }));
  link.download = `nappy-trial-${all.length}-runs-${new Date().toISOString().slice(0, 19).replace(/[:T]/g, "-")}.json`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
};
function show() {
  const all = runs(), run = all.at(-1);
  if (!run) return;
  save.hidden = false;
  go.textContent = "Run the test again";
  kept.textContent = all.length === 1 ? "One run is kept. Its file holds everything measured." : `${all.length} runs are kept, and the one file holds them all. The table shows the last one.`;
  const pages = ORDER.map((w) => run.pages[w]);
  const away = (p: PageRecord | undefined, part: string) => p?.hidden_or_asleep_during.includes(part) ?? false;
  const start = (p: PageRecord | undefined, v?: number) =>
    v === undefined ? "–" : away(p, STARTING) ? "does not count, the page was hidden"
      : `${(v / 1000).toFixed(2)} s${p?.loaded_cold ? "" : p?.loaded_cold === false ? " (partly from the cache)" : " (cache or net not told)"}`;
  const ms = (v: number) => `${v < 0.1 ? v.toFixed(3) : v.toFixed(2)} ms`;
  const of = (n: number, what: (c: PageRecord["counts"][number]) => string) => (p: PageRecord | undefined) => {
    const c = p?.counts.find((c) => c.people === n);
    return !c ? "–" : away(p, `${n} people`) ? "does not count, the page was hidden" : what(c);
  };
  const rows: [string, (p: PageRecord | undefined) => string][] = [
    ["The ground is seen after", (p) => start(p, p?.first_thing_seen_ms)],
    ["The people are drawn after", (p) => start(p, p?.all_pictures_there_ms)],
    ["Loaded for it", (p) => (p?.files ? `${(p.files.reduce((s, f) => s + f.bytes, 0) / 1e6).toFixed(2)} MB` : "–")],
    ...[200, 400, 800].flatMap((n): typeof rows => [
      [`Moving ${n} people one step`, of(n, (c) => ms(c.step_ms.middle))],
      ["Drawing those in view, the processor's part alone", of(n, (c) => `${ms(c.draw_ms_processor_only.mean)} for ${c.people_drawn_on_average.toFixed(0)} drawn on average`)],
      ["Pictures a second", of(n, (c) => c.pictures_a_second.toFixed(0))]]),
  ];
  const cell = (kind: string, text: string) => { const c = document.createElement(kind); c.textContent = text; return c; };
  const lines = [["", ...ORDER.map((w) => NAMES[w])], ...rows.map(([name, what]) => [name, ...pages.map(what)])];
  table.replaceChildren(...lines.map((line, l) => { const tr = document.createElement("tr"); tr.append(...line.map((t, i) => cell(l === 0 || i === 0 ? "th" : "td", t))); return tr; }));
  const words: string[] = [];
  ORDER.forEach((w, i) => {
    const p = pages[i], name = NAMES[w];
    if (!p?.finished) words.push(`${name} did not run to its end${p?.error ? `: ${p.error}` : ""}. What it had measured is kept.`);
    if (p?.was_hidden) words.push(`${name} was hidden or the phone slept during ${p.hidden_or_asleep_during.join(" and ")}. Those figures do not count: tap "Run the test again".`);
    for (const problem of p?.problems ?? []) words.push(`${name}: ${problem}. The people of that sheet are not drawn.`);
  });
  says.replaceChildren(...(words.length ? words : ["Both ran to their end."]).map((w) => cell("p", w)));
}
show();
