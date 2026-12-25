# The fence round works that shuts a street

**Part of step 4 of the order, what shuts a whole street.**

**What the player gets:** the fence round works that shuts a street is rendered from a model.

**Modelled, and putting it into the game is what is left.** It does not wait for the player's yes (inbox #2785 in velvet-sparrow): it goes in as built, on the pick, and what is not answered stays a question on the page (#2231). The model, its scripts and its pictures are in `docs/evidence/curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24/`; no family of `tools/render-models.sh` makes pictures of it for the game yet.

**Planned in** the plan of the entry sandy-penguin (section 3.8), and built there.

## For putting it into the game

The fence stands from wall to wall on a pedestrian street alone, as the seal row `works_fence`. Read off the pictures, in pixels along the street, where a body across the street is 48 today: **93 deep on a street running up and 144 across**.

**The form to take.** `BodySpec.filling_a_street(&"works_fence", ...)` with a row in `StreetLoop`, so that the body, moving off doors and alleys, the trees and the footprints come from what the burst water main already does (`loops_as()` in `seal_planner`, `body_stance`, `event_plan`, `event_footprints` and `street_spread`). It needs a street's picture made of parts that stand still, which is the form pull request #2840 gives `StreetLoop` (the water main as a pipe: `Part`s, still or moving, each with a `StreetFilling.Piece` and its own foot, drawn by `StreetLoopLook`), so it is built once that is in main. A loop has no shadow today and the fence has one a street, so the shadow becomes something a loop may have.

**The pictures** are `pictures/works_fence_{up,across}{,_shadow}.png` in the evidence folder, with the numbers of `things.json` (the middle of the street on each canvas, and the ground covered):

| Street | Middle on the picture | Middle on the shadow | Ground along the street | Pieces |
|---|---|---|---|---|
| running up | (144, 81) | (170, 49) | 93 | one, its foot 24 px below the middle of the street |
| running across | (75, 160) | (96, 121) | 144 | several, below |

Only the paved form is ever asked for. It needs a page `works_fence`: held for the whole run (`main.RESIDENT_GROUPS`, and `EventPictures.VEHICLE_PAGES`), or, where only the day's seals draw it, read as the day is built, inside the loading window `main._start()` opens.

**On a street running across it goes away from her, so it is in pieces** (in lines and columns of its canvas): the mesh and its feet in columns 0 to 24 and 126 to 150, a piece a post, the feet at lines 47, 104, 163, 222 and 279 (`StreetFilling.one_under_the_other()`); the two signs whole, in columns 19 to 47 and 103 to 131, lines 67 to 139, their foot at line 138, taken out of the mesh's columns; and the ground with what lies on it, one piece sorted at the far end (119 px above the middle of the street). Her stroller reaches 24 px over the edge. `test_street_filling.gd` has the checks to copy.

**What goes out**: `art/events/works_fence{,_vertical}.svg`, to the archive of rejected graphics, with their lines in `spread_look`, `event_looks`, `event_pictures` (`wide_scene_texture`) and `assets/atlases/membership.json`. The tests that name the row are `test_seals`, `test_draw_layers`, `test_events_catalogue` and `test_shapes`, with the probe `works_fence_seal_pictures.gd`. Its badge and thought picture is a small one of its own. It has no crew and makes no noise.

**What to count.** `test_observers`' recorded log may move where the seal stands, and each line that does is explained. A body longer than 48 px may find no room on a pedestrian street: count how often the seal stands before and after.

## What the player said of it

- *Playtest 13:* "I see random gray barriers placed half on the street and half on the sidewalk — no clue what they are supposed to be but they raise excitement for some reason?" (PLAYTEST-13 3). The noise is met on main. It holds for the model that one sees what the fence is there for.
- 2026-09-02 and 03, of barriers in the street: "they're always horizontal even when they should be vertical. and they're all placed with an offset that makes them clip into other things" (PLAYTEST-19 1), "barriers are still placed in odd ways that leave gaps and overlap with other things." (PLAYTEST-22 1). Met on main; the fence at its size leaves no gap and stands in nothing.
- 2026-09-26, of the fence round a park: "the vertical segments look like rotated sideways sections right now." · "the corners don't have a pole that connects the orthogonal pieces together" · "it doesn't read as a fence right now" (amber-otter). It holds here: on a street running up the fence is seen from its own side, and its corners have posts.
- 2026-12-23: "road construction can be randomly with and without crew" (inbox #2736 in amber-marten), said of the dug-up sidewalk. Whether works behind a fence have a crew at some sites is not said.
- 2026-12-24, of the model, which the page calls "the fence round new paving": "looks good" (inbox #2800 in brisk-alpaca). The model is approved.
- 2026-12-25, of the fence as the running game draws it: "what is the barrier in the lst picture? is that a new one? it looks like an old one" (inbox #2847 in gentle-sparrow; [the picture](../../evidence/gentle-sparrow-four-screenshots-2026-12-25/works-fence.webp)). A question, answered in the chat: it is the works fence, still the old drawing. **Open** until the model is in the game.

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](README.md): every model, whatever stands on a sidewalk, what shuts a whole street.
