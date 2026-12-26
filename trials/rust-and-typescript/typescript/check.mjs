// Runs the compiled slice for 60 seconds of game time and compares every person's place at each second with Godot's.
import { readFileSync } from "node:fs";
import { World } from "./.out/sim.mjs";
const here = new URL("../data/", import.meta.url);
const file = readFileSync(new URL("slice.bin", here));
const bytes = file.buffer.slice(file.byteOffset, file.byteOffset + file.byteLength);
let bad = 0;
for (const count of [200, 400, 800]) {
  const t = readFileSync(new URL(`truth-${count}.bin`, here));
  const truth = new Float32Array(t.buffer.slice(t.byteOffset, t.byteOffset + t.byteLength));
  const world = new World(bytes, count);
  let most = 0, off = 0, first = "";
  const from = performance.now();
  for (let second = 0; second < 60; second++) {
    for (let i = 0; i < 30; i++) world.step();
    world.walkers.forEach((w, i) => {
      const at = (second * count + i) * 2, d = Math.max(Math.abs(w.x - truth[at]), Math.abs(w.y - truth[at + 1]));
      most = Math.max(most, d);
      if (d !== 0 && ++off === 1) first = `second ${second + 1}, person ${i}: ${w.x}, ${w.y} against ${truth[at]}, ${truth[at + 1]}`;
    });
  }
  console.log(`TypeScript ${count} people: farthest off ${most} px, ${off} of ${count * 60} places differ ${first} (${((performance.now() - from) / 1800).toFixed(4)} ms a step)`);
  bad += off;
}
process.exit(bad ? 1 : 0);
