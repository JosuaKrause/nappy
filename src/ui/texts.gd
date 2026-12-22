class_name Texts
extends RefCounted
## Every text the game puts on screen, in one place: read down this file to read the game's
## words, change one here and nothing else has to be found. The callers read `Texts.<NAME>`; none
## of them holds a sentence of its own.
##
## **What is in here** is every player-facing string: the title and the pause screen, the help
## lines (a button's symbol is one of this file's tokens, `PAUSE_TOKEN` and `RUN_TOKEN`), the
## HUD's lines, the day briefs, the loss and summary lines, the endings and the finale's body,
## the chalk marks and the task line, and the escape's section lines. A text with a value in it
## (a day number, a clock reading) is a format string here (`%d`, `%s`), filled where it is shown.
##
## **What is not** is a developer readout (the dev overlay, the debug HUD lines, a `?debug=1`
## panel) and a line written to a log or an error message: nobody plays those, so they stay at
## the code that writes them. `tests/test_texts_catalogue.gd` fails on a sentence in a quoted
## string anywhere else under `src/`, and holds the one allow-list of those readouts and logs.
##
## **Names are content, never identifiers** (CLAUDE.md): the mother's and the baby's names, if a
## text ever carries them, appear only inside a string here, never in a constant's name.
##
## Prose is written with one space between sentences and no `\n` of its own, except where a text
## is deliberately two lines: `SentenceLines` breaks a multi-sentence text onto the lines its label
## needs.

# --------------------------------------------------------------------- title ---
# Shown by `TitleScreen`: the name, the one-line premise, the walking lesson, the three control
# buttons' captions, the prompt under them and the Hard Mode checkbox.

const TITLE_NAME := "Nappy"
const TITLE_PREMISE := "Fourteen days. One pram. Get her to sleep and get her home."
## One body for every device, the same collapse `WALKING_LESSON_PAUSE` makes (see its doc).
## *(2026-09-06, the player: "in fact I said to remove the keyboard inputs altogether but I'm
## willing to compromise on letting them stay silently".)* The keyboard still walks and runs;
## nothing on screen names a key for it.
##
## **Says two things and nothing else.** *(2026-09-07: "the movement tutorial should just say 'Tap
## to walk' and 'Double tap to run'. no mention of tapping her or 'that way'.")* The struck clauses
## named a stop she can still ask for — a press in the joystick's dead zone, or a mouse
## click on her — the same way nothing here has ever named a key: stopping still works, and the
## game simply stops teaching it, exactly as `HUD._teach_the_day()`'s own day-1 line already reads.
const TITLE_BODY := "Tap to walk, double tap to run.\n" \
		+ "Walk to calm ground and stay moving; standing still settles nothing."
const TITLE_CAPTION_JOYSTICK := "On-screen Controls"
const TITLE_CAPTION_TAP := "Tap to Go"
const TITLE_HINT_BEGIN := "press a button to begin"
const TITLE_HINT_AGAIN := "press a button to walk again"
const TITLE_HARD_MODE := "Hard Mode"
## The name of the mode on a title whose mode is already decided, in the place the Hard Mode
## checkbox would stand. *(inbox #784 in minty-lemur, the player: "the title screen should show the mode name
## (Normal / Hard Mode) if the decision is already made (eg loading a save)".)*
const TITLE_MODE_NORMAL := "Normal"
const TITLE_MODE_HARD := TITLE_HARD_MODE
## The mark in the lower right of the two joystick buttons, which tells them apart.
const TITLE_LETTER_LEFT := "L"
const TITLE_LETTER_RIGHT := "R"

# --------------------------------------------------------------------- pause ---
# Shown by `PauseScreen`: where the run stands, the line that names the screen, the walking
# lesson, and the two buttons' captions (the day summary's buttons carry the same two).

const PAUSE_TITLE := "Stopped on the pavement."
## The day of the run (`SUMMARY_DAY`) and the nerves left (`SUMMARY_NERVES`) on one line, each worded
## by `SummaryModel` as the day summary words it.
const PAUSE_STANDING := "%s     ·     %s"
## One body for every device. *(2026-09-06, the player: "in fact I said to remove the keyboard
## inputs altogether but I'm willing to compromise on letting them stay silently".)* The keyboard
## still walks, runs, pauses and restarts — nothing here stops reading `KEY_R`/`KEY_Q` or the
## `move_*`/`run`/`pause` actions a key presses — but nothing on screen names a key any more, so
## the keyboard and touch bodies collapse to the one shape that was always the touch body: naming
## the tap is naming a control every device actually has, since a mouse click reads as one too.
##
## **Says two things and nothing else.** *(2026-09-07: "the movement tutorial should just say 'Tap
## to walk' and 'Double tap to run'. no mention of tapping her or 'that way'.")* The struck clauses
## named a stop she can still ask for — a press in the joystick's dead zone, or a mouse
## click on her — the same way nothing here has ever named a key: stopping still works, and the
## game simply stops teaching it, exactly as `HUD._teach_the_day()`'s own day-1 line already reads.
##
## Plain prose, not a string with its own `\n`: `PauseScreen._refresh_body()` breaks it onto more than one line
## through `SentenceLines.break_for_help()`, the sentence-boundary rule every other screen's prose
## goes through in `break_for_label()`, with each `{run}` measured as two letters wide, so this reads
## exactly as it would in the source it was written in.
##
## **The run half names the run button in the joystick scheme only.** *(2026-10-04, the player, inbox
## #533: "joystick run should now say hold <run button> or double tap to run where it makes
## sense".)* The joystick scheme draws a run button from the first frame of play, so its line shows
## it — `{run}` (`RUN_TOKEN`, this file's) stands for the button's own symbol, which `HelpText`
## draws — and the tap scheme, which draws none, keeps "double tap to run". That is the one place the
## body varies, and it varies by the scheme the player chose, not by the device.
##
## `%s` is the run half, `RUN_TAP` or `RUN_JOYSTICK`.
const WALKING_LESSON_PAUSE := "Tap to walk, %s. " \
		+ "Walk to calm ground and stay moving; standing still settles nothing."
const BUTTON_CONTINUE := "continue"
const BUTTON_HOLD_TO_RESTART := "hold to restart"

# ----------------------------------------------------------------- the lessons ---
# Said by `HUD` on the day it teaches them, and by the pause screen's body.

## A help line carries these where a button's symbol goes; `HelpText` draws the picture there.
const PAUSE_TOKEN := "{pause}"
const RUN_TOKEN := "{run}"

## The run half of a lesson in the tap scheme, which draws no run button.
const RUN_TAP := "double tap to run"
## In the joystick scheme, whose run button is drawn: `{run}` is that button's symbol.
const RUN_JOYSTICK := "hold " + RUN_TOKEN + " or double tap to run"
## `%s` is the run half, `RUN_TAP` or `RUN_JOYSTICK`.
const WALKING_LESSON := "Tap to walk, %s"
## `%s` is the pause button's symbol, `{pause}`.
const PAUSE_LESSON := "Press %s to pause"
## Said over the whole city when the loudspeakers stop.
const CITY_WENT_QUIET := "The loudspeakers cut out mid-sentence."

# --------------------------------------------------------------- her thought ---
# Said by `HUD` while the thought bubble over her stands, one line per hint (`HintWords` says which), in her
# voice: first person singular, to herself, never a word to the baby or to a listener (inbox #2079 in
# dappled-otter), naming what a thing does in plain words and never its timing (inbox #2080 in dappled-otter).
# The cloud holds none of it. Open to the player's overturn.

## Turn back at a barrier: with an arrow (a true way back), and without one.
const THOUGHT_BLOCKED_GO_BACK := "The way is blocked. I'd better turn back."
const THOUGHT_BLOCKED := "I can't get through here."
## The wrong way on day 1, with the arrow up: she cannot know where the park is, so the line says only that this
## is not right and that she will try a different way. Once the arrow is off, the next line says what she is after,
## a park and not the park (she may not have seen one), and no longer opens with "Wrong way.", which she cannot
## know either.
const THOUGHT_WRONG_WAY := "This doesn't look right. I'll try a different way."
const THOUGHT_WRONG_WAY_NO_ARROW := "I should find a park."
const THOUGHT_USE_CROSSWALK := "I shouldn't walk in the road. I'll use the crosswalk."
const THOUGHT_CROSS_STREET := "The sidewalk is blocked. I should cross the street."
const THOUGHT_PARK := "I should take her to a park. She'll sleep there."
const THOUGHT_CHALK_MARK := "Hmm, what is that chalk mark?"
## The thought of a district door she may walk through, by what she calls it (`WalkThroughHutWatcher`): a checkpoint
## hut has a hut to walk through; an alley's post is a guard alone, who lets her pass.
const THOUGHT_GUARD_HUT := "I can walk through the guard hut."
const THOUGHT_GUARD_POST := "The guard will let me through."

## **What she calls each thing she can see, and the sound it makes**, by the key its row declares
## (`ThoughtSpec.called()`): the name as it stands in a sentence, lower case, and for a thing that is
## loud the sound as a verb phrase that agrees with the name ("is barking", "are shouting"). A quiet thing has
## no sound. `HintWords` builds a thing's line from its case's sentence below and these two.
const THING_NAMES := {
	&"yeller": "that guy",
	&"dog": "that dog",
	&"loose_dog": "that loose dog",
	&"cafe": "those diners",
	&"musician": "that musician",
	&"kids": "those kids",
	&"chase": "that robber",
	&"market_stall": "that seller",
	&"leaf_blower": "that leaf blower",
	&"pigeons": "those pigeons",
	&"ice_cream_van": "that ice cream van",
	&"food_cart": "that food cart",
	&"loudspeaker": "that loudspeaker",
	&"raid_van": "that police van",
	&"convoy": "that army convoy",
	&"protest": "that crowd",
	&"crash": "those cars",
	&"steam": "that steam pipe",
	&"delivery_van": "that delivery van",
	&"roadworks": "those roadworks",
	&"repair_van": "that repair van",
	&"dumpster": "that dumpster",
	&"scaffolding": "that scaffolding",
	&"moving_van": "that moving van",
	&"burnt_car": "that burnt-out car",
}
const THING_SOUNDS := {
	&"yeller": "is yelling",
	&"dog": "is barking",
	&"loose_dog": "is barking",
	&"cafe": "are chattering",
	&"musician": "is playing loud",
	&"kids": "are shouting",
	&"chase": "is shouting",
	&"market_stall": "is calling out",
	&"leaf_blower": "is roaring",
	&"pigeons": "are flapping",
	&"ice_cream_van": "is jingling",
	&"food_cart": "is sizzling",
	&"loudspeaker": "is blaring",
	&"raid_van": "is wailing",
	&"convoy": "is rumbling",
	&"protest": "is chanting",
	&"crash": "are honking",
	&"steam": "is hissing",
}

## What she thinks of a thing, by the case it is sorted into (`SeenCase`); the first `%s` is its name and
## the second the sound it makes. Loud, with the far sidewalk free of it (cross); loud and none of that (keep
## away); and loud on the street her way turns off before (not that way). Each fits the HUD's one line.
const THOUGHT_CROSS := "%s %s. I'll cross the street."
const THOUGHT_KEEP_AWAY := "%s %s. I'd better keep away."
const THOUGHT_NOT_THAT_WAY := "%s %s. I'm not going that way."
## A harmless thing, by its case: loud but not on her side of the street, loud and in the way of nothing, and quiet
## (whose one `%s` is the name alone).
const THOUGHT_FINE_FAR := "%s %s, but not on my side."
const THOUGHT_FINE_ROOM := "%s %s, but I can get by."
const THOUGHT_FINE_QUIET := "I can get past %s on this side."

# ------------------------------------------------------------------------ HUD ---
# The two meter bars' labels and the task line.

const METER_SLEEPINESS := "SLEEPINESS"
const METER_EXCITEMENT := "EXCITEMENT"
## The task line: `%s` is the step's header, lowercased.
const TASK_LINE := "out there: %s"
## The word an arrow shows once its target is on screen (the return-home arrow, the task arrow),
## and its distance readout while the target is off screen (`%d` metres), shared with the
## screen-edge badge.
const ARROW_HOME := "home"
const ARROW_TASK := "task"
const DISTANCE_METRES := "%d m"

# ------------------------------------------------------------------ day briefs ---
# Shown by `DaySummary` on the screen between two days, under the day and the nerves.

## One or two plain sentences a morning, in American English, under `docs/NARRATIVE.md`'s tone
## rules — nobody explains the politics, the danger is noise, nothing triumphant. Each names the
## thing that day introduces, so this is also where a new obstacle is first heard of; a line is
## not tied to its own day's resistance task or once-only happening, so one that would give a
## task away says something else that is true that morning instead. Looked up by the calendar day
## alone — `SummaryModel.brief_for()` (a resumed run's own gate) and `day_over()` (the ordinary
## transition) both read the run's day — never by what an attempt touched, so a lost day's own
## line reads exactly as it did this morning.
##
## Written as plain prose, one space between sentences and no `\n` of its own: `SentenceLines
## .break_for_label()` breaks a multi-sentence entry onto more than one line only where `_brief`'s
## own width needs it to, at whichever sentence end splits it most evenly.
const DAY_BRIEF := {
	1: "She won't settle indoors. It is quiet in the park. Walk until she sleeps, then bring "
			+ "her home.",
	2: "There are bicycles on the sidewalk again.",
	3: "The streets smell of smoke today.",
	4: "It feels like there are more police around now.",
	5: "They put up masts at the intersections overnight.",
	6: "A curfew was announced today. There is not as much time. There are rumors of chalk "
			+ "messages in alleys.",
	7: "There are more posters than yesterday. The same face is on most of them.",
	8: "A van took someone from the next street before dawn.",
	9: "They have closed the districts off from each other. There are gatehouses at the crossings.",
	10: "The stores on the square are boarded up.",
	11: "A door down the hall was sealed in the night. The name is still on the bell.",
	12: "They are fencing off the parks.",
	13: "There are army trucks on the main road.",
	14: "The last night.",
}

# ------------------------------------------------------- day and run summaries ---
# `DaySummary`'s lines about the day that just ended, and the nerves.

## `%d` the day, `%d` the run's length in days.
const SUMMARY_DAY := "Day %d of %d"
## `%s` the nerves as stars, by `nerve_stars()`: never a digit or a word for the count.
const SUMMARY_NERVES := "Nerves left: %s"
## A lost day that is tried again; `%d` is the day.
const SUMMARY_TRY_AGAIN := "You try day %d again."
## A normal run's last nerve, sent back to its checkpoint; `%d` is that day.
const SUMMARY_BACK_TO_CHECKPOINT := "Your nerves gave out. Back to day %d."
## When the day ended, `%s` the clock as `m:ss`. A won day.
const SUMMARY_FELL_ASLEEP := "She fell asleep after %s."
## A lost day whose reason is one sentence: `%s` the reason, `%s` the clock.
const SUMMARY_REASON_AFTER := "%s after %s."
## A lost day whose reason is more than one sentence: the first, the clock, the rest.
const SUMMARY_REASON_AFTER_REST := "%s after %s.%s"
## Any other reason, whole, with the clock a sentence of its own after it.
const SUMMARY_REASON_THEN_CLOCK := "%s After %s."
## The resistance tally once the work is done enough.
const SUMMARY_TALLY_DONE := "You have done enough. There is one more night."
## `%d` errands run, `%d` the goal.
const SUMMARY_TALLY := "Errands run: %d of %d"
## Appended to the tally: one contact lost, and `%d` of them when there are more.
const SUMMARY_TALLY_LOST_ONE := "   (1 contact lost)"
const SUMMARY_TALLY_LOST := "   (%d contacts lost)"

## What a day's loss says. The key is the id of what ended the day (an event's id, or a
## `ParkCordon` cause); `DAY_LOST_DEFAULT` answers one that has no line of its own.
const DAY_LOST_DUSK := "Dusk. I'm still out here."
const DAY_LOST_CRYING := "She started crying. I can't settle her now."
const DAY_LOST_DEFAULT := "It went wrong."
## **What wore the baby down, for a crying day no one thing caused**, by the group `LossCause` names it
## (`crowd`, `traffic`, `self`): one plain sentence after the first, so the reason says on its own
## what the picture, which has no one cause to frame, cannot. The wording is the builder's, open to
## the player's overturn. A crying day lost to one thing in the world (a catalogue row) keeps
## `DAY_LOST_CRYING`, whose cause the beat shows.
const CRYING_BY_GROUP := {
	"crowd": "She started crying. Too many people crowded around her.",
	"traffic": "She started crying. The traffic noise was too much for her.",
	"self": "She started crying. All the rushing around upset her.",
}

## What a crying day's reason says for the cause `LossCause` named: the group's own sentence, else the
## general one.
static func crying_reason(cause: String) -> String:
	return CRYING_BY_GROUP.get(cause, DAY_LOST_CRYING)
const HARD_FAIL_TEXT := {
	"abduction": "The van door opened. Nobody saw where I went.",
	# The unmarked van's own strike, driving down the street she stood in: a car's line with the van
	# named, never the van door's, which is its man's catch.
	"unmarked_van": "The van never slowed down. I was in the road.",
	"alley_robbery": "They were waiting in the alley.",
	# Day 13's task guard, the alley robber under a row of his own, and his line.
	"task_guard": "They were waiting in the alley.",
	# The same man, sent after her by a handed-over task rather than met in an alley, so the line
	# is the alley robber's with the alley taken out of it.
	"robber_giving_chase": "They were waiting for me.",
	# Day 13's task guard sent from out of her view: the robber a task sends, under a row of its
	# own, and his line.
	"task_guard_sent": "They were waiting for me.",
	# The van's own guard, sent after her the same way — but he is the door's own man rather than
	# the alley's, so his line follows `door_guard`'s tone (a detention, not a killing) with the
	# package named as the reason, the same "what is lost is named, never dwelt on" rule.
	"van_guard_giving_chase": "He caught me with the package. They took me in.",
	# The pursuer on foot a torn poster sends, or an investigating car lets out — the robber's line
	# in a uniform: who caught her, then what it means, plainly, with the poster left unnamed, since
	# the same man gets out of a car that never saw one torn.
	"policeman_giving_chase": "The policeman caught up with me. They took me in.",
	"guardsman_giving_chase": "The guard caught up with me. They took me in.",
	"firefight": "I walked into the middle of it.",
	# Not an event, and the only hard fail the player can walk into rather than be caught by.
	"car_strike": "It never slowed down. I was in the road.",
	# The patrol car strikes the way a car does (`VehicleTouch`), so its line is the car's with the car named.
	"police_patrol": "The patrol car never slowed down. I was in the road.",
	# The fire engine, driving to the fire down a street she stood in: a car's line with the engine named.
	"fire_truck": "The fire engine never slowed down. I was in the road.",
	# An army truck, a car's line with the truck named.
	"military_convoy": "The army truck never slowed down. I was in the road.",
	# Act I's two, and they are deliberately the most ordinary sentences in this table:
	# the danger act I was missing is not sinister, it is a street.
	"cyclist": "The bell, and then the bike. She is screaming.",
	"reversing_lorry": "It never saw me. Nobody was looking behind it.",
	# The escape's own catch, on the stairs rather than the street — the same figure as
	# `roadblock`'s guard (`EventCatalogue`, `masked_pursuer`'s own doc), and the same tone rule
	# the rest of this table already keeps: what is lost is named, never dwelt on.
	"masked_pursuer": "He caught me on the stairs.",
	# The roadblock's guard, who leaves his post when she is near enough and catches her in the
	# street, on a day and in the escape city alike: the same man as the stairs' (`EventCatalogue`,
	# `_roadblock_draft()`), caught on a street, so the line names his post and ends the way a
	# detention's does (`door_guard`): what happened, then what it means, never dwelt on. The
	# closing roadblock's guard is the same man at the same kind of post.
	"roadblock": "The roadblock's guard caught up with me. They took me in.",
	"closing_roadblock": "The roadblock's guard caught up with me. They took me in.",
	# The dog that charges at her, in act I's teaching day and every day after: it is the run
	# button's lesson, so the line says what answers it, once, in the ordinary voice of the cyclist's
	# and the lorry's.
	"charging_dog": "The dog was on me before I could run.",
	"charging_dog_tutorial": "The dog was on me before I could run.",
	# The door's own guard, after she walked under a raised boom rather than through a hut: a
	# detention, not a death — *"She gets detained/imprisoned or whatever in that case"* — said as
	# plainly as the rest of the table, with the reason in the first half and the baby left out of
	# it, since the regime never puts her in narrative danger directly (docs/NARRATIVE.md, the
	# tone rules).
	"door_guard": "I went under the barrier. They took me in.",
	# Day 12's park, cordoned off by the police with her still inside (`ParkCordon`): not a catch
	# but a place closed round her, said as plainly as the rest, with what it means left to the
	# reader.
	"park_cordon": "They taped the park shut with me inside.",
}

# ----------------------------------------------------------------- resumed day ---
# The day brief's note for a run opened from a save that said a day was under way.

## The day brief's own line for a resumed run whose save said a day was under way — handed to
## `DaySummary` by `main.gd`, which knows what opening the save cost.
const RESUMED_DAY_LOST := "Left before the day ended. That cost a nerve — it starts over from dawn."
## The same line when the nerve the load charged was a normal run's last, which sends it back to its
## checkpoint rather than the same dawn — `%d` is the checkpoint's day.
const RESUMED_LAST_NERVE := "Left before the day ended. That was the last nerve — back to day %d."

# --------------------------------------------------------------------- endings ---
# `SummaryModel.ending()`: a big heading, the title under it, and the body (then the run's
# length, and for the hard run's loss the day it ended on).

## The one line on the ending screen that is not writing.
##
## Every ending title in this file is a **sentence out of the fiction** — *"You stop going out."*,
## *"Silence."* — which is right for what they are and is exactly why they do not read as the end
## of anything on their own. A run that has finished has to say so before it says anything else.
##
## **It is not the same word for all three, and that is a decision rather than the request being
## trimmed.** The screen the complaint came off is the `BAD` one, where the nerves ran out, and
## `GAME OVER` is what that is. Stamping it over a run somebody *won* would be telling them they
## lost. `THE END` is the same size, the same weight and the same job on the other two.
const ENDING_HEADING := {
	GameEnums.Ending.BAD: "GAME OVER",
	GameEnums.Ending.NEUTRAL: "THE END",
	GameEnums.Ending.GOOD: "THE END",
}
const ENDING_HEADING_DEFAULT := "THE END"
const ENDING_TITLE := {
	GameEnums.Ending.BAD: "You stop going out.",
	GameEnums.Ending.NEUTRAL: "The city is quiet now.",
	GameEnums.Ending.GOOD: "Silence.",
}
const ENDING_TITLE_DEFAULT := "The end."
## Plain prose, one space between sentences: `DaySummary` breaks it onto more than one line
## through `SentenceLines.break_for_label()`, the same helper `Texts.DAY_BRIEF` and every other screen's
## prose goes through, rather than a `\n` typed into each entry.
const ENDING_BODY := {
	GameEnums.Ending.BAD:
		"There is nothing left in you for another walk. "
		+ "The city goes on without the two of you in it.",
	GameEnums.Ending.NEUTRAL:
		"She sleeps through most nights now. "
		+ "The streets you learned to avoid are empty of everything worth avoiding. "
		+ "Nobody is out.",
	GameEnums.Ending.GOOD:
		"The loudspeakers cut out mid-sentence. "
		+ "For the first time since the masts went up, you walk home in the quiet.",
}
## The bad ending's extra line; `%d` is the last day played.
const ENDING_DAY_REACHED := "\nYou made it to day %d."
## `%s` the body, `%s` the run's total length as a clock, `%s` `TIME_PLAYED_INACCURATE` or "",
## `%s` the last day's own length (`ENDING_LAST_DAY`) or "", `%s` the line above or "".
const ENDING_PLAYED := "%s\n\nTime played: %s%s%s%s"
## Under a run total that a reload in the middle of a day made short, on every screen that shows one.
const TIME_PLAYED_INACCURATE := "\nInaccurate: the game was reloaded mid-day"
## The last day's own clock, beside the total on a run's ending; `%s` is its clock.
const ENDING_LAST_DAY := "\nThe last day: %s"

# ---------------------------------------------------------------------- escape ---
# The escape's own last screen, and the line each section of it opens on.

const FINALE_HEADING := "THE END"
const FINALE_TITLE := "You are out."
## The bridge's body, which is also the one for an exit `FINALE_BODY` has no entry for.
const FINALE_BODY_DEFAULT := "The water is under you and the city is behind you. " \
		+ "She does not wake."
## The key is a `CityExit.Kind`.
## What is behind her, and it is the same sentence either way: she is out, nobody is following,
## and the city is still there. The two differ only in what she is standing on. Plain prose, one
## space between sentences: `DaySummary` breaks it through `SentenceLines.break_for_label()`,
## the same helper the rest of this file's prose goes through, rather than a `\n` of its own.
const FINALE_BODY := {
	CityExit.Kind.TUNNEL:
		"The mountain closes over the road behind you. "
		+ "She does not wake.",
	CityExit.Kind.BRIDGE: FINALE_BODY_DEFAULT,
}
## `%s` the body, `%s` the time the escape took as a clock, `%s` the whole run's time as a clock,
## `%s` `TIME_PLAYED_INACCURATE` or "".
const FINALE_OUT_IN := "%s\n\nOut in: %s\nTime played: %s%s"
const ESCAPE_BUILDING := "Escape the building"
const ESCAPE_CITY := "Escape the city"

# ------------------------------------------------------------- the chalk marks ---
# `ResistanceSteps`: for each task day, the chalk mark's own words said as it is touched (the
# `*_BRIEF`), the step's name (the `*_TITLE`), and the short form the task line says (the
# `*_HEADER`) — which names where to go rather than leaking what the task is.

const MARK_TITLE := "A chalk mark"
const MARK_TITLE_MORE := "Another mark"

const NOTE_TITLE := "A note for a stranger"
const NOTE_BRIEF := "Give it to the one who won't stop shouting."
const NOTE_HEADER := "the one who won't stop shouting"

const PACKAGE_TITLE := "The package"
const PACKAGE_BRIEF := "A van is waiting on the sidewalk. Don't come home empty-handed."
const PACKAGE_HEADER := "a van, waiting"

const BURNT_SHELL_TITLE := "The burnt shell"
const BURNT_SHELL_BRIEF := "Take what's in the stroller to the burnt building."
const BURNT_SHELL_HEADER := "the burnt building"

const CROSSING_TITLE := "The crossing"
const CROSSING_BRIEF := "Cross at this district door. See if they let you through."
const CROSSING_HEADER := "the district door"

const NEIGHBOR_TITLE := "Warn the neighbor"
const NEIGHBOR_BRIEF := "They come for your neighbor tonight. Get to them first."
const NEIGHBOR_HEADER := "your neighbor, on the way home"

const MAST_TITLE := "Silence a mast"
const MAST_BRIEF := "Silence the loudspeaker mast. The wire is at its foot."
const MAST_HEADER := "the loudspeaker mast"

const SWING_TITLE := "The swing"
const SWING_BRIEF := "Go to the swing. Get there before they close the gate."
const SWING_HEADER := "the park's own swing"

const ROADBLOCK_TITLE := "Into a roadblock's band"
const ROADBLOCK_BRIEF := "Walk up to the roadblock. See how close they let you come."
const ROADBLOCK_HEADER := "the roadblock"

const LAST_NIGHT_TITLE := "The last night"
const LAST_NIGHT_HEADER := "the power station's front door"

## The one place nerves become text on screen: a star per nerve, `-` for none, and never a digit.
## The HUD, the summary screens and the pause screen all read the count through it, so a digit or
## a word for the count cannot creep back into one more place that shows it.
static func nerve_stars(nerves: int) -> String:
	return "*".repeat(nerves) if nerves > 0 else "-"
