# breezy-hawk — Follow the neighbor to the power station and answer two picks · 2026-12-01

**What to do.** Play a morning before day 10 and follow the neighbor, who comes out of her building
beside her:

- `tools/run.sh --seed 4242 --day 5`, then walk after him instead of toward the task.
- `--day 9` shows a way that may cross a region's checkpoint door: he queues in the line at the hut
  behind the walkers, is let in one at a time and comes out the far side.

He walks the walkers' way to the power station's front door, keeping to sidewalks and crossings, and
steps into the doorway and is gone there; he is never taken off the street on the way.

**Where to look.** Whether the walk reads as someone going to work: which streets he takes, whether
he stays off the carriageway except where a street has no crossing, how long he takes (about 64 s
in one city, about 96 s in another, at half her pace, so she overtakes him), and the step into the
doorway: whether it reads as going in and not as a blink. Whether a closure or a body in his way has
him turn round it rather than stop.

**The questions a run answers.** Three picks were made for the player and are open to overturn:

1. *Should there always be a path to the power plant, so he can follow it without disruption?*
   - **The pick: no guarantee.** Closures stay as they are; where ground shuts on his way he finds
     another, and where none reaches the door he walks as far as the way reaches and leaves as a route
     that ran out leaves.
   - **What a guarantee would be:** the station's door added to the closure planner's reach checks
     every morning, as the last night's narrow target already is.
   - **What it costs:** closures and bodies refused on days 1 to 9 for the sake of a figure who is
     scenery.
   - **What living without it looks like, measured:** in the six cities probed he reached the door in
     five. In one (seed 12, day 3) no way reaches it, and he walks as far as the ground goes and leaves
     short of it. Where a body stands on one of the door's two tiles he still reaches the other.
   - **I would pick no guarantee**, since the one city in six is a figure walking out of the world a
     few tiles short, which no route decision of hers depends on, and a guarantee would constrain
     every closure on nine days.
2. *What happens on the day he goes home?*
   - **Today:** on day 10 he starts on a sidewalk about 55 s of his walk from her door, chosen off her
     screen, with nothing to do with the route he walked on days 1 to 9.
   - **The alternative:** he walks home from the station's door along his morning way, so a player who
     has watched him go to work knows where to look for him.
   - **What that costs:** the station is 64 s to 96 s of his walk from her door in the cities
     measured, so the task's distance and its deadline would vary by city instead of being the fixed
     55 s, and the start would no longer be chosen off her screen.
   - **I would pick today's:** the task's fixed distance is what its deadline was tuned on, and the
     morning route teaches the player where he goes, not where he comes from.
3. *Does a guard at an alley door hold him?*
   - **The pick: never.** He queues at a checkpoint hut only where a walker would (a hut in a corridor
     across his line), and walkers never walk alleys, so an alley door's guards at the alley mouths
     hold nobody walking past on the street. In the one probed city where his way goes through an alley
     door itself (seed 12) the guard does not hold him either.
   - **The alternative:** the alley guard holds him when his way goes through its door.
   - **What that costs:** a rule for a figure that walks where no walker does, and a hold hiding him
     where she sees it only by being in the alley.
   - **I would pick never**, as walkers, so that one question answers both.
