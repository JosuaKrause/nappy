import { begin, ORDER, read, type Run, type Which } from "./record.ts";
const NAMES: Record<Which, string> = { rust: "Rust", typescript: "TypeScript" };
const go = document.querySelector<HTMLButtonElement>("#go")!, save = document.querySelector<HTMLButtonElement>("#save")!;
const table = document.querySelector("#table")!, says = document.querySelector("#says")!;
go.onclick = () => { const run = begin(); location.href = `${run.order[0]}/?run=${run.run}`; };
save.onclick = () => {
  const run = read();
  if (!run) return;
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([JSON.stringify(run, null, 1)], { type: "application/json" }));
  link.download = `nappy-trial-${run.started.slice(0, 19).replace(/[:T]/g, "-")}.json`;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
};
function show(run: Run) {
  const pages = ORDER.map((w) => run.pages[w]);
  const seconds = (v?: number) => (v === undefined ? "–" : `${(v / 1000).toFixed(2)} s`);
  const ms = (v?: number) => (v === undefined ? "–" : `${v < 0.1 ? v.toFixed(3) : v.toFixed(2)} ms`);
  const at = (i: number, n: number) => pages[i]?.counts.find((c) => c.people === n);
  const rows: [string, (i: number) => string][] = [
    ["Something is seen after", (i) => seconds(pages[i]?.first_thing_seen_ms)],
    ["People are drawn after", (i) => seconds(pages[i]?.all_pictures_there_ms)],
    ["Loaded", (i) => { const b = Object.values(pages[i]?.bytes ?? {}).reduce((s, k) => s + k.bytes, 0); return b ? `${(b / 1e6).toFixed(2)} MB` : "–"; }],
    ...[200, 400, 800].flatMap((n): [string, (i: number) => string][] => [
      [`One step of ${n} people`, (i) => ms(at(i, n)?.step_ms.middle)],
      [`Drawing them once`, (i) => ms(at(i, n)?.draw_ms.mean)],
      [`Pictures a second`, (i) => at(i, n)?.pictures_a_second.toFixed(0) ?? "–"]]),
  ];
  const cell = (kind: string, text: string) => { const c = document.createElement(kind); c.textContent = text; return c; };
  const lines = [["", ...ORDER.map((w) => NAMES[w])], ...rows.map(([name, of]) => [name, ...ORDER.map((_, i) => of(i))])];
  table.replaceChildren(...lines.map((line, l) => { const tr = document.createElement("tr"); tr.append(...line.map((t, i) => cell(l === 0 || i === 0 ? "th" : "td", t))); return tr; }));
  const broken = ORDER.filter((w) => !run.pages[w]?.finished);
  says.textContent = broken.length === 0 ? "Every one ran to its end." : `Not run to the end: ${broken.map((w) => `${NAMES[w]}${run.pages[w]?.error ? ` (${run.pages[w]!.error})` : ""}`).join(", ")}. What was measured is kept.`;
  save.hidden = false;
  go.textContent = "Run the test again";
}
const last = read();
if (last) show(last);
