// **The page stepped from outside.** The browser that takes pictures puts `IN_THE_PAGE` into the page before any script of its own runs:
// from then on no picture comes but the one that is asked for, and the page's clock stands but for a sixtieth of a second with each of
// them. So the game's one count of what is due (game/crates/shell/src/pace.rs) gives every second picture a step, and the same seed,
// day and keys give the same pictures however slow the machine is.
//
// The page itself holds nothing of this: it is what the browser hands the page, and no address asks for it.

// As a screen of 60 pictures a second shows the game, two to a step.
export const PICTURES_A_SECOND = 60;
export const PICTURES_A_STEP = 2;

// For how long a sheet that a picture draws from may take to arrive, in ms of the machine's own clock.
const WAITS_FOR_A_SHEET = 60000;

export const IN_THE_PAGE = `(() => {
  const nextOfTheBrowser = window.requestAnimationFrame.bind(window);
  const realNow = performance.now.bind(performance);
  let asked = null, pictures = 0, coming = 0;
  window.requestAnimationFrame = (call) => { asked = call; return 1; };
  performance.now = () => (pictures * 1000) / ${PICTURES_A_SECOND};
  // A sheet is on its way from the moment it is asked for until the game has put it on the card and closed the decoded one.
  const fetched = window.fetch.bind(window);
  window.fetch = (what, how) => {
    if (/[.](webp|png)$/.test(String(what))) coming++;
    return fetched(what, how);
  };
  const close = ImageBitmap.prototype.close;
  ImageBitmap.prototype.close = function () { coming--; close.call(this); };
  const draw = () => {
    if (!asked) throw new Error('the page asks for no further picture: its game broke');
    const call = asked;
    asked = null;
    call(performance.now());
  };
  // Drawn again at the same moment, which moves nothing, until everything it is drawn from is there.
  const untilItIsWhole = async () => {
    const from = realNow();
    for (;;) {
      await new Promise((done) => nextOfTheBrowser(done));
      if (coming <= 0) return;
      if (realNow() - from > ${WAITS_FOR_A_SHEET}) throw new Error('a sheet of the picture did not come');
      draw();
    }
  };
  window.nappyStepped = {
    // One picture of a page that is still loading, or one more of the moment it is at.
    again: () => { if (asked || pictures) draw(); },
    // So many pictures on, each of them whole. None makes the one that stands whole.
    goOn: async (many) => {
      if (many === 0) { draw(); await untilItIsWhole(); }
      for (let made = 0; made < many; made++) { pictures++; draw(); await untilItIsWhole(); }
    },
  };
})()`;

// What is to be done at which picture, counted from the one she can walk from, in the order it is done: a picture is kept as the keys
// before it left her, then keys are let go, then others pressed, which the next picture hears.
//
//   walk      [{ keys, tap, isBrief, ms }]   one after another, the last keys held to the end
//   presses   [{ key, ms }]                  a key pressed for a moment, at its time
//   kept      [{ at, file }]                 the pictures to keep, by their number
export function timeline({ walk = [], presses = [], kept = [] }) {
  const pictureAt = (ms) => Math.round((ms * PICTURES_A_SECOND) / 1000);
  // A press as short as a finger's.
  const BRIEF = 5;
  const things = kept.map(({ at, file }) => ({ at, order: 0, keep: file }));
  let gone = 0;
  walk.forEach(({ keys, tap, isBrief, ms }, line) => {
    const from = pictureAt(gone);
    gone += ms;
    if (tap) things.push({ at: from, order: 2, touch: tap }, { at: from + BRIEF, order: 1, lift: tap });
    if (!keys.length) return;
    things.push({ at: from, order: 2, down: keys });
    if (isBrief) things.push({ at: from + BRIEF, order: 1, up: keys });
    else if (line < walk.length - 1) things.push({ at: pictureAt(gone), order: 1, up: keys });
  });
  for (const { key, ms } of presses) things.push({ at: pictureAt(ms), order: 2, down: [key] }, { at: pictureAt(ms) + BRIEF, order: 1, up: [key] });
  const last = Math.max(pictureAt(gone), ...kept.map(({ at }) => at));
  // Sorting keeps the order of what is alike.
  return { last, things: things.filter(({ at }) => at <= last).sort((a, b) => a.at - b.at || a.order - b.order) };
}

// The pictures of a burst, by their number: `rate` a second from `from` ms to `until`, that moment left out.
export function burstOf({ rate, from, until }) {
  const every = PICTURES_A_SECOND / rate, first = Math.round((from * PICTURES_A_SECOND) / 1000);
  const last = Math.round((until * PICTURES_A_SECOND) / 1000), kept = [];
  for (let at = first; at < last; at += every) kept.push({ at, file: `frame-${String(kept.length + 1).padStart(4, '0')}.png` });
  return kept;
}

// What stands beside them, in the form tools/clip.py reads; `step` is the game's own, for laying another game's picture beside it.
export function manifestOf(kept, { rate, from, until, context }) {
  const first = kept[0].at;
  return {
    schema_version: 1,
    frames: kept.map(({ at, file }) => ({ file, elapsed_seconds: (at - first) / PICTURES_A_SECOND, step: Math.floor(at / PICTURES_A_STEP) })),
    duration_seconds: (until - from) / 1000,
    target_fps: rate,
    context,
    status: 'complete',
    reason: 'duration',
  };
}
