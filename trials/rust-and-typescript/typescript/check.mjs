// Runs the compiled slice for 60 seconds of game time and compares every person's place and plan at each second with Godot's.
import { readFileSync } from "node:fs";
import { World } from "./.out/sim.mjs";
const here = new URL("../data/", import.meta.url);
const bytesOf = (name) => { const b = readFileSync(new URL(name, here)); return b.buffer.slice(b.byteOffset, b.byteOffset + b.byteLength); };
let bad = 0;
for (const [start, proof, count] of [["slice.bin", "truth-200.bin", 200], ["slice.bin", "truth-400.bin", 400], ["slice.bin", "truth-800.bin", 800], ["busy.bin", "truth-busy.bin", 800]]) {
  const truth = new Float32Array(bytesOf(proof)), world = new World(bytesOf(start), count);
  let most = 0, off = 0, plans = 0, first = "";
  for (let second = 0; second < 60; second++) {
    for (let i = 0; i < 30; i++) world.step();
    world.walkers.forEach((w, i) => {
      const at = (second * count + i) * 3, d = Math.max(Math.abs(w.x - truth[at]), Math.abs(w.y - truth[at + 1]));
      most = Math.max(most, d);
      if (w.howHisPlanStands() !== truth[at + 2]) plans++;
      if (d !== 0 && ++off === 1) first = `(second ${second + 1}, person ${i}: ${w.x}, ${w.y} against ${truth[at]}, ${truth[at + 1]})`;
    });
  }
  console.log(`TypeScript ${proof}: farthest off ${most} px, ${off} of ${count * 60} places and ${plans} plans differ ${first}`);
  bad += off + plans;
}
process.exit(bad ? 1 : 0);
