# Design: the thought bubbles stop misleading, the tutorial teaches at sight, and what is shown stays ranked

Design only. Three builds, in order, for two queue entries:

- **striped-llama, the thought bubbles never show while she already does what they ask**
  (`docs/todo/2026-12-06-striped-llama`): build 1.
- **sunny-tapir, the tutorial teaches that a halo is noise, and what is shown is ranked so it never
  floods** (`docs/todo/2026-12-06-sunny-tapir`): builds 2 and 3.

Beside this file: `player-words.md` and `investigation.md` (the inputs), `zz_hint_walk.gd` (the
investigation's probe), `zz_noise_walk.gd` with `zz_noise_walk_out.txt` (this design's probe of
what each noisy thing on the tutorial walks shows) and `zz_hint_walk_out.txt` (the investigation's
probe run again for this design). `zz_sight_walk.gd` with `zz_sight_walk_out.txt` lists every thing that comes into view on the two
walks. Section 2 says what the probes measured, and **section 10 is the plan in one place**: days
1 and 2 thing by thing, and every channel's rank.

## 1. The player's words

Playtest dappled-hawk, plus two additions of 2026-12-07.

1. (inbox #2040 in dappled-hawk) "I like the additional words in addition to the thought bubbles.
   but they also might become confusing so we need to be careful to not shower the player with too
   much information. we need to also judge (to some degree) which information is more important at
   any point. we want to avoid alert fatigue."
2. (inbox #2041 in dappled-hawk) "one thing I noticed while playing the tutorial is that I never
   saw a bubble for yeller or dog walker or any obstacle really. at the very least I would expect
   the game to tell me that those are sources of noise and they are the reason I should cross the
   street. the player needs to *learn* that a halo means that it's a source of noise. right now
   this is not being taught sufficciently"
3. (inbox #2042 in dappled-hawk) "also, when crossing the street on the zebra crossing the "we
   should use the zebra crossing" bubble shouldn't show"
4. (inbox #2043 in dappled-hawk) "if a bubble shows when the player is doing the right thing we
   potentially tell them to correct in the wrong direction"; added on the note 2026-12-07: "it
   shouldn't abruptly go away but after like a second obsolete bubbles can go away".
5. (inbox #2045, captured 2026-12-07 for sunny-tapir; the builder cites it with the playtest name
   its filing gives it) "triggering a bubble at orange is way too late. the bubble /
   the routing decision should happen when seeing an obstacle. the tutorial should teach which
   obstacles to avoid and which ones are harmless. if the tutorial is reactive in showing thoughts
   instead of proactive it's not really helpful because the player needs to experience the failure
   to learn at which point it's the same as no tutorial".

## 2. What was measured

The probes build a real city and day (day 1 and day 2, the tutorial walks), walk her from the
doorstep along the day's branch to the park at walking speed (92 px/s) and assert nothing. They run
by name, one Godot at a time: `tools/test.sh probes/zz_hint_walk.gd`,
`probes/zz_noise_walk.gd` and `probes/zz_sight_walk.gd` (copy them to `tests/probes/` first).

**The hint walk (seeds 4400, 5152, 71717), the bubbles as built.**

- The use-the-crosswalk bubble goes up 0.9 s into the walk on a road tile, on day 1 seeds 5152 and
  71717 and day 2 seeds 5152 and 71717, as her path cuts from the doorstep's sidewalk over the road
  toward the stripes, and stands its four seconds across the stripes and onto the far sidewalk. On
  day 1 it replaces the way-to-the-park bubble 0.8 s after that one went up.
- The cross-the-street bubble stands its four seconds while she walks nine tiles on, onto the
  stripes of the next junction (day 1 seed 5152, 7.8 s to 11.8 s; day 2 seeds 4400, 5152, 71717).
- Day 2 seed 71717 shows cross-the-street twice (7.8 s and 19.0 s): two bodies on two streets, the
  food cart on the first and the repair crew's van on a later one. The second show is a new true
  ask, not the first one repeated. The first is the false bubble the sight walk shows, below.
- Walk-wide went up once in six walks (day 1 seed 71717, for the dog walker).

**The noise walk (seeds 4400, 5152, 71717, 4431, 5165, 71808), with the real `Baby`.** It mirrors
the halo's own arithmetic (`ExcitementHalo._select_sources()`, `ExcitementSource.net_landed()`).

| Thing on the walk | Nearest | Rim picked for | Rim at its strongest | Caret's number, of the 40 amber needs |
|---|---|---|---|---|
| the man shouting (`homeless_yeller`, day 1, six seeds) | 16 to 28 px on five, 119 px on one | 3.4 to 4.5 s, from 168 to 210 px ahead | net 0.0, 0.0, 2.7, 13.6, 18.1, 19.9: alpha 0.15, 0.15, 0.32, 0.71, 0.75, 0.75 of 0.75 | 0 to 12.4 |
| the dog walker (`dog_walker`, met on three seeds) | 4 px | 1.7 s, from about 103 px ahead, 0.6 s before he passes | net 0 while he is ahead; 4.7 to 7.2 once he has passed | 2.8 to 8.4 |
| the market stall (`market_stall`, day 1) | 128 to 208 px | never | none: it charges her nothing on her line | 0 |
| the delivery van, the repair crew's van | n/a | never (silent rows) | none | 0 |
| the food cart (`food_cart`, day 2) | 16 to 26 px | 0.7 s, from 30 px | net 0: alpha 0.15 | 0 |

Day 1's bar peaks at 5 to 29 of 100; day 2's at 1.7. So on the tutorial walks:

- **The amber caret is never reached** (12.4 of 40 at most), so the walk-wide bubble, which waits
  for it, cannot go up for the man shouting, and for the dog walker only by a rare margin.
- **The halo is at its faintest when it first lights**, because its strength reads the net she has
  taken (what landed less her share of the walking decay, 6 points a second), which is zero at the
  first charge. On two of six seeds the man shouting's rim never leaves that floor.
- **The stall, lesson (2), shows nothing at all**: no rim, no caret, no bubble, no change in the bar.

**The sight walk (the same six seeds).** Every thing of the street's events, the first tick it is in
view ahead of her (`zz_sight_walk_out.txt`).

- **A thing first comes into view 170 to 340 px ahead**: 1.4 to 4.5 s of walking before she is
  beside it. The stall is first seen at 1.8 s and passed at 5.5 s; the dog walker at 8.1 s, 177 px
  down her sidewalk, and passed at 9.5 s; the man shouting at 17.0 s, 174 px ahead as she turns at
  the junction before his street, and reached at 18.4 s (day 1, seed 5152). A rim lights 0.6 to
  2.5 s before a thing, and an amber caret never.
- **Thirty to thirty-five things come into view on one walk**, most of them quiet (scaffolding,
  skips, moving vans, construction: a peak of zero) and most of them off her way, 80 to 320 px to
  the side, on the next street or in an alley.
- **Loud things off her way come into view too**: leaf blowers (peak 19), cafe tables (12) and an
  alley's mouse (21), none of which she comes nearer than 137 px. A thought for each would hold
  the column while the dog walker passes.
- **Day 2**: the food cart is first seen at 4.1 s, 337 px ahead, and passed at 16 px at 8.6 s; the
  crash at the bend (peak 50, standing on a barred tile) at 6.9 s, 324 px ahead, never nearer than
  279 px; the repair crew's van at 12.3 s, 209 px ahead on the far sidewalk.
- **Cross-the-street goes up for a scaffold in an alley beside her sidewalk** (day 1 seed 5152,
  7.8 s): it is 48 px off her line and she walks past it, but `EventManager.bodies_on()` reaches
  out by the body's solid reach. Day 2's food cart is the same case. That false bubble stands
  from 7.8 s to 11.8 s, across the 8.1 s to 9.5 s in which the dog walker comes and goes.

## 3. What is kept, and what the new words overturn

**Kept**, each a recorded decision: one cloud at a time with a picture and at most one sign, no
words in it (speckled-egret, picks P1 to P3 and P11); the picture is the thing as the street draws
it (cozy-finch) and the crosswalk's glyph (brisk-squirrel); her thought in words on the HUD mirrors
the cloud (amber-yak-coral-panda); the wrong-way bubble shows every time (gentle-owl #1253) and the
wrong way is answered with the turn-around, never the crosswalk (mossy-hare #1951); the turn-back
bubble waits for the press (speckled-elk #1811, the record woolly-owl); a bubble replaced before it
stood a second gives its show back and the exclamation mark is a pause (speckled-sparrow); three
shows a run for each of the seven hints this design does not re-trigger (curly-moose #819, "only shows a few times for
each new lesson"); the halo is the outline only (M89) and reads the net she takes (PLAYTEST-112);
the lessons' rows and streets (gentle-owl #1253, the record grassy-beaver-golden-puffin), which
this design does not move; no face, no figure to follow (the records leafy-lark and minty-badger).

**Overturned**, with the sentence and the note that overturns it:

1. `docs/EVENTS.md`, the thought bubble's row: "on the junction box's corner square where every
   crosswalk begins, on the stripes and on the road the arrow is still true and the bubble stays
   up", and the record speckled-egret-dappled-newt's pick that the cross-the-street bubble stays
   until she is across. Overturned by (inbox #2043 in dappled-hawk) for the stripes and the road;
   the corner square keeps it (build 1).
2. `HintWatch`'s rule, in its suite's header: "a bubble whose watcher says its moment is over
   comes down at once". Overturned by the addition to (inbox #2043 in dappled-hawk): after about a
   second, never abruptly.
3. The record grassy-beaver-quiet-egret's trigger for walk-wide, "a source ahead of her within
   eight tiles whose `caret_strength()` is the amber one"; `WalkWideWatcher`'s own sentence "the
   very answer the caret draws, so the bubble and the caret never disagree"; and the two places
   `docs/EVENTS.md` says the sound lines stand "beside the thing under the amber caret". The amber
   gate was the design's pick, not the player's words; overturned by inbox #2045. The
   caret itself is untouched: it stays the danger mark it is.
4. The record sandy-hawk, pick 7: "Existing cues only, and the bubbles' counts stay three a run".
   Overturned by inbox #2045 for the thoughts about an obstacle: one more hint, and a count of
   once for each kind of thing (build 2). The seven other hints keep three a run.
5. `CrossStreetWatcher.LOOK_AHEAD_TILES` (4), a design number: a sidewalk shut four tiles ahead
   is 1.4 s away, later than the moment she sees it. Overturned by inbox #2045 (build 2). The
   same build makes "a body shuts her sidewalk" true: `docs/EVENTS.md`'s "a body of any kind"
   becomes a body that leaves her no room to pass.
6. The record amber-yak-coral-panda's pick, held by `tests/test_hud.gd`'s test "her thought and
   the teaching line stand together". Narrowed by (inbox #2040 in dappled-hawk): a thought that
   asks a move covers the teaching line (build 3).
7. Not adopted from striped-llama's own item: "way-to-park start not shown while she already walks
   toward the park" and "chalk-mark and hut not shown while she already heads for the mark or the
   door". These three thoughts name a thing and carry no direction to correct against, and the
   later note, inbox #2045, asks for exactly such thoughts at sight (a harmless obstacle gets one). They keep
   going up at sight and gain only an end (build 1, pick B1.5).

**Read against inbox #2045 and kept, as a fork for the player** (section 8, F2): the
turn-back bubble waits for the press because shown at sight it "basically tells the player they are
going the wrong way even though they are still on the correct path" (speckled-elk #1811). That
sentence is also why, on a tutorial day, build 2 names only things on her route's ground: a
thought about a leaf blower on the next street would read the same way.

## 4. Build 1: no bubble while she already does what it asks (striped-llama)

Answers (inbox #2042 in dappled-hawk) and (inbox #2043 in dappled-hawk) with its addition.

### 4.1 The rule and its two owners

- **What "she already does what it asks" means is each watcher's own**, because only the watcher
  knows what its hint asks. Each holds one private test and uses it twice: `asks()` answers false
  while it holds (the bubble never goes up), and `is_over()` answers true once it holds (the bubble
  is obsolete). `BackToRouteWatcher._walks_the_way_of()` and `TurnBackWatcher` are the two built
  this way already and are the pattern.
- **How an obsolete bubble goes is `HintWatch`'s**, the one owner of the column, the show's length
  and the report to the bus. No watcher holds a timer for it.

### 4.2 How an obsolete bubble goes (`HintWatch`, `ThoughtBubble`, the HUD's line)

- When the showing watcher's `is_over()` first answers true, the bubble **begins to leave**: its
  time left becomes the lesser of what it had and `OBSOLETE_SECONDS`. It is never taken down on
  that tick.
- **Once leaving it leaves.** `is_over()` is not asked again, and its picture, its sign and the
  direction it reported are kept as they were: the sign is not made again while leaving, so an
  arrow never turns round on the way out (the cross-the-street arrow would point back from the far
  sidewalk).
- **The last `FADE_SECONDS` of every bubble's time is a fade**: the cloud, its picture and its sign
  go to nothing together (`ThoughtBubble.fade_to(share)`, which sets its own `modulate.a`;
  `put_up()` sets it back to 1), and the thought line on the HUD fades with it. This holds for a
  bubble whose four seconds run out as for an obsolete one, so there is one way a bubble leaves by
  itself.
- **Three things still take the column at once**, because the column is needed that tick: a higher
  hint replaces it (also while it is leaving), the exclamation mark takes her column (a pause: the
  time left does not run, and the bubble returns with the share it had), and a walk's start.
- **The HUD's line mirrors it.** A new bus signal, `EventBus.thought_leaving(seconds: float)`, is
  said once when the fade begins (and again with what is left if the bubble returns from under the
  exclamation mark inside its fade). The HUD fades `_thought`'s alpha to nothing over `seconds`;
  `thought_put_up` sets it back to 1 and `thought_taken_down` clears the line as now. The line has
  no timer of its own: the length is told.
- **Counting is unchanged**: a bubble that stood under `COUNTED_AFTER_SECONDS` (1.0 s) when it
  went gives its show back. An obsolete bubble stands at least `OBSOLETE_SECONDS` more, so it
  always counts, and only a replacement can still give a show back.
- **The run log** gets one more `cue` line, written when a bubble begins to leave:
  `thought bubble: <hint> obsolete after N s`. The line "taken down after N s, its show given
  back" stops being written for a watcher's ending (it cannot happen) and `docs/TELEMETRY.md`'s
  `cue` row says so.

**Numbers.**

| Constant (in `HintWatch`) | Value | Reason |
|---|---|---|
| `OBSOLETE_SECONDS` | 1.0 | The player's "after like a second". Not shorter than `COUNTED_AFTER_SECONDS`, so a bubble that left this way was readable and is counted. |
| `FADE_SECONDS` | 0.4 | Leaves 0.6 s of the second at full strength; a little longer than a rim's fade in (`EntityHalo.FADE_IN_SECONDS`, 0.3 s), so it reads as leaving and not as vanishing. Felt, to be judged by playing. |

### 4.3 Each hint

"Headed onto the stripes" and "walks the arrow's way" read `HintFrame.heading()`, her facing, with
the family's cosine (`ALONG_COSINE`, 0.7).

| Hint | Never goes up while | Is obsolete (begins to leave) once | Owner |
|---|---|---|---|
| use the crosswalk (`use_zebra`) | she is on the stripes or a sidewalk (as built: it asks on a `ROAD` tile only), or on the road **headed onto the stripes** | she is off the road (stripes or sidewalk), or headed onto the stripes | `UseZebraWatcher` |
| cross the street (`cross_street`) | she is not walking along a sidewalk (as built) | she is on the carriageway or the stripes (`ROAD` or `CROSSING`), or on her sidewalk facing the arrow's way, or the direction read on a sidewalk is no longer the one shown (the far sidewalk, another street: as built). On the corner square it stays | `CrossStreetWatcher` |
| turn back (`turn_back`) | as built (it waits for the press) | as built: walked 8 px away, or the arrow no longer true | `TurnBackWatcher` |
| wrong way (`back_to_route`) | as built: she walks the arrow's way | as built: 8 px walked the arrow's way | `BackToRouteWatcher` |
| the way to the park (`way_to_park`) | as built (in the park) | she stands in the park | `WayToParkWatcher` |
| the chalk mark (`chalk_mark`) | as built (once a walk, at sight) | she is within `AT_PIXELS` of the mark | `ChalkMarkWatcher` |
| walk through the hut (`walk_through_hut`) | as built (a door she has met) | she is within `AT_PIXELS` of the door it showed | `WalkThroughHutWatcher` |
| walk wide (`walk_wide`) | written with its new trigger in build 2, which rewrites the file; build 1 leaves `walk_wide_watcher.gd` alone (its amber trigger does not go up on the tutorial, section 2) | | `WalkWideWatcher`, build 2 |

**Headed onto the stripes** (`UseZebraWatcher`): stepping from her tile along her heading in half
tiles, a `CROSSING` tile comes within `TOWARD_STRIPES_TILES` before any tile that is neither
`ROAD` nor `CROSSING`. A zero heading is not headed anywhere. A step into the road that is not
toward stripes still shows the bubble, which is what `docs/EVENTS.md` means by "the one a step into
the road shows".

**Across** (`CrossStreetWatcher`) needs no rule of its own: on the far sidewalk the watcher asks
only if that sidewalk is itself shut ahead with the other one open, which is a new true ask. A test
holds it.

| Constant | Value | Reason |
|---|---|---|
| `UseZebraWatcher.TOWARD_STRIPES_TILES` | 4 | The four tiles the family already calls "ahead of her" (`CrossStreetWatcher.LOOK_AHEAD_TILES` as built); it covers the reproduced walk, 3.2 tiles of road before the stripes. |
| `AT_PIXELS` (chalk mark, hut) | 48 (a tile and a half) | She is at the thing: nearer than a sidewalk is wide. |

### 4.4 Classes and layers

No new class. `HintWatch` and the watchers (simulation, `src/player/hints/`), `ThoughtBubble`
(simulation, the same folder) gains `fade_to()`, `EventBus` (model) gains one signal, `HUD`
(view) listens to it. Nothing points upward: the watch tells the bubble it owns and the bus, the
HUD hears the bus.

### 4.5 Tests

`tests/test_hint_watchers.gd` (each over the suite's fakes, the watcher it names only):

- the crosswalk asks nothing on the road headed onto the stripes, and asks headed away from them
  (fails today: the reproduced 0.9 s bubble);
- the crosswalk's bubble is over once she is on the stripes, and once she is back on a sidewalk; it
  is not over on the road headed away (fails today: `UseZebraWatcher` has no `is_over()`);
- cross the street is over on a road tile and on the stripes, and when she faces the arrow's way on
  her sidewalk; it is not over on the corner square (fails today: it ends only on a changed
  direction);
- cross the street asks nothing on the far sidewalk with the shut one beside her;
- the way to the park is over in the park; the chalk mark is over at the mark; the hut is over at
  its door.

`tests/test_hint_watch.gd` (fake watchers, fake bubble that records `fade_to()`, the real stroller
as the suite has it):

- a bubble whose moment is over is still up on the next tick and down after `OBSOLETE_SECONDS`
  (replaces "comes down before its time"; fails today);
- its last `FADE_SECONDS` are told as falling shares, and a bubble that runs its four seconds
  fades the same way;
- a leaving bubble keeps its sign when its watcher's direction changes, and is not reported up
  again;
- a higher hint replaces a leaving bubble on that tick;
- an obsolete bubble's show stays spent;
- the leaving is reported once on the bus with the seconds left, and the coming down once after it;
- the exclamation mark over a leaving bubble takes it down, and it returns with the time it had.

`tests/test_thought_bubble.gd`: `fade_to()` sets what it draws at, and `put_up()` restores it.
`tests/test_hud.gd`: her thought's line fades over the seconds it is told and is whole again on the
next thought. No test asserts a constant's value.

### 4.6 Verifying

**Headless.** The suites above, then `tools/test.sh` whole, `tools/check_layers.py` and
`./tools/lint.sh`. Then the hint walk again, committed as a probe of the entry
(`tests/probes/striped_llama_hint_walk.gd`, the investigation's probe with its `HintWatch` nodes
freed, since as written it fails the runner's leak check): on the three seeds no step on a
`CROSSING` tile has the crosswalk's bubble at full strength more than `OBSOLETE_SECONDS` after
she left the road, the 0.9 s bubble is gone on the four walks that had it, day 1's way-to-the-park
bubble stands its time on seeds 5152 and 71717, and cross-the-street ends within
`OBSOLETE_SECONDS` of her first step onto a carriageway. The PR quotes the lines.

**By playing** (a person): whether a second is the right length and the fade reads as leaving;
stepping onto the stripes by keyboard and by joystick from the doorstep; whether a cross-the-street
bubble that leaves as she steps off the curb feels early.

### 4.7 Files

`src/player/hints/hint_watch.gd`, `thought_bubble.gd`, `use_zebra_watcher.gd`,
`cross_street_watcher.gd`, `way_to_park_watcher.gd`, `chalk_mark_watcher.gd`,
`walk_through_hut_watcher.gd`; `src/autoload/event_bus.gd`; `src/ui/hud.gd`;
`tests/test_hint_watch.gd`, `test_hint_watchers.gd`, `test_thought_bubble.gd`, `test_hud.gd`,
`tests/probes/striped_llama_hint_walk.gd`; `docs/EVENTS.md` (the thought bubble's row),
`docs/TELEMETRY.md` (the `cue` row); the PR's record under `docs/decisions/`.

## 5. Build 2: the tutorial says at sight what to avoid and what is harmless (sunny-tapir)

Answers (inbox #2041 in dappled-hawk) and inbox #2045.

### 5.1 What the player sees

A thing of the street's events gets a thought **the moment it comes into view ahead of her**,
before it costs anything, so the choice of a way is made with the thing in sight and never after
the cost. Two thoughts, told apart by whether the thing is loud:

| Thought (hint id) | When | Cloud | Words beside it |
|---|---|---|---|
| loud: keep away (`walk_wide`) | a **loud** thing comes into view ahead | the thing, with the three amber sound lines (`HintSign.NOISE`, as built) | "That's loud. Let's cross the street." when it stands on her own sidewalk ahead and crossing is the true move; otherwise "That's loud. Let's keep our distance." (the line as built) |
| harmless (`walk_past`, new) | a **quiet** thing comes into view ahead that is not on her own sidewalk and shuts no street | the thing alone, no sign | "That one is quiet. We can walk past it." |

- **Loud** is the row's own data: `EventInstance.peak() > 0`, the peak of its field. **Quiet** is a
  peak of zero. Nothing is measured at her, so nothing waits for a cost.
- **In view** is `VisibleView.sees()` of the thing's body, the one answer to "can she see it".
  **Ahead** is the cosine walk-wide has (`AHEAD_COSINE`, 0.3: about 72 degrees either side of her
  facing), so a thing behind her says nothing.
- **On her own sidewalk** is the street's geometry, never her heading: the thing's body stands on
  the stretch of the sidewalk she is walking along (`FarSidewalk.her_stretch()`, 5.3).
- **Crossing is the true move** where she walks along a sidewalk, the thing stands on it ahead, the
  far sidewalk beside her is open and has no body on it, and a crosswalk lies within ten tiles: the
  tests cross-the-street has, asked of one object (`FarSidewalk`).
- **The words go one way only while a bubble stands**: a loud thought that went up with "keep our
  distance" (he was seen from the junction) becomes "cross the street" once she walks along his
  sidewalk, and never turns back.
- **Which loud thing, when several are in view**: the nearest on her own sidewalk; if none, the
  nearest. A loud thought standing for a thing elsewhere is obsolete the tick an untaught loud
  thing is on her own sidewalk, so the one she is about to meet is never kept waiting four seconds.
- **On a tutorial day, only things on her route's ground are named** (a tile the route runs over,
  `TutorialRoute.runs_over()`, or its kept ground, `kept_ground()`, where day 2's crash stands),
  plus anything on her own sidewalk. A walk brings thirty things into view (section 2); the ones on
  the next street are not hers to decide about, and a thought about one tells her she is going
  wrong when she is not (speckled-elk #1811). On every other day a walk has no route and any thing
  in view ahead is named, once for its kind.
- **The sign carries the lesson with the sound off and the words unread**: sound lines beside a
  thing mean it makes noise, and a thing with none beside it makes none. One meaning for the mark;
  no new sign.
- **Not named by either**: a checkpoint's hut, post or boom (the hut has its own thought), a thing
  that chases her (`pursues()`: the exclamation mark and the run lesson are its cues), a thing
  with no picture (the playground), and, for the harmless thought, a body that shuts a street (its
  tile is closed or barred, `CityMap.is_closed()`, `is_barred_at()`: the turn-back thought
  answers a seal, and "we can walk past it" would be false of one). People of the crowd are named
  by neither: they are not obstacles of the street's layout, and a crowd body's caret stays its own
  mark.

**The cross-the-street thought goes up at sight too, and only for a body that shuts her sidewalk.**

- It looks along her sidewalk as far as she can see (`LOOK_AHEAD_TILES` 10 in place of 4) and
  answers a body only once it is in view.
- **A body shuts her sidewalk** when its centre stands on her sidewalk's stretch and the room it
  leaves beside it, the sidewalk's width less twice its `solid_reach()`, is narrower than she is
  with the pram (the stroller's own body width, which the builder reads from the stroller and
  names). The delivery van and the repair crew's van shut it; the food cart, a pinch, and a
  scaffold standing in an alley beside it do not. Without this the false bubble of section 2 holds
  the column while the dog walker passes, and "The sidewalk is blocked" is said of a sidewalk she
  can walk.

**Why the thoughts go up for the rows the bubbles miss today.** Cross-the-street asks for solid
bodies only, and the man shouting and the dog walker are walked through. Walk-wide waits for the
amber caret, which the tutorial never reaches (section 2). The new thoughts ask only what the row
is and where it stands.

**The layout does not change.** Every lesson row stays where the route's rules put it. The stall
keeps costing nothing on her line (`RouteLineRule`, the record grassy-beaver-golden-puffin), and
lesson (2) is said in a thought instead of passing unnoticed. Section 10 walks both days.

### 5.2 How long, what takes it down, how often

- **Four seconds** (`HintWatch.SHOW_SECONDS`), the last 0.4 s a fade (build 1).
- **Obsolete, so gone a second later** (build 1's rule): the thing it named is gone or behind her
  (the way to it and her heading disagree: a dot product under zero); for a loud thought that said
  to cross, she is on the carriageway or the stripes; for a loud thought about a thing elsewhere, an
  untaught loud thing is on her own sidewalk.
- **Taken down at once**: by a higher thought, the exclamation mark, a walk's start (as built).
- **Once a run for each kind of thing, for each of the two thoughts.** The ledger counts a show
  under the hint's id and the row's id together (`walk_wide/homeless_yeller`,
  `walk_past/delivery_van`), with a limit of one. The second man shouting says nothing. A lost
  attempt gives its shows back, as the ledger does for every hint, and a bubble replaced before it
  stood a second gives its show back as built.
- **The harmless thought goes up at most once a walk** (out, or home), and only after the column
  has been empty for `REST_SECONDS`. Quiet things are most of a street; one a walk is the contrast
  with the loud ones, never a commentary.
- Cross-the-street and the six other existing hints keep three shows a run.

### 5.3 Classes and layers

All in the simulation layer, `src/player/hints/`, beside the watchers that use them.

- **`FarSidewalk`** (new, `RefCounted`): the street geometry `CrossStreetWatcher` holds privately
  today, moved out whole so three watchers ask one object. Handed the map, the events and the
  `NearestCrossing`.
  - `way_across(frame: HintFrame) -> Vector2i`: the step from her sidewalk toward the carriageway;
    zero unless she stands on a sidewalk and faces along it.
  - `her_stretch(frame) -> Rect2`: her sidewalk for `LOOK_AHEAD_TILES` ahead, in world px, and
    empty off a sidewalk.
  - `is_the_answer(frame) -> bool`: `way_across()` is not zero, the far stretch has no body and
    every tile of it is open, and a crosswalk is near.
  `CrossStreetWatcher` keeps what is its own: which bodies shut her stretch
  (`_is_closed_by_a_body()`, now the rule of 5.1 and in view), its arming, its direction and
  build 1's ending.
- **`SeenObstacles`** (new, `RefCounted`): the things of the street's events she can see ahead,
  sorted once and handed to the two watchers, so "loud", "nameable" and "hers to decide about" each
  have one owner. Handed the `EventManager`, the `CityMap` and the `FarSidewalk`; told the walk's
  route (`begin_walk(route: TutorialRoute)`). It looks at most every `LOOK_EVERY_SECONDS` and
  keeps the answer between looks.
  - `loud_ahead(frame, spent: Callable) -> EventInstance` and `quiet_ahead(frame, spent)`: the
    thing to name, or null, passing over a kind `spent` says has no show left (so a taught kind
    never hides an untaught one behind it).
  - `is_ahead(thing, frame) -> bool` and `is_on_her_sidewalk(thing, frame) -> bool`, which the
    watchers ask again for the thing they named.
  - It asks `EventManager.rows_in_sight() -> Array[EventInstance]` (new, beside
    `doors_in_sight()`): every live event whose body the view sees.
- **`WalkWideWatcher`** (rewritten) and **`WalkPastWatcher`** (new): each asks `SeenObstacles`
  for its thing, shows its silhouette (`subject()`), keeps the thing it named and ends by 5.2.
  `WalkWideWatcher.direction()` is `FarSidewalk.way_across()` where the thing is on her sidewalk
  and `is_the_answer()`, else zero; once it is not zero for a standing bubble it is kept.
  `WalkPastWatcher` shows once a walk (armed again by `begin_walk()`).
- **`HintWatcher`** gains four answers with defaults, so the other watchers are untouched by
  them: `counted_as() -> StringName` (default the kind's id), `shows_a_run() -> int` (default
  `Tuning.HINT_SHOWS_PER_LESSON`), `waits_for_rest() -> bool` (default false) and
  `use_spent(spent: Callable) -> void` (default nothing), through which `HintWatch.setup()` hands
  each watcher the ledger's question "has the lesson counted under this id no show left". The two
  thoughts answer the id with the row's and a limit of `SHOWS_A_KIND`; `WalkPastWatcher` waits
  for rest.
- **`HintWatch`** counts under `counted_as()` against `shows_a_run()`, starts a rest of
  `REST_SECONDS` each time a bubble comes down, and does not let a watcher that waits for rest win
  while the rest runs (it is still asked every tick, as all are). The walk's `plan` line says
  "once a kind" for the two.
- **`HintKind`** gains `WALK_PAST`, appended, with the id `walk_past`. **`HintSigns`** answers
  no sign for it. **`HintPictures`** needs nothing: a subject is drawn as its silhouette for any
  kind.
- **`HintWords`** (view) and **`Texts`** (data): walk-wide says the crossing line when handed a
  direction and the kept line when handed none; the harmless line.
- **`SimulationBuilder._hint_watchers()`**: the order turn back, wrong way, use the crosswalk,
  cross the street, loud (walk wide), the way to the park, the chalk mark, the hut, harmless. It no
  longer takes the excitement sources.

**Data.** `Texts.THOUGHT_LOUD_CROSS := "That's loud. Let's cross the street."`,
`THOUGHT_QUIET := "That one is quiet. We can walk past it."`; `THOUGHT_LOUD` stays. American
English, in her voice for the two of them, as the other thought lines are.

### 5.4 Numbers

| Constant | Value | Reason |
|---|---|---|
| `SeenObstacles.AHEAD_COSINE` | 0.3 | Walk-wide's own number, kept. |
| `SeenObstacles.LOOK_EVERY_SECONDS` | 0.1 | A thought at sight does not need the pass over every live event sixty times a second; a tenth of a second is nine pixels of walking. |
| `FarSidewalk.LOOK_AHEAD_TILES` | 10 | 320 px, the view's half width and the crossing gate's own reach (`NearestCrossing.SEARCH_TILES`); with the in-view test the bubble goes up when she sees the body and never before. |
| `SHOWS_A_KIND` (in `Tuning`, beside `HINT_SHOWS_PER_LESSON`) | 1 | A kind of thing is taught once; 5.2. |
| `HintWatch.REST_SECONDS` | 2.0 | Half a show: a harmless thought never follows another bubble straight on. |

### 5.5 Tests

- `tests/test_far_sidewalk.gd` (new; the map and the events are the watchers suite's fakes): the
  way across from each of the four sidewalks; no way off a sidewalk or facing across it; her
  stretch is her own sidewalk ahead; the answer needs the far stretch open, bodiless and a
  crosswalk near.
- `tests/test_seen_obstacles.gd` (new): a loud thing in view ahead is the loud one and a quiet one
  the quiet one; the nearest on her own sidewalk wins over a nearer one elsewhere; a thing behind
  her, out of view, gone, with no picture, a hut, a boom or a chaser is neither; a quiet body on a
  barred tile, or on her own sidewalk, is not harmless; a spent kind is passed over for the next
  thing; on a walk with a route a thing off the route's ground is neither, and one on her own
  sidewalk still is; two asks inside a tenth of a second look once.
- `tests/test_hint_watchers.gd`: walk wide asks for a loud thing the tick it comes into view, with
  the way across where it is on her sidewalk and crossing is the answer, and none where the far
  sidewalk is shut (replaces "walk wide asks for an amber caret ahead"); its direction turns from
  none to the way across and never back; it is over once she has passed the thing, once she is on
  the carriageway after a crossing line, and once another loud thing is on her own sidewalk; it is
  counted under the row's id. Harmless asks once a walk and is over once she has passed. Cross the
  street asks for a shutting body ten tiles ahead that is in view, and not for one out of view, a
  body that leaves room to pass, or a body beside her sidewalk (the last two fail today). The four
  other cross-the-street tests stay green unchanged, the proof the move changed nothing.
- `tests/test_hint_watch.gd`: a watcher's own count and limit are the ones the ledger is asked
  with; a watcher is handed the ledger's question; a watcher that waits for rest does not win until
  the column has been empty for the rest, and one that does not wait wins at once.
- `tests/test_hint_words.gd`, `test_hint_signs.gd`, `test_hud.gd` ("every thought fits its
  label on one line" runs over the new lines by itself), `test_texts_catalogue.gd`.
- The event manager's suite, for `rows_in_sight()`, beside `doors_in_sight()`'s test.

### 5.6 Verifying

**Headless.** The suites; `tools/test.sh` whole; `tools/check_layers.py`; `./tools/lint.sh`.
A probe of the entry (`tests/probes/sunny_tapir_thought_walk.gd`: the hint walk with a line for
each bubble's going up and coming down, what it was counted as and how far the thing was) over the
six seeds of section 2 on both days. The PR quotes it against section 10's tables and says, for
each seed: how far ahead the stall, the dog walker, the man shouting and the food cart were when
their thought went up (the design's claim: at first sight, 170 px or more); that the dog walker's
thought went up on every walk that met him; every kind either thought named, so a wrong one is
seen; on how many seeds day 2's crash was named (10.2 says why it may not be); and that no walk has
a harmless thought within two seconds of another bubble. The frame record's `physics_rest` cost is
read before and after, for the pass over the live events.

**First pictures, before it is built everywhere** (sunny-tapir's own "to look at by eye"): stills
of the stall's thought, the man shouting's thought with its words, and a harmless thought, taken
with the capture flags the verify skill names, embedded in the PR's description.

**By playing** (a person): whether a thought at sight comes early enough to choose a way; whether
day 1 feels taught or talked at; whether a cloud with a thing and no sign reads as "fine" without
the words; the two new lines' wording.

### 5.7 Files

New: `src/player/hints/seen_obstacles.gd`, `far_sidewalk.gd`, `walk_past_watcher.gd`;
`tests/test_seen_obstacles.gd`, `test_far_sidewalk.gd`,
`tests/probes/sunny_tapir_thought_walk.gd`. Changed: `src/player/hints/walk_wide_watcher.gd`,
`cross_street_watcher.gd`, `hint_watcher.gd`, `hint_watch.gd`, `hint_kind.gd`,
`hint_signs.gd`; `src/events/simulation/event_manager.gd`; `src/simulation_builder.gd`;
`src/ui/hint_words.gd`, `src/ui/texts.gd`; `src/autoload/tuning.gd`; the suites named in 5.5;
`docs/EVENTS.md` (the thought bubble's row, the sound lines' row, "The lessons on the tutorial
route"), `docs/TELEMETRY.md` (the `plan` row's hint counts); the PR's record.

## 6. Build 3: what is shown at once, in one order (sunny-tapir)

Answers (inbox #2040 in dappled-hawk), and the halo half of (inbox #2041 in dappled-hawk).

### 6.1 The order

One order across every channel (the filer's proposal, adopted), top first:

1. **The danger marks**: the exclamation mark over her, the carets, the halos, the screen-edge
   badges. Always drawn, never held back, never words. Each sits on its own thing, so they do not
   compete for a place, and they are the fairness the lethal rows owe. The exclamation mark owns
   her column (as built).
2. **A thought that asks a move now**: turn back, wrong way, use the crosswalk, cross the street,
   loud (walk wide). Cloud and words.
3. **The teaching line**: a control's lesson, a task's brief, the glow's lesson (6.3).
4. **A thought that names a thing**: the way to the park, the chalk mark, the hut, harmless. Cloud
   and words.

What follows from it:

- **One cloud** (as built): among the thoughts the higher replaces the lower, and the watchers'
  order (5.3) is this order.
- **One sentence asks her to act at a time.** While a thought of rank 2 stands, the teaching line
  is covered and its time does not run; when the thought is down it returns for the time it had,
  and for at least `TEACH_RETURN_SECONDS`. A teaching line said while such a thought stands waits
  the same way. The HUD owns this, since both lines are its own.
- **A thought of rank 4 and the teaching line may stand together**, as today: neither asks for a
  reaction, and holding either back loses words the player likes (day 1 opens with the walking
  lesson and the park's thought, and a thought held seven seconds has passed its thing).
- **Held back, never dropped**: a covered teaching line (returns), a lower thought whose thing is
  still there when the column frees (it is asked every tick and goes up then), a bubble under the
  exclamation mark (returns). **Dropped**: a lower thought whose moment passed while it waited;
  nothing queues behind the column.
- **How a repeated message tires out**: three shows a run for each lesson's hint and one for each
  kind of thing (5.2), given back on a lost attempt; one bubble each time she goes wrong, never one
  a tick (each watcher's arming); the harmless thought once a walk and after a rest; a control's
  lesson and the glow's once a run. The wrong-way bubble shows every time, the player's own
  decision (gentle-owl #1253).
- **A new channel takes a place in this order before it is built.** The cues skill and
  `docs/EVENTS.md` say so, in a section of the visual vocabulary, "What is shown at once".

The order does not change with the day (sunny-tapir leaves this to the design): the counts already
make the later days quiet, and one order is one thing to learn.

### 6.2 Classes and layers

- **`HintWords.asks_a_move(hint: StringName) -> bool`** (view): true for the five ids of rank 2.
  The one place that says which thoughts cover the teaching line, beside the one place that says
  which hint says what.
- **`HUD`** (view): `_say()` and the teaching line's countdown in `_process()` go through one
  private pair, cover and uncover, driven by `_on_thought_put_up()` and `_on_thought_taken_down()`.
  While covered the label shows nothing and `_teach_left` does not fall. `_stack_the_thought()`
  needs nothing: a covered line parses as empty.

### 6.3 The glow's lesson

The thoughts of build 2 come before any halo, so they cannot point at one. The halo is taught the
first time it is there to be seen:

- **`ExcitementHalo`** (view) says `a_rim_reads_clearly` (its own signal) the first tick a
  source's rim is told a strength of `CLEAR_SHARE` of the full one or more.
- **`main`** (root) connects it to **`HUD.teach_the_glow()`**, which says
  `Texts.GLOW_LESSON := "The glow shows what is upsetting her."` on the teaching line for
  `TEACH_SECONDS`, once a run and never when the control lessons were learned before this run
  (`_lessons_learned`), the shape the pause lesson has.
- On the measured walks along her line this is the man shouting's rim on four of six seeds; a
  player who crosses as the thought says may not see it on day 1, and has not needed it.

### 6.4 Numbers

| Constant | Value | Reason |
|---|---|---|
| `HUD.TEACH_RETURN_SECONDS` | 2.0 | A line that comes back is given time to be read; its last second is its fade. |
| `ExcitementHalo.CLEAR_SHARE` | 0.5 | Half strength is a net of about 4 points landed: above the floor every rim starts at (0.2), so the line is said of a rim a player can find. |

### 6.5 Tests

- `tests/test_hud.gd`: a thought that asks a move covers the teaching line and holds its time; the
  line returns when the thought comes down, for at least the return time; a line said under such a
  thought is shown after it; a thought that names stands with the teaching line (the existing test,
  narrowed); the glow's lesson is said once a run and not with the lessons learned; it waits under
  a thought that asks a move.
- `tests/test_hint_words.gd`: every hint id either asks a move or does not, and the five that do
  are the five of rank 2.
- `tests/test_halo.gd`: a rim told a clear strength is said once, and one under it is not.

### 6.6 Verifying

**Headless.** The suites, `tools/test.sh` whole, layers, lint. **By playing** (a person): day
1's first ten seconds (the walking lesson, the park, the stall); whether a covered lesson coming
back reads as the same lesson or as noise; the glow's line beside a rim.

### 6.7 Files

`src/ui/hud.gd`, `hint_words.gd`, `texts.gd`, `excitement_halo.gd`; `src/main.gd`;
`tests/test_hud.gd`, `test_hint_words.gd`, `test_halo.gd`; `docs/EVENTS.md` ("What is shown at
once"); `.claude/skills/cues/SKILL.md` (the order's rule, a skill change the PR flags to the
player); the PR's record.

## 7. Order of the builds

One after another, each merged before the next starts: **build 1, then build 2, then build 3.**
They are not built side by side, because they share files: `hint_watch.gd`,
`cross_street_watcher.gd`, `test_hint_watch.gd` and `test_hint_watchers.gd` (1 and 2);
`hud.gd` and `test_hud.gd` (1 and 3); `hint_words.gd`, `texts.gd` and `test_hint_words.gd`
(2 and 3); `docs/EVENTS.md` (all three). Build 1 first because build 2's thoughts end by its
rule; build 3 last because its order ranks the thoughts build 2 adds.

## 8. Picks open to the player's overturn, and forks

Every pick below is built as recommended and named in its PR as open.

**Build 1.**

- B1.1 An obsolete bubble stands one more second (`OBSOLETE_SECONDS` 1.0).
- B1.2 It goes by fading over its last 0.4 s, cloud and words together; the other option is to
  stand whole for the second and then go.
- B1.3 A bubble whose four seconds run out fades the same way, so there is one leaving.
- B1.4 A higher hint, the exclamation mark and a walk's start still take the column at once.
- B1.5 The way to the park, the chalk mark and the hut still go up at sight whatever her heading,
  and only gain an end (in the park, at the mark, at the door). The stricter reading, in
  striped-llama's item, keeps them down while she already heads there; its cost is that a mark or
  a hut ahead on her way is never named.
- B1.6 "Headed onto the stripes" looks four tiles along her facing.
- B1.7 Cross the street stays up on the corner square and leaves from her first step onto the
  carriageway or the stripes.

**Build 2.**

- B2.1 Loud is a peak above zero and quiet a peak of zero; nothing between is "a little loud".
- B2.2 A loud thing she is already clear of (the stall across the street) still gets the loud
  thought at sight, with "keep our distance", so lesson (2) is said. A strict reading of (inbox
  #2043 in dappled-hawk) would keep it silent, since she already keeps her distance; F3.
- B2.3 The harmless thought has no sign; the other option is a new "quiet" sign, a design decision
  and a new picture.
- B2.4 Once a run for each kind of thing; the other option is three a run for each thought, which
  spends every loud show on day 1's walk out and leaves day 2 with none.
- B2.5 The harmless thought once a walk, after a two-second rest, ranked last.
- B2.6 On a tutorial day only things on the route's ground are named. The other option names every
  thing in view, which on the measured walks puts a leaf blower's thought over the dog walker's.
- B2.7 Cross the street looks ten tiles ahead, waits for the body to be in view, and answers only a
  body that leaves her no room to pass.
- B2.8 The words: the crossing line and the harmless line.
- B2.9 People of the crowd get no thought.
- B2.10 Day 2's crash is named only when the column is free in the half second it is ahead of her;
  the food cart's thought holds it on the measured seed (10.2). The other option lets the loudest
  thing in view take the thought from a quieter one.

**Build 3.**

- B3.1 One order for every day.
- B3.2 A thought that names and the teaching line stand together; the stricter option holds that
  thought's words until the lesson ends, and loses them when the thing has passed.
- B3.3 The glow's lesson: the wording, once a run, at half strength.
- B3.4 A covered lesson returns for at least two seconds.

**Forks: these change a recorded rule or the player's own words, so they go to the player through
the orchestrator and are not built.**

- **F1. Showing the halo in the loud thoughts' clouds.** The glow's lesson (6.3) needs a rim to be
  lit, so it is the one lesson here that comes after a cost, and a rim at first light is at its
  faintest (section 2). The proactive way to teach the mark is to draw the thing in the cloud
  wearing its rim, beside the sound lines: the legend, at sight. It widens the halo's narrow
  exception ("nothing else gets a halo by analogy", the cues skill) and draws a mark in the cloud
  that is not a baked picture. Recommended: yes, as a follow-up to build 2, if the player agrees
  the cloud may quote the rim; until then 6.3 stands.
- **F2. Whether inbox #2045 reaches the turn-back bubble.** It waits for the press by the
  player's own words (speckled-elk #1811: shown early it "tells the player they are going the wrong
  way even though they are still on the correct path"). This design keeps it: a seal beside her
  way is not an obstacle on it. Recommended: keep.
- **F3. Whether a thought at sight is wanted where (inbox #2043 in dappled-hawk) would stay
  silent.** A thought at first sight goes up, by its nature, before she has done anything wrong, so
  it can stand while she already does the right thing (the stall across the street, a park she is
  walking toward). Picks B1.5 and B2.2 rest on reading inbox #2045, the later note, as wanting
  that, with words that name the thing and never a correction against her way. If the player reads
  #2043 strictly, both flip.

## 9. Found, and where it went

- **Cross the street goes up for a body she can walk past** (a scaffold in an alley beside her
  sidewalk on day 1, the food cart on day 2; section 2). Build 2 fixes it, since the false bubble
  takes the column from the dog walker's thought (5.1).
- **The investigation's probe fails the runner's leak check** as written (its `HintWatch` nodes
  stay under the runner); 4.6 has the fix.
- **Sound lines in the world** (the entry spry-osprey, sound lines off a source on a pulse) would
  show the man shouting's yell on him, the same three arcs the clouds quote. Nothing here waits on
  it.
- **The halo is faint through the whole tutorial** (section 2). Nothing here changes how a rim
  reads (PLAYTEST-112); F1 and the glow's lesson are what this design does about it, and whether
  that is enough is judged by playing.

## 10. The plan in one place: days 1 and 2, thing by thing

What the player sees on the two tutorial walks once the three builds are in, in the order she meets
things. The times are the measured walk along her line on seed 5152 (section 2); other seeds differ
by a second or so, and a player who stops or wanders shifts them. "At first sight" is the tick the
thing's body is in view ahead of her (inbox #2045). Every thought stands four seconds with a 0.4 s
fade unless something below ends it sooner, and an obsolete one is gone a second after it became
obsolete (build 1).

### 10.1 Day 1, the walk out (26 s)

| When | Thing | Taught as | Shown | Ends | Again |
|---|---|---|---|---|---|
| 0.0 s | the controls | a lesson | the teaching line, "Tap to walk, ..." (as built), 7 s | its time; covered while a thought that asks a move stands, then back for what it had left | day 1 only |
| 0.1 s | the park, her goal | a goal | cloud: the park tree. Words: "A park will get her to sleep." (as built) | replaced at 1.8 s by the stall's thought, having stood long enough to count | once more when the park comes into view; three a run |
| 1.8 s, 328 px ahead | **the market stall**, lesson (2), on the far sidewalk of her street | **to avoid** (loud) | cloud: the stall with the sound lines. Words: "That's loud. Let's keep our distance." No halo and no caret: it costs nothing on her side | its four seconds, at 5.8 s (she is beside it at 5.5 s) | never again this run: the kind is taught |
| 1.6 s to 26 s | scaffolding, skips, moving vans on the next streets and in alleys | nothing said | nothing: they are not on her route's ground | | |
| 6.6 s, 6.9 s, 14.4 s | a leaf blower, cafe tables, an alley's mouse, off her route | nothing said at sight | their halo if they charge her (a leaf blower's rim lights for 0.5 to 2.4 s on three seeds) | | each is named at first sight on a later day, once |
| 8.1 s, 177 px down her own sidewalk | **the dog walker**, lesson (3), coming toward her | **to avoid** (loud) | cloud: the dog walker with the sound lines. Words: "That's loud. Let's cross the street." His halo lights about 0.8 s later, faint | he is behind her at 9.5 s, so gone by 10.5 s; or a second after she steps onto the road or the stripes. On the road away from the stripes, use-the-crosswalk follows | never again: the second dog walker, on the walk home, says nothing |
| 12.3 s, 209 px ahead | **the delivery van**, lesson (4), silent, across the street from her line | **harmless** (quiet) | cloud: the van alone. Words: "That one is quiet. We can walk past it." It goes up once the column has rested two seconds | she is past it at 14.2 s, so gone by 15.2 s | the walk's one harmless thought; the kind is taught |
| the same van, if she walks its sidewalk | | a shut sidewalk | cross the street, from first sight: the crosswalk with the arrow, "The sidewalk is blocked. Let's cross the street." (as built) | a second after she steps onto the carriageway or the stripes | three a run |
| 17.0 s, 174 px ahead | **the man shouting**, lesson (6), on her sidewalk of the last street, seen as she turns at the junction before it | **to avoid** (loud) | cloud: the man with the sound lines. Words: "That's loud. Let's keep our distance.", becoming "That's loud. Let's cross the street." once she walks along his sidewalk. His halo lights at about the same moment, faint at first | she reaches him at 18.4 s; gone a second after he is behind her or she is on the carriageway, or at four seconds | never again this run |
| about 20 s, on four seeds of six | the man shouting's halo at half strength | the mark | the teaching line: "The glow shows what is upsetting her.", 7 s (build 3) | its time | once a run |
| about 20 to 24 s | the park in view | a goal | the park thought's second show | a second after she stands in the park, or four seconds | |
| 24 s on | the playground and the squirrels in the park | nothing said | nothing: no picture, and not her route's ground | | |

The walk home shows no loud thought (every kind on the way is taught), at most one harmless thought
for a quiet kind not yet named, and the wrong-way and turn-back thoughts whenever she earns them.

### 10.2 Day 2, the walk out (30 s)

No controls lesson and no park thought at the start: she walks a way she knows (as built).

| When | Thing | Taught as | Shown | Ends | Again |
|---|---|---|---|---|---|
| 4.1 s, 337 px ahead | **the food cart**, lesson (7), a pinch on her sidewalk of the street after the bend | **to avoid** (loud) | cloud: the cart with the sound lines. Words: "That's loud. Let's keep our distance.", becoming the crossing line if she walks along its sidewalk with the far one open. No cross-the-street bubble: the cart leaves room to pass | its four seconds, at 8.1 s; she passes it at 8.6 s | never again |
| 6.9 s, 324 px straight on at the bend | **the crash**, loud, shutting the street she does not take | **to avoid** (loud) | the same loud thought, "That's loud. Let's keep our distance.", if the column is free while it is ahead of her. On this seed the food cart's thought holds it, and the crash is behind her half a second later | | named on the first walk it is ahead with the column free (pick B2.10) |
| 1.6 s to 30 s | construction, moving vans, skips, scaffolding off her route; day 1's stall on a street she remembers | nothing said | nothing (off her route's ground; the stall's kind is taught) | | |
| 12.3 s, 209 px ahead | **the repair crew's van**, lesson (8), silent, across the street from her line | **harmless** (quiet) | cloud: the van alone. "That one is quiet. We can walk past it." | a second after she is past it | the walk's one harmless thought |
| the same van, if she walks its sidewalk | | a shut sidewalk | cross the street, from first sight | as on day 1 | three a run, with day 1's |
| near the end | the second park in view | a goal | the park thought (as built) | in the park | |

Day 2's bar peaks at 1.7 of 100 on the measured walks: nothing on her line costs her, so no halo
and no glow's lesson is expected on it.

### 10.3 Every channel, ranked

| Rank | Channel | Where | Stands with | Loses to | When it loses |
|---|---|---|---|---|---|
| 1 | the exclamation mark | over her | everything in the world | nothing | |
| 1 | carets, halos, screen-edge badges | on the thing, or the screen's edge | everything | nothing: each has its own cap as built (eight rims) | |
| 1 | a task's red arrow | in the world, on the place | everything | nothing | |
| 2 | a thought that asks a move: turn back, wrong way, use the crosswalk, cross the street, loud. Cloud and its line | her column; the thought line | the danger marks; a covered teaching line under it | the exclamation mark; a thought higher in that list | held under the mark and back after; replaced by a higher thought, with its show back if it stood under a second |
| 3 | the teaching line: the controls, a brief, the glow | the bottom of the screen | a thought of rank 4 | a thought of rank 2 | covered with its time held, back for at least two seconds |
| 4 | a thought that names: the park, the chalk mark, the hut, harmless. Cloud and its line | her column; the thought line | the teaching line | every thought above it; the exclamation mark | waits while its thing is still in view, and is dropped once the thing has passed; harmless also waits two seconds after any bubble |

A thought's cloud and its line are one message and go up, fade and come down together. Nothing is
ever shown twice at once, and nothing queues: what waits is asked again every tick and goes up only
if it is still true.
