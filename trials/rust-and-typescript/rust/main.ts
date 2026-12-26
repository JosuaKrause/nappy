import { NUMBERS, run } from "../shared/page.ts";
interface Exports {
  memory: WebAssembly.Memory; room(size: number): number; people(count: number): void; step(times: number): void;
  fill(into: number, sheets: number): number; numbers(): number;
}
void run("rust", async (file, get) => {
  const code = get("walk.wasm", "Rust's compiled code", (a) => WebAssembly.instantiateStreaming(a));
  const [bytes, { instance }] = await Promise.all([file, code]);
  const wasm = instance.exports as unknown as Exports;
  const at = wasm.room(bytes.byteLength);
  new Uint8Array(wasm.memory.buffer, at, bytes.byteLength).set(new Uint8Array(bytes));
  return {
    people: (count) => wasm.people(count),
    step: (times) => wasm.step(times),
    fill(into, sheets) {
      const says = wasm.fill(into, sheets), [count, wanted, x, y] = new Float32Array(wasm.memory.buffer, says, 4);
      return { count, numbers: new Float32Array(wasm.memory.buffer, wasm.numbers(), count * NUMBERS), wanted, x, y };
    },
  };
});
