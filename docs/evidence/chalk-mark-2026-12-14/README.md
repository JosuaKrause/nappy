# Candidates for a new chalk mark

Evidence for the player's question whether a new chalk mark is needed (inbox #2273): five to choose from, F to J, for the mark on an
alley's floor that she touches to get a task of the resistance. Nothing here is in the game, in `art/` or on an atlas page, and
nothing is decided.

**Claim.** Each of the five is a few strokes of chalk, holds no ring with a cross, reads on the alley's dark floor at the size on
screen, has a touched state that differs in shape as well as in color, and is told from the sprout, the birds and the eye that the
resistance sprays. G, the envelope, is the builder's pick.
**Limits.** The alley is one capture of the game, day 6 in daylight; the marks, she and the thought bubble are laid into it by a
script. Whether a mark reads was judged on these pictures by the builder alone, and by nobody at play. The likenesses are what the
builder knows with a few short web searches, and no search of registered marks.

## What is in the folder

- `sheet.png`: today's mark and the five in one look.
- `choose.png`: the five alone, untouched and touched, for the choice.
- `f_hand.png`, `g_envelope.png`, `h_stroller.png`, `i_paper_boat.png`, `j_door.png`: one page for each: clean, turned and mirrored,
  in the thought bubble, with her at the mouth of the alley and beside it, at its faintest, beside today's mark and the three signs.
- `told_apart.png`: the five beside what else the game draws on the ground or over it.
- The `.svg` files: each mark untouched and touched, on the canvas, in the chalk and with the line of `art/props/chalk_mark.svg` and
  `chalk_mark_touched.svg`.
- `today_in_the_game.png`: the capture, with today's mark in it.
- `sheets.py`: makes the pictures.

Footprint: 21 files, 1.4 MB.

## Making it again

Source revision: today's mark, the parent and the stroller, the thought bubble and the scripts are the ones at
`49e27ad76215aef1fb032a8ac79eca763b081c7f`, which the capture was taken from too. The three sprayed signs are in the evidence of the
sign of the resistance at `6c02053bc0d1ed63d179a19e73f675c56d2f4ca4`, reachable through `refs/pull/2276/head`. The capture:

```sh
tools/shot.sh today_in_the_game.png 1.2 --seed 4242 --day 6 --spawn contact --player-view --invincible --skip crowd
```

The pictures, from the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/chalk-mark-2026-12-14
for sign in c_sprout e_two_birds d_closed_eye_2; do
    git show 6c02053bc0d1ed63d179a19e73f675c56d2f4ca4:docs/evidence/resistance-logo-2026-12-14/$sign.svg > "$SCRATCH/$sign.svg"
done
uv run python $HERE/sheets.py --graffiti "$SCRATCH" --scratch "$SCRATCH/renders" --out "$SCRATCH/pictures"
```

The script takes today's mark off the captured floor, lays it back with its own drawing, and stops when the two are more than 4 of 255
apart; they are 1 apart. So a candidate is drawn as the game would draw it. Two runs into empty folders wrote the same pictures byte
for byte. **The game's mark fades in and out between full and half strength**, and the pictures show it halfway, today's included.

## What the player has said

Of today's mark, a ring with an X, after hearing that it comes near a hate symbol, a plain upright cross in a ring: "let's not use
that then. okay so we need to come up with a new chalk mark as well? graffitis we can use multiple versions. the sprout, birds, and
eye I like." Before that, of the ring and the X as graffiti: "might be confusing as graffiti since we already use it for the task
marker" (both inbox #2273).

Of the touched state, earlier: "the narrative can be that she adds something to the mark to indicate that she has seen it"
(PLAYTEST-53). **So in each of the five she only adds chalk**, and nothing of the untouched mark is rubbed out.

## The five

| | strokes | says | touched | at the size on screen | in the thought bubble |
|---|---|---|---|---|---|
| F, the open hand | 1 | touch me | she has laid her hand on it, and it is full | reads; the three middle fingers run together at the gaps | reads |
| G, the envelope | 2 | somebody left a message | a letter stands out of it | reads at once | reads at once |
| H, the stroller | 4 | this one is meant for you | the hood is full | reads, and close to a shopping cart | reads |
| I, the paper boat | 2 | a child drew this | a wave under it, afloat | reads | reads |
| J, the door ajar | 3 | there is a way in | light in the gap | reads; a narrow one | reads, the smallest |

**F, the open hand**, is the only one that says what to do. An open hand also says stop, which is the opposite, and the man who gets
out of the unmarked van raises his.

**G, the envelope**, says that something is here for somebody, which is what the mark is: the note and not the errand. On the morning
of the first one she is told of rumors of "chalk messages in alleys". It is plain, the most like a sign on a button and the least like
a secret: a group that hides would hardly draw a letter where it leaves one.

**H, the stroller**, is for her and nobody else. It stands next to the real one in every picture, where it repeats it. It looks like
the sign for a place to park a stroller, and it tells her that she is being watched, which the story does not say at the first mark.

**I, the paper boat**, hides in plain sight: an alley with a child's chalk drawing in it is no evidence against anybody. It is
the one closest to the sprout, the birds and the eye in spirit, and a boat goes away, as she does at the end. For the same reason it
tells least that it is to be touched.

**J, the door ajar**, is an invitation. Lying on the ground it can be taken for a hatch, and the game has real doors that tasks lead
to.

## What each comes near

Looked at upright, turned a quarter, half and three quarters, and mirrored (the second row of each page). None is a letter, though
G's flap is a V and can make an M with its sides. No search found a sign of a hate group near any of the five.

- **F comes near several real signs, the most of the five.** The raised palm is the election symbol of the Indian National Congress.
  A hand is the badge of SOS Racisme in France, yellow with a slogan in the palm. Hands painted white were raised in Spain in 1996
  against ETA, and these are white. A red one is the Red Hand of Ulster and the sign of the campaign against child soldiers, and an
  open hand is a charm in Islam and Judaism. Upside down it is the same hand.
- **G comes near one party's sign, and it is an everyday picture.** The envelope is on the list of everyday things that India's Election
  Commission lends to small parties; the Indian Secular Front in West Bengal has stood under it since 2021, and in 2026 it was given
  to another party there. No movement or religion was found. It looks like the button for mail. Turned a quarter it is a
  box with an arrowhead in it, which lies on its side in no alley, since the mark is never turned.
- **H: nothing found** of a party, a movement or a religion. A baby's feet, which are the sign of the movement against abortion, are not
  in it. It looks like a web shop's cart.
- **I comes near a party's sign by its subject.** A boat is the symbol of the Awami League in Bangladesh; theirs is a long wooden one. Paper
  boats have been used in protests for refugees and by Extinction Rebellion, as an action and not as a sign.
- **J: nothing found** of a party or a movement. It looks like the signs for an exit and for logging out.

**In the game** (`told_apart.png`): none has the amber, red or blue of a cue, none holds an arrow, an arc of noise or a letter Z. The
one near pair is G and the steam grate, two boxes of one size on the ground; the grate is grey and barred, steams, and is a danger.
J is a box too, and upright.

## The pick: G, the envelope

It tells without a word that somebody left something for her, it is read soonest on the floor and in the bubble, it takes two strokes,
and its touched state tells a story of its own. **What speaks against it**: it is the least secret and the least poetic, a party in
India has used it, and it is a box on the ground as the grate is. **I, the paper boat, is the second choice**, and the first if
the mark is to feel like the sprout, the birds and the eye. H and J are the ones with no real sign near them.

## What a new mark touches in the game

Both pictures keep their canvas of 32 by 32, so the first three places need no change in code.

- `art/props/chalk_mark.svg` and `chalk_mark_touched.svg`, the two pictures, baked from `assets/atlases/membership.json`.
- `src/resistance/contact_point.gd` draws them on the alley's floor and fades them; its comment on `_draw_chalk()` says that they carry a
  circle and a cross.
- `src/player/hints/hint_pictures.gd` lays the untouched one in ink in the thought bubble beside the question mark, with 3 pixels cut
  off each side. All five stay inside that. G stands about 2 pixels low in the bubble, for the room its letter takes, and I about 2 high, for its wave.
- **Words that say the touched mark is "crossed through"**, which none of these is: `docs/NARRATIVE.md`, "Feedback"; three comments in
  `src/resistance/resistance_director.gd`; three messages in `tests/test_resistance_placement_kinds.gd`.
- `docs/GRAPHICS.md`, the row of the two pictures, and `docs/EVENTS.md`, the thought of the chalk mark, stay true as they are.
  `docs/NARRATIVE.md` speaks of a mark on an alley's wall, where the game draws it on the floor, with today's mark as with a new one.
- The words "Hmm, what is that chalk mark?", "A chalk mark" and the rumor of chalk messages name no shape and stay.

## Tried and left

- **Two shoe prints side by side**, to say stand here: a sole and a heel make a figure eight, and two of them are 88, a number that
  neo-Nazis use as a code. A baby's bare feet are the sign of the movement against abortion.
- **A hopscotch**: one square, two, one is a cross, and longer ones are a cross with two bars.
- **A snail**, one stroke and the prettiest: the emblem of Slow Food, and a sign of the Zapatistas and of the movement against growth.
- **A bow**, a present or a knot to remember by: two loops over two tails come near the sprout and near a campaign's ribbon.
- **A kite**: a party's sign in India and in Pakistan. **A fish**: the sign of Christians, and chalked for just this purpose.
- **A cat**: in the game a cat is something to keep away from. **A house**: an arrow pointing up.
- For H: a round basket under a hood with an upright edge, which made a ring cut by two lines at right angles. For I: a hull with a
  deep fold, a crown. For F, G and J: a touched state drawn anew (a solid print, an open envelope, the door swung wide), plainer but not something
  she adds.

## Not tried

- Any of them in a run of the game; the colder light of the third act, smoke, dusk.
- The other parent, the light row of the alley's floor, an alley that runs up the screen.
