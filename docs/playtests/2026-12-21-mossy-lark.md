# Playtest mossy-lark — The route rig's walk stays, no arrow on the crosswalk thought, the intro's timing and its camera's speed, the wrong-way thought on a valid path, old saves break once

2026-12-21. Five notes captured into the inbox by the orchestrating session, as inbox #2491, #2492, #2493, #2494 and #2496: the first two are the player's answers on the Nappy board to two questions, each question quoted in its context block before the answer; #2493 and #2494 were said in the session chat, unprompted, and #2493 has a further word said after the assistant's answer about the queued entry, quoted in the context before it; #2496 was said in the session chat in answer to the assistant's report on the switch to the new street sizes, quoted in its context. The quote blocks are the player's words; everything else is the assistant's, marked as such.

## #2491

1. **Context** (the assistant's):

   The player's answer on the Nappy board (Main tab), on the question writing-tests-route-rig-walk, which read:

   - Question: the route rig walks a stand-in player along a day's route and checks her position every 10th tick against a recorded list. What should replace that recorded walk, if anything?
   - Context: in ten re-recordings, eight were for changes outside the rig: an event placed elsewhere, a density change. The audit proposed running the walk twice and comparing. But two runs only show the rig is repeatable, and this recording is the one suite that notices any change in where events are placed. The new rules in the test-writing skill leave this case open for you.
   - What each costs:
     - Keep the recording: it keeps noticing placement changes, at the cost of a re-recording whenever placement changes on purpose.
     - Two runs compared, plus the one thing the walk is for (she arrives): fewer re-recordings, and nothing notices a placement change.
     - A smaller recording (fewer walks, fewer ticks): fewer lines to re-record each time, and it still notices most placement changes; a change that shows only in the walks or ticks dropped goes unseen.
   - My pick: keep the recording until another suite notices placement changes, since it's the audit's only net there.

2. **The note.**

   > not sure tbh, maybe make it optional and only run it now and then? but then it’s going to get forgotten and get never run. I guess your suggestion is the best compromise here

3. **Read as:** (the assistant's interpretation, not the player's words)

   Settled on the pick: the route rig's recorded walk stays as it is, re-recorded when placement changes on purpose, until another suite notices placement changes. An optional walk run now and then is rejected by the player's own reasoning (it would be forgotten and never run). Nothing to build; the test-writing skill's open case is closed with this outcome.

## #2492

1. **Context** (the assistant's):

   The player's answer on the Nappy board (Main tab), on the question crosswalk-arrow, which read:

   - Question: should her thought “I shouldn’t walk in the road. I’ll use the crosswalk.” show a blue arrow toward the nearest crosswalk? (built on my pick, which changes nothing)
   - Context: you asked for an arrow “whenever the player has a thought about going a certain (defined) way” (inbox #2393 in jolly-otter). This is the one thought where I can’t tell whether you mean it too.
     - When it shows: she steps onto the road where there is no crosswalk. The cloud shows the stroller on a crosswalk, and no arrow.
     - For an arrow: the crosswalk is a place to go to, so your rule can be read to include it.
     - Against: the nearest crosswalk is on the screen from nearly every spot on a road (99.4% of them). And the way there is two moves, off the road and then along the sidewalk. One arrow can only point along the road, which her words say she shouldn’t walk in.
     - My pick: no arrow. It can be added later without changing anything else.

2. **The note.**

   > no arrow -- it should be obvious

3. **Read as:** (the assistant's interpretation, not the player's words)

   Settled: her thought about using the crosswalk shows no blue arrow; the cloud alone says it, since the way to a crosswalk should be obvious. Nothing to build; it is how the game already is.

## #2493

1. **Context** (the assistant's):

   Said in the session chat, unprompted. The intro is the opening shot (src/day/opening_shot.gd): after the fade-in the camera rests on the park (REST_SECONDS 1.0, counted from the shot's start) and travels back to her (TRAVEL_SECONDS 5.0). The same request is already queued as the entry pebbly-newt, "the intro rests, then moves the camera slower" (inbox #2355 in woolly-elk), band next, after sandy-penguin (the city at people's scale), proposing a rest of 2 s after the fade ends and a travel of 7 s.

2. **The note.**

   > the intro sequence timing is still off. is that work item queued? (rest longer on the park, move the camera more slowly)

3. **Read as:** (the assistant's interpretation, not the player's words)

   A repeat of pebbly-newt's request, which is queued and not yet built: it waits behind sandy-penguin because the filer read "tutorial updates come after city scale" (inbox #2356 in woolly-elk) as covering the intro, a reading open to the player's overturn. Filed as a word on pebbly-newt (the player still finds the timing off), not as new work.

4. **Context** (the assistant's):

   Said in the session chat, quoting my answer about the queued entry pebbly-newt, which read: "today the camera rests on the park for 1 second and takes 5 seconds to travel back to her. The pick is a 2-second rest after the fade-in ends, then a 7-second travel."

5. **The player's words.**

   > the travel time shouldn't be fixed -- the speed should be

6. **Read as:** (the assistant's interpretation, not the player's words)

   The opening shot's travel from the park back to her moves at a fixed speed (pixels per second), so a park further away takes longer and a near one less, rather than every travel taking TRAVEL_SECONDS. The speed is slower than today's (the player's "move the camera a little bit slower", inbox #2355 in woolly-elk); its value is the builder's pick, measured over day 1's park distances, open to the player's overturn. The rest after the fade-in stays a time. This replaces pebbly-newt's proposed 7-second travel.

## #2494

1. **Context** (the assistant's):

   Said in the session chat, unprompted. The message is the wrong-way bubble of day 1 (src/player/hints/back_to_route_watcher.gd): before she has reached the park, when she stands off the route shown at the start for 0.6 s, or walks it backwards six steps or more, a thought goes up with the park tree and a U-turn arrow, reading "This doesn't look right. I'll try a different way." (Texts.THOUGHT_WRONG_WAY; with no arrow, "I should find a park.").

2. **The note.**

   > the "this doesn't look right" message comes up on valid paths. on valid paths (during the tutorial) the message should be a bit different. doesn't look right implies that it's wrong to go that way but really in this case it's just not going the way that was shown at the beginning

3. **Read as:** (the assistant's interpretation, not the player's words)

   On day 1, where the way she has taken still leads to the park (a valid path), the bubble's words say that she has left the way shown at the start, not that the way is wrong. For example: "This isn't the way I planned. I'll go back to it." The exact words are the builder's pick, open to the player's overturn; the picture (the park tree, the U-turn arrow) and when the bubble goes up stay as they are. Whether any day-1 way is not valid, which would keep today's words, is for the builder to measure. Band now (a note from playing), built after the new streets.

## #2496

1. **Context** (the assistant's):

   Said in the session chat, answering my report on the switch to the player's street sizes (golden-pelican step G, being built), which said: "the save format, so old saves break once" and earlier "old saves break once, as the plan says". Step G raises the save version to 4; a save from before it no longer loads.

2. **The note.**

   > so old saves break once -- that is fine -- no need to keep outdated playthroughs around

3. **Read as:** (the assistant's interpretation, not the player's words)

   The player confirms golden-pelican's plan: the save version 4 drops older saves, with no migration and nothing kept of an older playthrough. The same holds for a later change of the save format that a layout change forces: an outdated save is let go rather than converted. Recorded in step G's record when it merges.

4. **The player's words.**

   > we don't have a release planned anyway for now -- I'm testing via rc

5. **Read as:** (the assistant's interpretation, not the player's words)

   Said right after the words above, on the same topic. No release is planned for now; the player plays main's build on the candidate page (/rc/). So the save break reaches the player there first, at the merge of step G, and no released player's save is at stake.

6. **The player's words.**

   > have the save files / objects versioned so you can just drop outdated ones

7. **Read as:** (the assistant's interpretation, not the player's words)

   Already how saves work, checked in src/autoload/game_save.gd: the one save file (save.json, and save-rc.json on the candidate page) carries `format_version` (FORMAT_VERSION, 3 today), which is raised only when the saved run's shape or the city a seed builds changes; a file with any other version is dropped for a fresh title screen, never converted, and the next save writes over it. The game stores nothing else a version could go stale in (no settings file; the logs are not read back). Step G raises it to 4, so the player's request needs nothing new: no migration is written, now or for a later change.
