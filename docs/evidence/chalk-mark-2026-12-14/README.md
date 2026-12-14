# The new chalk mark: the paper boat

Evidence for the mark on an alley's floor that she touches to get a task of the resistance. The player has chosen it: "the envelope is
funny but I think I'd go with the paperboat. the wiggly line is realistic for her to quickly squiggle to show message received"
(inbox #2282). Nothing here is in the game, in `art/` or on an atlas page.

**Claim.** The boat, two strokes of chalk, reads on the alley's dark floor at the size on screen: in an alley that runs across the
screen and in one that runs up it, in the light of the second, third and last act, and in the last light of a day. Her squiggle under
it is told from the boat alone by shape as well as by color.
**Limits.** Whether a mark reads was judged on these pictures by the builder alone, and by nobody at play. The search for what the boat comes
near is web searches, nearly all in English; registered marks were not searched, and the two large
collections of hate symbols (ADL, GPAHE) could not be read by a script, so they were reached through a search engine only.

## What is in the folder

- `boat.png`: the mark before and after she touches it, beside today's, in the game, in the thought bubble, beside the sprout, the birds
  and the eye that the resistance sprays, and beside other things on the ground.
- `squiggles.png`: her line under the boat, the tidy wave that turns hasty on the right in two tries, between the tidy wave and the first squiggle.
- `other_light.png`: later days, the last light of a day, an alley that runs up the screen.
- `left.png`: the four that are not the mark.
- `i_paper_boat.svg`, the mark; touched: `i_paper_boat_hasty_1.svg`, the pick, `i_paper_boat_hasty_2.svg`, the second try of it,
  `i_paper_boat_wave.svg`, the tidy wave, `i_paper_boat_squiggle_1.svg`, the first squiggle, and `i_paper_boat_squiggle_2.svg`, a tight scribble. All on the canvas of `art/props/chalk_mark.svg`, in its chalk and with its line.
- `f_hand`, `g_envelope`, `h_stroller` and `j_door`, each `.svg` and `_touched.svg`: the four others.
- `game_*.png`: captures of the game. In `game_today.png` it draws today's mark, in the others the boat.
- `sheets.py`: makes the four sheets.

Footprint: 32 files, 3.0 MB.

## Making it again

Source revision: the captures are of the game at `ecfcb8577e310485ad18c1e08ca792957069cb57`, and `game_today.png` at
`49e27ad76215aef1fb032a8ac79eca763b081c7f`. The three sprayed signs are `sprout.svg`, `two_birds.svg` and `closed_eye.svg` in
`docs/evidence/resistance-logo-2026-12-14/` at `f85e44754812409ccd720861c625bb84465f45d4`.

For the captures of the boat, `i_paper_boat.svg` stood in for `art/props/chalk_mark.svg` and a touched one for
`art/props/chalk_mark_touched.svg`, in the working tree alone. Every capture is `tools/shot.sh <file> <seconds> --player-view --spawn
contact` and:

| file | seconds | and |
|---|---|---|
| `game_today.png` | 1.2 | `--invincible --seed 4242 --day 6 --skip crowd` |
| `game_day.png` | 1.2 | `--invincible --seed 4242 --day 6` |
| `game_touched.png`, `game_touched_try_2.png`, `game_touched_wave.png` | 1.9 | `--invincible --seed 4242 --day 6 --walk 1w1e` |
| `game_alley_up.png` | 1.2 | `--invincible --seed 11 --day 6` |
| `game_cold.png` | 1.2 | `--invincible --seed 11 --day 10` |
| `game_last_days.png` | 1.2 | `--invincible --seed 11 --day 13` |
| `game_dusk.png` | 7.4 | `--seed 11 --day 10 --day-length 8` |
| `game_dusk_touched.png` | 3.5 | `--seed 11 --day 10 --day-length 3.8 --walk 1w1n1e` |

The two at dusk go without `--invincible`, under which the day's clock stands still. Where exactly she stands differs by some pixels from
run to run, so a new capture needs its mark's place in `sheets.py`. The sheets, from the repository root, with `$SCRATCH` a fresh folder:

```sh
uv run python docs/evidence/chalk-mark-2026-12-14/sheets.py --scratch "$SCRATCH/renders" --out "$SCRATCH/pictures"
```

The single tiles on `boat.png` are laid by the script. It lays today's mark on the floor of `game_today.png` first and stops when that is
more than 4 of 255 from what the game drew; it is 1. Two runs into empty folders wrote the same pictures byte for byte. The game's mark
fades in and out between full and half strength, and the tiles show it halfway and at its faintest.

## Her squiggle: the first try

One fast stroke: two quick humps, unequal, and then the hand runs out to the side. It starts and ends outside the boat's width, as a line
does that nobody measured.

- **The first try is the pick**: at the size on screen the humps stay apart, and the run-out is what tells a hurried hand from water.
- **The second try**, a tight scribble that folds back on itself, is the more hurried one. At the size on screen its folds fill up, and it
  reads as a jagged edge.
- **The tidy wave** reads as water that belongs to the drawing, and not as something she added.

Both tries still let the boat float. She only adds chalk, as the player said earlier: "the narrative can be that she adds something to the
mark to indicate that she has seen it" (PLAYTEST-53).

**In other light.** The boat is clearest on the second act's days, and stays plain in the third act's colder light and the last days' brown
one. In the last light of a day it is at its weakest, a dim blue on dark blue, and still a boat; today's mark takes the same light. The
squiggle's green turns to blue-grey then, so the shape alone tells the touched mark.

## What the boat comes near

**The Awami League's boat, the nearest real sign.** A boat is the election symbol of the Awami League, the party that governed Bangladesh
until August 2024, when an uprising led by students overthrew it. The United Nations' human rights office estimates that as many as
1,400 people may have been killed in those weeks, most of them shot by the state's security forces, and names violent elements of the party beside them
([UN](https://bangladesh.un.org/en/289108-bangladesh-un-report-finds-brutal-systematic-repression-protests-calls-justice-serious)). The party's activities
are banned since May 2025, and the election commission took the boat off its website that July
([Daily Star](https://www.thedailystar.net/news/bangladesh/elections/news/boat-symbol-removed-ec-website-3940901)). So to many people from there a boat
on a wall can stand for a government that shot at its people, which is the opposite of what the mark means in the game.

- *How it is drawn:* a long, low river boat seen from the side, black and filled, both ends swept up, a round woven cabin on it, a
  steering oar, a mast, and lines of water under it
  ([the party's symbol](https://commons.wikimedia.org/wiki/File:বাংলাদেশ_আওয়ামী_লীগের_প্রতীক.svg)).
- *How it is used:* on ballots, posters and banners, since the 1950s and in the election of 1970
  ([history](https://en.wikipedia.org/wiki/Boat_(politics))). No report was found of it as a mark that threatens anybody, on a door or elsewhere.
- *Could ours be taken for it?* By its drawing, hardly: ours is a folded sheet of paper, straight lines, a triangle standing in a hull, no
  cabin and no oar. The one thing they share, besides being boats, is a line of water under the hull, and her squiggle is less like it than
  the tidy wave is. By the idea alone, somebody who lived through it may think of it.

**The far right draws a boat too, with people in it.** "Das Boot ist voll" ("the boat is full") is a slogan against refugees. It goes back to a
Swiss minister's speech of 1942, when Switzerland turned refugees away, and the German far-right party Die Republikaner put it on election posters in the early 1990s,
with Germany drawn as a Noah's ark crowded with immigrants
([Pagenstecher](http://www.cord-pagenstecher.de/pagenstecher-2008c-boot-ist-voll.htm), [history](https://de.wikipedia.org/wiki/Das_Boot_ist_voll_(Phraseologismus))).
Australia's government used a small boat on a stormy sea on its "No Way" posters against refugees
([report](https://www.ibtimes.co.uk/australia-controversial-no-way-anti-immigration-advert-sparks-outrage-1470023)). Those are pictures with words, not signs; an empty
paper boat alone was found in none of them.

**The paper boat itself stands on the other side.** Large folded ones were set up before the European Parliament for refugees
([Brussels Times](https://www.brusselstimes.com/belgium/1575260/giant-paper-boats-arrive-outside-eu-parliament)), and Extinction Rebellion has folded them with letters
to a minister ([its toolkit](https://rebeltoolkit.extinctionrebellion.uk/books/design-ideas-for-actions/page/paper-boats)). It is no movement's fixed sign.

**A triangle over a trapezoid.** The flame of the MSI, the party that Mussolini's followers founded in Italy after the war, stands on a trapezoid, which is often
said to be his coffin ([report](https://engelsbergideas.com/?p=1744)). It is a flame in three colors on a closed block with letters in it; the boat's
trapezoid is wider at the top, theirs at the foot. Nothing else was found.

**Other boats, harmless.** The sign of the World Council of Churches is a boat with a cross for a mast
([its page](https://www.oikoumene.org/node/6265)); ours has no mast. A party of boatmen in Bihar, India, has a boat with a man and a sail
([Vikassheel Insaan Party](https://en.wikipedia.org/wiki/Vikassheel_Insaan_Party)). A sailing ship is an old prison tattoo in Russia.

**Searched and not found:** a boat or a ship as the sign of a violent group, a militia, a regime or a gang; a boat painted on doors or walls
to mark or threaten people; a paper boat in lists of hate symbols; a sign against children's safety with a boat; the far right's "Defend Europe" ship of 2017 with a boat for a sign.

**The builder's reading:** nothing found speaks against the folded boat as drawn. The Awami League's is the one to know about.

## What the mark touches in the game

Both pictures keep their canvas of 32 by 32, so no code needs to change for the first three places.

- `art/props/chalk_mark.svg` and `chalk_mark_touched.svg`, the two pictures, baked from `assets/atlases/membership.json`.
- `src/resistance/contact_point.gd` draws them on the alley's floor and fades them; its comment on `_draw_chalk()` says that they carry a circle
  and a cross.
- `src/player/hints/hint_pictures.gd` lays the untouched one in the thought bubble. Two comments there speak of today's ring: the one on
  `CHALK_MARGIN` ("keeps its outer curve and a pixel of margin"), and the one on `_chalk_mark()`, by which the mark is fitted by its
  drawing and not by its empty border. The boat leaves the room under it for the squiggle, so it has an empty border there and stands about 2 pixels
  high in the bubble.
- **"Crossed through".** Asked whether a mark she has read should vanish at once or stay, the player answered: "Stays crossed, until the day
  ends" (crisp-moose, statement 1; record M221). **What was asked for holds**: the touched mark stays where it is until the day ends. Her squiggle under the
  boat takes the place of the cross; today's picture has a small tick for it. The words are in `docs/NARRATIVE.md`, "Feedback", with the quote;
  in `src/resistance/resistance_director.gd`, two comments that quote it (the one on the mark she has read, and the one where the rest is freed) and two more that say
  "crossed through" (in `_start_the_day()`, and on what the director has in the world, `read_mark()`); and in `tests/test_resistance_placement_kinds.gd`, two comments with the quote and three
  messages. The quotes stay as they are, being the player's.
- `docs/GRAPHICS.md`, the row of the two pictures, and `docs/EVENTS.md`, the thought of the chalk mark, stay true. `docs/NARRATIVE.md` speaks of a mark on an
  alley's wall, where the game draws it on the floor, with today's mark as with the boat.
- "Hmm, what is that chalk mark?", "A chalk mark" and the rumor of chalk messages name no shape and stay.

## Why there is a new mark

Today's is a ring with an X. After hearing that it comes near a hate symbol, a plain upright cross in a ring, the player said: "let's not use
that then. okay so we need to come up with a new chalk mark as well? graffitis we can use multiple versions. the sprout, birds, and eye I
like." (inbox #2273)

## Tried and left

`left.png` shows these four.

- **F, the open hand: withdrawn, whatever it looks like.** The player's rule for the ring with the X holds for it: not a mark that stands for hate. A white
  hand print was the mark of death squads. *Mano Blanca*, the White Hand, killed opponents of the government in Guatemala from 1966
  ([history](https://en.wikipedia.org/wiki/Mano_Blanca)), and in El Salvador the print was left on the doors of the people they had killed
  ([photograph by Susan Meiselas, 1980](https://www.icp.org/browse/archive/objects/mano-blanca-signature-of-the-death-squads-left-on-the-door-of-a-slain-peasant)).
  In the game a raised palm is also what the guards at checkpoints and roadblocks, the guardsmen and the man from the unmarked van show before
  they come for her: stop, and not touch me.
- **G, the envelope: not taken**, though "funny". It says most plainly that somebody left a message, and is the least secret. The envelope has been the sign of a small party in West Bengal, India.
- **H, the stroller: not taken.** It repeats the real one beside it, and looks close to a web shop's cart.
- **J, the door ajar: not taken.** On the ground it can be taken for a hatch, and the game has real doors that tasks lead to.

Left earlier, without a picture:

- **Two shoe prints side by side**: a sole and a heel make a figure eight, and two of them are 88, a number that neo-Nazis use as a code. A baby's bare
  feet are the sign of the movement against abortion.
- **A hopscotch**: one square, two, one is a cross. **A snail**: the emblem of Slow Food, and a sign of the Zapatistas.
- **A bow**: near the sprout and near a campaign's ribbon. **A kite**: a party's sign in India and in Pakistan. **A fish**: the sign of Christians, and
  chalked for just this purpose.
- **A cat**: in the game a cat is something to keep away from. **A house**: an arrow pointing up.
- For the boat: a hull with a deep fold, which made a crown.

## Not tried

- The boat in smoke or under other things that lie on the floor, and on a phone's screen.
- The baked atlas page: the captures draw the pictures from `art/props/`.
