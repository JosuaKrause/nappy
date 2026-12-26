import { NUMBERS, run } from "../shared/page.ts";
import { World } from "./sim.ts";
const COATS = [0x6b7a8c, 0x7d6a5b, 0x59636e, 0x8a7d6b, 0x6e5f6b, 0x4f5b52, 0x94806a, 0x5c6a76];
// the five drawn views by sector: side, front diagonal, front, back diagonal, back
const VIEW = [0, 1, 2, 1, 0, 3, 4, 3], WAY_X = [1, Math.SQRT1_2, 0, -Math.SQRT1_2, -1, -Math.SQRT1_2, 0, Math.SQRT1_2];
const CYCLE = 34.907, numbers = new Float32Array(900 * NUMBERS);

void run("typescript", async (bytes) => {
  let world = new World(bytes, 0);
  interface Shown { x: number; y: number; facing: number; walk: number; coat: number; gone: number }
  return {
    people(count, upright) { world = new World(bytes, count); world.turnTheView(upright); },
    step(times) { for (let i = 0; i < times; i++) world.step(); },
    fill(into, sheets) {
      const shown: Shown[] = [];
      for (const w of world.walkers) {
        if (w.unseen) continue;
        shown.push({ x: w.oldX + (w.x - w.oldX) * into, y: w.oldY + (w.y - w.oldY) * into, facing: w.facing, walk: w.walk, coat: w.coat, gone: w.groundGone(into) });
      }
      const tick = world.ticks - 1 + into;
      for (const g of world.figures) {
        const dir = g.direction(tick);
        shown.push({ x: g.x, y: g.y, facing: g.vertical ? (dir > 0 ? 2 : 6) : dir > 0 ? 0 : 4, walk: 0, coat: 6, gone: g.covered(tick) });
      }
      shown.sort((a, b) => a.y - b.y);
      let count = 0, wanted = 0;
      for (const s of shown) {
        const sheet = VIEW[s.facing] * 2 + s.walk;
        wanted |= 1 << sheet;
        if (!(sheets & (1 << sheet))) continue;
        const share = s.gone / CYCLE, picture = Math.floor((share - Math.floor(share)) * 32 + 0.5) % 32;
        const off = (Math.floor(share * 32 + 0.5) / 32 - share) * CYCLE, flip = s.facing >= 3 && s.facing <= 5;
        const wayY = WAY_X[(s.facing + 6) % 8], c = COATS[s.coat], at = count++ * NUMBERS;
        numbers[at] = s.x + WAY_X[s.facing] * off; numbers[at + 1] = s.y + wayY * off + 7;
        numbers[at + 2] = flip ? (picture + 16) % 32 : picture; numbers[at + 3] = sheet; numbers[at + 4] = flip ? 1 : 0;
        numbers[at + 5] = (c >> 16) / 255; numbers[at + 6] = ((c >> 8) & 255) / 255; numbers[at + 7] = (c & 255) / 255;
      }
      return { count, numbers, wanted, x: world.oldHerX + (world.herX - world.oldHerX) * into, y: world.oldHerY + (world.herY - world.oldHerY) * into };
    },
  };
});
