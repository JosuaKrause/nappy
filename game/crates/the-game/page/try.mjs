#!/usr/bin/env node
// Tries the built page of the new game in a headless Chrome as a player meets it, and fails with a sentence that says
// what the player would see: how much is downloaded before the title and before she can walk, the title, a day begun by a key and one begun
// by a tap, a walk, a pause and on, no error; and the day's map asked for by the address and by its key. GitHub runs it on every build of the page (.github/actions/new-page).
//
//   tools/game.sh page
//   node game/crates/the-game/page/try.mjs --browser /path/to/chrome --pictures <folder for a failure's pictures>
//
// **Nothing here waits a set time**: each wait is for a sign (the page's own sentence, its figures file, what stands in the
// picture, the count of pictures drawn), and each may take 40 s, so a busy machine makes it slow and not red. It serves
// the page itself (serve.mjs), on a port the system gives. It needs nothing but Node 22 or later.
import { spawn } from 'node:child_process';
import { inflateSync } from 'node:zlib';
import { mkdir, mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { everyRunDraws, servePage } from './serve.mjs';

// **The most a player may download before the title stands, and before she can walk**, the one place these numbers are:
// what a phone waits for. The first is what the page came to when the bound was set, 5.21 MB in the first of the cities
// below, and about 7 % more, for a city that shows other parts of the fronts; the
// second holds all that can show up on day 1 as well, for which its opening shot rests at the park. A page that has to
// be larger raises one here, in the pull request that makes it larger, which says by how much and why.
const MOST_BYTES_UNTIL_THE_TITLE = 5_600_000;
const MOST_BYTES_UNTIL_SHE_WALKS = 9_000_000;
// Every new run draws a city of its own, and what its first picture shows is another in each: the title's bound is held in
// three of the heaviest cities, the first of them the heaviest of 4,001 drawn ones while each page of the bake lay on one
// sheet, and in CITY, where all is played.
const CITY = 4242;
const HEAVIEST_CITIES = [2095127458, 3629867360, 1418276005];

// How long a wait for a sign may take, and one for a screen that comes or goes to be done, which takes some seconds of
// the game's own time and many more of the clock's where the machine is busy.
const WAIT_MS = 40_000;
const COMES_TO_REST_MS = 120_000;
const START_AT_MOST_MS = 180_000;
// The window: of the game's own shape and small, since the processor draws it. Places to press are written in px of
// the game's own 1280x720.
const [WIDTH, HEIGHT] = [480, 270];
// Where the screens of the game have their buttons (game/crates/screens, game/crates/controls), and a place of the
// street to walk to.
const TITLE_TAP_BUTTON = [640, 480];
const HARD_MODE_BOX = [574, 655];
const PAUSE_BUTTON = [1218, 62];
const CONTINUE_BUTTON = [562, 483];
const MIDDLE = [640, 360];
const WALK_TO = [1150, 600];
// Shares of the picture's px that are another colour. People and cars passing change a few in a hundred; a street that
// scrolls under her, and the dim of the pause, change far more.
const SCROLLED = 0.25;
const QUIET = 0.15;
const STILL = 0.001;
// The steps of the game, sixty to a second, between two pictures that are compared: counted by the game, so that what
// moves has moved as far on a slow machine as on a fast one.
const APART_STEPS = 30;

const USAGE = `usage: node try.mjs --browser CHROME [options]

  --page FOLDER        the built page; game/target/page/game where it is left out
  --pictures FOLDER    where the pictures and the page's log are kept, when it fails and only then`;
const refuse = (what) => { console.error(`try.mjs: ${what}\n${USAGE}`); process.exit(2); };
const words = process.argv.slice(2), asked = {};
if (words.includes('--help') || words.includes('-h')) { console.log(USAGE); process.exit(0); }
while (words.length) {
  const name = words.shift();
  if (['--browser', '--page', '--pictures'].includes(name) && words.length) asked[name.slice(2)] = words.shift();
  else refuse(`not understood: ${name}`);
}
if (!asked.browser) refuse('--browser is missing');
const page = asked.page ?? join(dirname(fileURLToPath(import.meta.url)), '../../../target/page/game');
await readFile(join(page, 'index.html')).catch(() => refuse(`no page in ${page} (tools/game.sh page builds it)`));

const notThere = [];
const server = await servePage(page, { onMissing: (name) => notThere.push(name) });
const origin = server.address;

// The px of a picture Chrome gives: a PNG of 8 bits a channel, RGB or RGBA, not interlaced.
const pixelsOf = (png) => {
  const parts = [];
  let width = 0, height = 0, step = 0;
  for (let at = 8; at < png.length; at += 12 + png.readUInt32BE(at)) {
    const kind = png.toString('latin1', at + 4, at + 8), data = png.subarray(at + 8, at + 8 + png.readUInt32BE(at));
    if (kind === 'IHDR') [width, height, step] = [data.readUInt32BE(0), data.readUInt32BE(4), data[9] === 6 ? 4 : 3];
    if (kind === 'IDAT') parts.push(data);
  }
  const packed = inflateSync(Buffer.concat(parts)), row = width * step, px = Buffer.alloc(row * height);
  for (let y = 0; y < height; y++) {
    const filter = packed[y * (row + 1)];
    for (let x = 0; x < row; x++) {
      const at = y * row + x;
      const left = x >= step ? px[at - step] : 0, up = y ? px[at - row] : 0, corner = x >= step && y ? px[at - row - step] : 0;
      let guess = [0, left, up, (left + up) >> 1][filter];
      if (filter === 4) {
        const near = [left, up, corner].map((one) => Math.abs(left + up - corner - one));
        guess = near[0] <= near[1] && near[0] <= near[2] ? left : near[1] <= near[2] ? up : corner;
      }
      px[at] = packed[y * (row + 1) + 1 + x] + guess;
    }
  }
  return { px, step };
};
const shareChanged = (one, other) => {
  let changed = 0;
  const count = one.px.length / one.step;
  for (let at = 0; at < one.px.length; at += one.step) {
    if (Math.abs(one.px[at] - other.px[at]) + Math.abs(one.px[at + 1] - other.px[at + 1]) + Math.abs(one.px[at + 2] - other.px[at + 2]) > 48) changed++;
  }
  return changed / count;
};

const profile = await mkdtemp(join(tmpdir(), 'nappy-try-'));
const chrome = spawn(asked.browser, ['--headless=new', '--no-sandbox', '--disable-dev-shm-usage', '--enable-unsafe-swiftshader', '--use-angle=swiftshader',
  // The released page brings a counter's script, which nothing here may reach.
  '--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1', '--remote-debugging-port=0', `--user-data-dir=${profile}`, '--no-first-run', 'about:blank'], { stdio: ['ignore', 'ignore', 'pipe'] });

// Each named step keeps its last picture, for a failure.
const kept = new Map();
const errors = [];
let failed = true, step = 'opening the page', ask, send, logText = '', hasStood = false, isADevelopers = false, tooEarly = null;
const began = Date.now();
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const passed = (what) => console.log(`${((Date.now() - began) / 1000).toFixed(1).padStart(6)} s  ${what}`);
try {
  let said = '';
  const debug = await new Promise((done, broke) => {
    const late = setTimeout(() => broke(new Error(`Chrome did not answer: ${said}`)), WAIT_MS);
    chrome.once('error', broke);
    chrome.once('exit', () => broke(new Error(`Chrome ended: ${said}`)));
    chrome.stderr.on('data', (text) => {
      said += text;
      const found = said.match(/ws:\/\/[^/]+/);
      if (found) { clearTimeout(late); done(found[0].replace('ws:', 'http:')); }
    });
  });
  const [target] = (await (await fetch(`${debug}/json/list`)).json()).filter((one) => one.type === 'page');
  const socket = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((done) => socket.addEventListener('open', done, { once: true }));
  const waiting = new Map();
  socket.addEventListener('message', ({ data }) => {
    const { id, result, error, method, params } = JSON.parse(data);
    if (method === 'Runtime.exceptionThrown') errors.push(params.exceptionDetails.exception?.description ?? params.exceptionDetails.text);
    if (method === 'Runtime.consoleAPICalled' && ['error', 'assert'].includes(params.type)) errors.push(params.args.map((one) => one.value ?? one.description).join(' '));
    if (!id) return;
    const { done, broke } = waiting.get(id) ?? {};
    waiting.delete(id);
    error ? broke?.(new Error(error.message)) : done?.(result);
  });
  let calls = 0;
  send = (method, params = {}) => new Promise((done, broke) => {
    const number = ++calls;
    const late = setTimeout(() => broke(new Error(`the page hangs: nothing answered for ${WAIT_MS / 1000} s`)), WAIT_MS);
    waiting.set(number, { done: (value) => { clearTimeout(late); done(value); }, broke: (why) => { clearTimeout(late); broke(why); } });
    socket.send(JSON.stringify({ id: number, method, params }));
  });
  ask = async (expression) => {
    const { result, exceptionDetails } = await send('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
    if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
    return result.value;
  };
  // The page writes down what is still on its way, which this script waits by, and shows it to nobody but a developer
  // (`?debug=1`). Read together, since it may be done between two questions.
  const says = async () => {
    const [text, isComing, isSeen, hasItsLine] = await ask(`(() => {
      const said = document.getElementById("says"), line = document.getElementById("files");
      return said ? [said.textContent, "loading" in said.dataset, said.checkVisibility(), line?.checkVisibility()] : [null];
    })()`);
    if (isComing && isSeen && !isADevelopers) tooEarly ??= `the player reads what is still on its way: "${text}"`;
    if (isComing && hasItsLine && !hasStood) tooEarly ??= 'the line under the picture is there before the title';
    if (text === '') hasStood = true;
    return text;
  };

  // What a player would see go wrong, looked at in every wait.
  const healthy = () => {
    if (tooEarly) throw new Error(tooEarly);
    if (errors.length) throw new Error(`the player would meet a fault, the browser says: ${errors[0]}`);
    if (notThere.length) throw new Error(`a picture or a file is missing for the player: the page asks for ${notThere[0]}, which is not there`);
  };
  const morePictures = async (more) => {
    const from = (await ask('window.nappyPictures ?? 0'));
    const until = Date.now() + WAIT_MS;
    while ((await ask('window.nappyPictures ?? 0')) < from + more) {
      healthy();
      if (Date.now() > until) throw new Error(`the game stands frozen: no new picture for ${WAIT_MS / 1000} s`);
      await wait(20);
    }
  };
  // Waits until `probe` answers something, and fails with what the player would see where it does not. A day that begins may
  // wait for its pictures: the page writes down how many are there, and the wait lasts as long as that goes on.
  const until = async (sentence, probe, atMost = WAIT_MS) => {
    let end = Date.now() + atMost, last = null;
    for (;;) {
      healthy();
      const now = await says();
      if (now && !/^Loading the pictures/.test(now)) throw new Error(`the page says to the player: "${now}"`);
      if (now !== last) [last, end] = [now, Date.now() + atMost];
      const found = now ? null : await probe();
      if (found) return found;
      if (Date.now() > end) throw new Error(now ? `${sentence}: the player waits, and the page is at "${now}"` : sentence);
      await morePictures(1);
    }
  };
  const picture = async (name) => {
    const { data } = await send('Page.captureScreenshot', { format: 'png' });
    const png = Buffer.from(data, 'base64');
    if (name) kept.set(name, png);
    return pixelsOf(png);
  };
  // The page hands a file over by clicking a link of its own, at its next picture: its address is the file.
  const saved = async (link) => {
    const address = await ask(`new Promise((done) => {
      const click = HTMLAnchorElement.prototype.click;
      HTMLAnchorElement.prototype.click = function () { HTMLAnchorElement.prototype.click = click; done(this.href); };
      document.getElementById(${JSON.stringify(link)}).dispatchEvent(new MouseEvent('click', { cancelable: true }));
    })`);
    return decodeURIComponent(address.slice(address.indexOf(',') + 1));
  };
  // The figures name each moment of a day that pictures were drawn in: at_the_title, in_the_morning, while_she_walks.
  // The two links that save the figures and the log lie over the picture: on the title and in the pause, and nowhere she
  // walks. The released page has none.
  const isTheRelease = () => ask('document.getElementById("first-look").hidden && window.nappyFaultName === "nappy-game/fault"');
  const theLinks = async (are, where) => {
    const due = are && !(await isTheRelease());
    await until(due ? `the links to save the figures and the log are not there ${where}` : `the links to save the figures and the log lie over the picture ${where}`,
      async () => (await ask('["figures", "log"].map((id) => document.getElementById(id).checkVisibility()).join()')) === `${due},${due}`);
  };
  // "Save the log" used by `use` hands over the log and is no press on the screen under it: that stays as it was.
  const useTheLogsLink = async (use, how, before, sentence, name) => {
    if (await isTheRelease()) return;
    await ask(`void (window.handed = null, (() => {
      const click = HTMLAnchorElement.prototype.click;
      HTMLAnchorElement.prototype.click = function () { HTMLAnchorElement.prototype.click = click; window.handed = this.download; };
    })())`);
    await use();
    await until(`${how} on "Save the log" hands no file over`, async () => (await ask('window.handed')) === 'nappy-log.txt');
    const from = await steps();
    await until(`the game stands frozen: no step of it in ${WAIT_MS / 1000} s`, async () => (await steps()) >= from + APART_STEPS);
    if (shareChanged(before, await picture(name)) > QUIET) throw new Error(sentence);
  };
  const aFingerOnTheLogsLink = async () => {
    const { x, y } = await ask('(() => { const box = document.getElementById("log").getBoundingClientRect(); return { x: box.x + box.width / 2, y: box.y + box.height / 2 }; })()');
    await send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x, y }] });
    await morePictures(1);
    await send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
  };
  // With the keyboard's focus on the link, as after Tab or a click.
  const enterOnTheLogsLink = async () => {
    await ask('void document.getElementById("log").focus()');
    await press('Enter');
  };
  const hasCome = (sentence, ...moments) => until(sentence, async () => {
    const figures = await saved('figures');
    return moments.some((moment) => figures.includes(`"pictures_apart_ms_${moment}_middle"`));
  });
  const steps = async () => JSON.parse(await saved('figures')).steps;
  // A picture taken half a second of the game after `one`.
  const nextPicture = async (name) => {
    const from = await steps();
    await until(`the game stands frozen: no step of it in ${WAIT_MS / 1000} s`, async () => (await steps()) >= from + APART_STEPS);
    return picture(name);
  };
  // A picture in which nothing but the people and cars of the street moves: no screen is coming or going.
  const settled = async (sentence, name) => {
    let before = await picture();
    return until(sentence, async () => {
      const now = await nextPicture(name);
      const isAtRest = shareChanged(before, now) < QUIET;
      before = now;
      return isAtRest ? now : null;
    }, COMES_TO_REST_MS);
  };
  const key = (type, name, code = name) => send('Input.dispatchKeyEvent', { type, key: name === 'Space' ? ' ' : name, code });
  const press = async (name) => {
    await key('keyDown', name);
    await morePictures(1);
    await key('keyUp', name);
  };
  const tap = async ([x, y]) => {
    await send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: (x * WIDTH) / 1280, y: (y * HEIGHT) / 720 }] });
    await morePictures(1);
    await send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
  };

  // Opens the page, whose new run draws `city`, and waits until the title stands: as long as the page's sentence goes
  // on changing. `query` is what stands behind the address.
  let draws = null;
  const open = async (hasTouch, city = CITY, query = '') => {
    if (draws) await send('Page.removeScriptToEvaluateOnNewDocument', { identifier: draws });
    ({ identifier: draws } = await send('Page.addScriptToEvaluateOnNewDocument', { source: everyRunDraws(city) }));
    await send('Storage.clearDataForOrigin', { origin, storageTypes: 'all' });
    await send('Emulation.setDeviceMetricsOverride', { width: WIDTH, height: HEIGHT, deviceScaleFactor: 1, mobile: hasTouch });
    await send('Emulation.setTouchEmulationEnabled', { enabled: hasTouch, maxTouchPoints: 5 });
    await send('Page.navigate', { url: `${origin}/${query}` });
    [hasStood, isADevelopers] = [false, /[?&]debug=1(&|$)/.test(query)];
    const end = Date.now() + START_AT_MOST_MS;
    let last = null, since = Date.now();
    for (;;) {
      healthy();
      const now = await says().catch(() => null);
      if (now !== last) [last, since] = [now, Date.now()];
      if (now === '' && (await ask('window.nappyPictures ?? 0')) > 0) return;
      if (now && /broke|did not load/.test(now)) throw new Error(`the page does not start for the player, it says: "${now}"`);
      if (Date.now() - since > WAIT_MS || Date.now() > end) throw new Error(`the page does not start: the player waits, and the page is at "${now}"`);
      await wait(50);
    }
  };
  const readTheLog = async () => {
    logText = await saved('log');
    const bad = logText.split('\n').find((line) => /^fault\b|did not load|no sheet has the picture|throws no shade/.test(line));
    if (bad) throw new Error(`the page's log holds an error: ${bad}`);
  };
  // Held until the street has scrolled under her.
  const walk = async (standing, arrows, name) => {
    for (const arrow of arrows) await key('keyDown', arrow);
    try {
      await until('she does not walk: the arrow keys are held and the street stands still', async () => shareChanged(standing, await picture(name)) > SCROLLED);
    } finally {
      for (const arrow of arrows) await key('keyUp', arrow);
    }
  };
  // The pause dims the street and holds the world still.
  const paused = (before) => until('the pause does not come: the street goes on as before', async () => {
    const one = await picture();
    const other = await nextPicture('the-pause');
    return shareChanged(one, other) < STILL && shareChanged(before, other) > SCROLLED ? other : null;
  }, COMES_TO_REST_MS);
  const goneOn = (before) => until('the game does not go on: the pause stays', async () => shareChanged(before, await picture('after-the-pause')) < SCROLLED);

  // **Day 1 opens on a shot of the city, and a press cuts it to her door only while it runs**: once she walks, Escape
  // opens the pause and a tap walks her. So the press that is to cut it is given as soon as the morning stands, with no
  // wait for a picture at rest, which a slow machine may first meet when the shot has ended by itself. `begin` takes the
  // title to the morning, once all of the day is here, since the shot rests at the park until then. Where she walks all the
  // same before the press can be given, the day is begun again on a fresh page, `afresh`.
  //
  // **That the press cut it is held by the steps of the game** until she walks: about 70 after a cut, and about 480 where the
  // shot ends by itself. A press given late in the shot only makes this weaker.
  const MOST_STEPS_AFTER_THE_CUT = 240;
  const holdTheCut = async (from, how) => {
    const took = (await steps()) - from;
    if (took > MOST_STEPS_AFTER_THE_CUT) throw new Error(`${how} does not cut the opening shot: she comes to her door only as it ends by itself, ${took} steps later`);
  };
  const beginTheShot = async (begin, afresh) => {
    for (let turn = 1; ; turn++) {
      await theDayIsHere();
      await begin();
      if (!(await saved('figures')).includes('"pictures_apart_ms_while_she_walks_middle"')) return;
      if (turn === 3) throw new Error('the press that cuts the opening shot came too late three times: she walked before it, so what it does in the shot is not tried');
      passed('she walks before the press that cuts the opening shot: again on a fresh page');
      await afresh();
    }
  };

  await send('Runtime.enable');
  await send('Page.enable');

  // What was asked for before a moment of the start, which the page's figures tell.
  const inMb = (count) => `${(count / 1e6).toFixed(2)} MB`;
  const downloaded = (before) => ask(`Object.values(Object.fromEntries([...performance.getEntriesByType('navigation'), ...performance.getEntriesByType('resource')]
    .filter((one) => one.startTime <= ${Number(before)}).map((one) => [one.name, one.encodedBodySize]))).reduce((all, one) => all + one, 0)`);
  const holdTheDownload = async (city, what, before, most, bound) => {
    const bytes = await downloaded(before);
    passed(`${inMb(bytes)} downloaded before ${what} in the city ${city}, of at most ${inMb(most)}`);
    if (!(bytes > 0)) throw new Error(`the download before ${what} could not be measured`);
    if (bytes > most) {
      throw new Error(`a player on a phone waits for ${inMb(bytes)} before ${what} in the city ${city}, more than the ${inMb(most)} it may be (${bound} in game/crates/the-game/page/try.mjs)`);
    }
  };
  // From when on a press starts her walk with no more loading: the pictures of the day come while the title stands.
  const theDayIsHere = () => until('the pictures of the day do not come while the title stands', async () => {
    const figures = JSON.parse(await saved('figures'));
    return figures.reached.she_can_walk_ms ? figures : null;
  });
  const holdTheTitles = async (city) => {
    const log = await saved('log');
    // The released page keeps no log, so nothing there names the run's city.
    if (log.includes('  run seed ') && !log.includes(`  run seed ${city}  `)) throw new Error(`the new run does not walk the city that was drawn, ${city}`);
    const { reached } = JSON.parse(await saved('figures'));
    await holdTheDownload(city, 'the title stands', reached.the_first_picture_is_whole_ms, MOST_BYTES_UNTIL_THE_TITLE, 'MOST_BYTES_UNTIL_THE_TITLE');
  };
  step = 'the start in another city';
  for (const city of HEAVIEST_CITIES) {
    await open(false, city);
    await holdTheTitles(city);
  }

  step = 'the start';
  await open(false);
  passed('the page starts and its title stands');
  const { reached } = await theDayIsHere();
  await holdTheTitles(CITY);
  await holdTheDownload(CITY, 'she can walk', reached.she_can_walk_ms, MOST_BYTES_UNTIL_SHE_WALKS, 'MOST_BYTES_UNTIL_SHE_WALKS');

  step = 'the title';
  await hasCome('the title does not come', 'at_the_title');
  await picture('the-title');
  await theLinks(true, 'on the title');
  passed('the title stands');

  step = 'a day begun by a key';
  await beginTheShot(async () => {
    await press('Enter');
    await hasCome('a key on the title begins no day: the title stays', 'in_the_morning');
    await picture('the-morning');
  }, async () => {
    await open(false);
    await hasCome('the title does not come', 'at_the_title');
  });
  // The morning shows the city before her door. Only from her door is a walk told: the press that cuts to it moves the
  // picture by itself. Escape is a press like any other while the shot runs, and opens no pause.
  const beforeEscape = await steps();
  await press('Escape');
  await hasCome('the morning stays: Escape does not bring her to her door', 'while_she_walks');
  await holdTheCut(beforeEscape, 'Escape');
  const atHerDoor = await settled('the day does not come to her door: the picture never comes to rest', 'the-door');
  await theLinks(false, 'at her door');
  passed('a key begins the day');

  step = 'the walk';
  // Away from her door, and back to it after the pause.
  await walk(atHerDoor, ['ArrowRight', 'ArrowDown'], 'the-walk');
  await theLinks(false, 'while she walks');
  passed('she walks');

  step = 'the pause';
  const walked = await settled('the street does not come to rest after the walk', 'the-walk');
  await press('Escape');
  const dimmed = await paused(walked);
  await theLinks(true, 'in the pause');
  passed('Escape pauses');
  await useTheLogsLink(enterOnTheLogsLink, 'Enter', dimmed, 'Enter on "Save the log" ends the pause', 'the-pause-by-a-key');
  await press('Escape');
  await goneOn(walked);
  await theLinks(false, 'after the pause');
  await walk(await settled('the street does not come to rest after the pause', 'after-the-pause'), ['ArrowLeft', 'ArrowUp'], 'after-the-pause');
  passed('and she walks on');
  await readTheLog();

  step = 'a day begun by a tap';
  const openTheTouchTitle = async () => {
    await open(true);
    await hasCome('the title does not come on a touchscreen', 'at_the_title');
    return settled('the title does not come to rest on a touchscreen', 'the-title-on-a-phone');
  };
  let title = await openTheTouchTitle();
  await theLinks(true, 'on a touchscreen\'s title');
  await useTheLogsLink(aFingerOnTheLogsLink, 'a tap', title, 'a tap on "Save the log" leaves the title: it has begun the day', 'the-title-on-a-phone');
  await beginTheShot(async () => {
    // The box for Hard Mode, pressed once on the way: the run that is kept says below whether the press took.
    await tap(HARD_MODE_BOX);
    await tap(TITLE_TAP_BUTTON);
    await hasCome('a tap on the title\'s button begins no day: the title stays', 'in_the_morning');
    await until('a tap on the title\'s button leaves the title on the screen', async () => shareChanged(title, await picture('the-morning-on-a-phone')) > SCROLLED);
  }, async () => { title = await openTheTouchTitle(); });
  const beforeTheTap = await steps();
  await tap(MIDDLE);
  await hasCome('the morning stays: a tap does not bring her to her door', 'while_she_walks');
  await holdTheCut(beforeTheTap, 'a tap');
  const door = await settled('the day does not come to her door after a tap: the picture never comes to rest', 'the-door-on-a-phone');
  await until('a tap on the title\'s box for Hard Mode chooses nothing: the run that began is kept as a normal one',
    async () => (await ask('JSON.parse(localStorage.getItem(window.nappyFaultName.replace("fault", "save")))?.hard_mode')) === true);
  passed('a tap begins the day, in Hard Mode as the box chose');
  await tap(WALK_TO);
  await until('she does not walk: a tap on the street leaves it standing still', async () => shareChanged(door, await picture('the-walk-on-a-phone')) > SCROLLED);
  passed('a tap walks her');
  const there = await settled('the street does not come to rest after the walk by a tap', 'the-walk-on-a-phone');
  await theLinks(false, 'while she walks by a tap');
  await tap(PAUSE_BUTTON);
  const stopped = await paused(there);
  await theLinks(true, 'in a touchscreen\'s pause');
  await useTheLogsLink(aFingerOnTheLogsLink, 'a tap', stopped, 'a tap on "Save the log" ends the pause', 'the-pause');
  await tap(CONTINUE_BUTTON);
  await goneOn(there);
  passed('a tap pauses and goes on');
  await readTheLog();
  // A game that has stopped on a fault hands no file over, so no link is left, and after the page's sentence stands where
  // the log is. The mark that sentence carries then (`data-over`) is written here by hand, in a pause, which has the
  // links until then.
  await theLinks(false, 'after the pause by a tap');
  await tap(PAUSE_BUTTON);
  await theLinks(true, 'in the next pause');
  await ask('void (document.getElementById("says").dataset.over = "yes")');
  await theLinks(false, 'where the game has stopped on a fault');
  const after = await ask('getComputedStyle(document.getElementById("says"), "::after").content');
  const due = (await isTheRelease()) ? 'none' : '" The log can be saved on the title after that."';
  if (after !== due) throw new Error(`where the game has stopped on a fault, after its sentence stands ${after} and not ${due}`);

  // The developer's map of the day: everywhere but on the released page, which stays a player's whatever is asked. The
  // address shows it on a phone, a tap on it takes it away, and M brings it again.
  step = "the day's map under ?debug=1";
  await open(true, CITY, '?debug=1&layers=map');
  await until('the day under ?debug=1 does not begin', async () => {
    await press('Enter');
    return (await saved('figures')).includes('"pictures_apart_ms_while_she_walks_middle"');
  });
  const first = await settled('the day under ?debug=1 does not come to her door', 'the-map-by-the-address');
  const pressM = async () => { await key('keyDown', 'm', 'KeyM'); await morePictures(1); await key('keyUp', 'm', 'KeyM'); };
  if (await isTheRelease()) {
    await pressM();
    if (shareChanged(first, await nextPicture('the-map-by-its-key')) > QUIET) throw new Error('M shows a player of the released page the map of the day');
    passed('the released page has no map');
  } else {
    await tap(MIDDLE);
    await until('a tap on the map of the day leaves it on the screen, or ?layers=map shows none', async () => shareChanged(first, await picture('the-map-is-away')) > SCROLLED);
    const away = await settled('the street does not come to rest without the map', 'the-map-is-away');
    await pressM();
    await until('M shows no map of the day', async () => shareChanged(away, await picture('the-map-by-its-key')) > SCROLLED);
    passed('the map of the day comes by the address and by its key');
  }
  await readTheLog();
  healthy();
  failed = false;
  console.log('the page of the new game starts and is played');
} catch (why) {
  // A game that stops while a file is asked for never hands it over, which looks like a page that hangs. So what the
  // browser reported and what the page says to the player come first: that is what they would meet.
  const sentence = ask && (await ask('document.getElementById("says")?.textContent').catch(() => null));
  let met = why.message;
  if (errors.length && !met.includes(errors[0])) met = `the player would meet a fault, the browser says: ${errors[0]} (${met})`;
  if (sentence && !met.includes(sentence)) met += `; the page says to the player: "${sentence}"`;
  console.error(`try.mjs: the page of the new game fails at ${step}: ${met}`);
  if (asked.pictures) {
    await mkdir(asked.pictures, { recursive: true });
    try {
      const { data } = await send('Page.captureScreenshot', { format: 'png' });
      kept.set('as-it-failed', Buffer.from(data, 'base64'));
      logText ||= await ask('document.body.innerText');
    } catch { /* A page that hangs gives no last picture. */ }
    for (const [name, png] of kept) await writeFile(join(asked.pictures, `${name}.png`), png);
    await writeFile(join(asked.pictures, 'what-was-said.txt'), [met, ...errors, logText].join('\n'));
  }
} finally {
  chrome.kill();
  await new Promise((done) => (chrome.exitCode !== null || chrome.signalCode ? done() : chrome.once('exit', done)));
  server.close();
  await rm(profile, { recursive: true, force: true, maxRetries: 5 });
}
process.exit(failed ? 1 : 0);
