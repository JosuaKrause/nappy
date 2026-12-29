//! Every text the game puts on screen, in one place: read down this file to read the game's words, change one
//! here and nothing else has to be found. The callers read `Texts.<NAME>`; none of them holds a sentence of its
//! own.
//!
//! **What is in here** is every player-facing string: the title and the pause screen, the help lines (a
//! button's symbol is one of this file's tokens, `PAUSE_TOKEN` and `RUN_TOKEN`), the HUD's lines, the day
//! briefs, the loss and summary lines, the endings and the finale's body, the chalk marks and the task line,
//! and the escape's section lines. A text with a value in it (a day number, a clock reading) is a format string
//! here (`%d`, `%s`), filled where it is shown.
//!
//! **What is not** is a developer readout (the dev overlay, the debug HUD lines, a `?debug=1` panel) and a line
//! written to a log or an error message: nobody plays those, so they stay at the code that writes them.
//! `tests/test_texts_catalogue.gd` fails on a sentence in a quoted string anywhere else under `src/`, and holds
//! the one allow-list of those readouts and logs.
//!
//! **Names are content, never identifiers** (CLAUDE.md): the mother's and the baby's names, if a text ever
//! carries them, appear only inside a string here, never in a constant's name.
//!
//! Prose is written with one space between sentences and no `\n` of its own, except where a text is
//! deliberately two lines: `SentenceLines` breaks a multi-sentence text onto the lines its label needs.
//!
//! Replaces `src/ui/texts.gd`.

use base::{CityExit, Ending};

#[cfg(test)]
mod tests;

pub const TITLE_NAME: &str = "Nappy";

pub const TITLE_PREMISE: &str = "Fourteen days. One pram. Get her to sleep and get her home.";

/// One body for every device, the same collapse `WALKING_LESSON_PAUSE` makes (see its doc). *(2026-09-06, the
/// player: "in fact I said to remove the keyboard inputs altogether but I'm willing to compromise on letting
/// them stay silently".)* The keyboard still walks and runs; nothing on screen names a key for it.
///
/// **Says two things and nothing else.** *(2026-09-07: "the movement tutorial should just say 'Tap to walk' and
/// 'Double tap to run'. no mention of tapping her or 'that way'.")* The struck clauses named a stop she can
/// still ask for — a press in the joystick's dead zone, or a mouse click on her — the same way nothing here has
/// ever named a key: stopping still works, and the game simply stops teaching it, exactly as
/// `HUD._teach_the_day()`'s own day-1 line already reads.
pub const TITLE_BODY: &str = "Tap to walk, double tap to run.\n\
		Walk to calm ground and stay moving; standing still settles nothing.";

pub const TITLE_CAPTION_JOYSTICK: &str = "On-screen Controls";

pub const TITLE_CAPTION_TAP: &str = "Tap to Go";

pub const TITLE_HINT_BEGIN: &str = "press a button to begin";

pub const TITLE_HINT_AGAIN: &str = "press a button to walk again";

pub const TITLE_HARD_MODE: &str = "Hard Mode";

/// The name of the mode on a title whose mode is already decided, in the place the Hard Mode checkbox would
/// stand. *(inbox #784 in minty-lemur, the player: "the title screen should show the mode name (Normal / Hard
/// Mode) if the decision is already made (eg loading a save)".)*
pub const TITLE_MODE_NORMAL: &str = "Normal";

pub const TITLE_MODE_HARD: &str = TITLE_HARD_MODE;

/// The mark in the lower right of the two joystick buttons, which tells them apart.
pub const TITLE_LETTER_LEFT: &str = "L";

pub const TITLE_LETTER_RIGHT: &str = "R";

pub const PAUSE_TITLE: &str = "Stopped on the pavement.";

/// The day of the run (`SUMMARY_DAY`) and the nerves left (`SUMMARY_NERVES`) on one line, each worded by
/// `SummaryModel` as the day summary words it.
pub const PAUSE_STANDING: &str = "%s     ·     %s";

/// One body for every device. *(2026-09-06, the player: "in fact I said to remove the keyboard inputs
/// altogether but I'm willing to compromise on letting them stay silently".)* The keyboard still walks, runs,
/// pauses and restarts — nothing here stops reading `KEY_R`/`KEY_Q` or the `move_*`/`run`/`pause` actions a key
/// presses — but nothing on screen names a key any more, so the keyboard and touch bodies collapse to the one
/// shape that was always the touch body: naming the tap is naming a control every device actually has, since a
/// mouse click reads as one too.
///
/// **Says two things and nothing else.** *(2026-09-07: "the movement tutorial should just say 'Tap to walk' and
/// 'Double tap to run'. no mention of tapping her or 'that way'.")* The struck clauses named a stop she can
/// still ask for — a press in the joystick's dead zone, or a mouse click on her — the same way nothing here has
/// ever named a key: stopping still works, and the game simply stops teaching it, exactly as
/// `HUD._teach_the_day()`'s own day-1 line already reads.
///
/// Plain prose, not a string with its own `\n`: `PauseScreen::_refresh_body()` breaks it onto more than one
/// line through `SentenceLines::break_for_help()`, the sentence-boundary rule every other screen's prose goes
/// through in `break_for_label()`, with each `{run}` measured as two letters wide, so this reads exactly as it
/// would in the source it was written in.
///
/// **The run half names the run button in the joystick scheme only.** *(2026-10-04, the player, inbox #533:
/// "joystick run should now say hold <run button> or double tap to run where it makes sense".)* The joystick
/// scheme draws a run button from the first frame of play, so its line shows it — `{run}` (`RUN_TOKEN`, this
/// file's) stands for the button's own symbol, which `HelpText` draws — and the tap scheme, which draws none,
/// keeps "double tap to run". That is the one place the body varies, and it varies by the scheme the player
/// chose, not by the device.
///
/// `%s` is the run half, `RUN_TAP` or `RUN_JOYSTICK`.
pub const WALKING_LESSON_PAUSE: &str = "Tap to walk, %s. \
		Walk to calm ground and stay moving; standing still settles nothing.";

pub const BUTTON_CONTINUE: &str = "continue";

pub const BUTTON_HOLD_TO_RESTART: &str = "hold to restart";

/// A help line carries these where a button's symbol goes; `HelpText` draws the picture there.
pub const PAUSE_TOKEN: &str = "{pause}";

pub const RUN_TOKEN: &str = "{run}";

/// The run half of a lesson in the tap scheme, which draws no run button.
pub const RUN_TAP: &str = "double tap to run";

/// In the joystick scheme, whose run button is drawn: `{run}` is that button's symbol.
pub const RUN_JOYSTICK: &str = "hold {run} or double tap to run";

/// `%s` is the run half, `RUN_TAP` or `RUN_JOYSTICK`.
pub const WALKING_LESSON: &str = "Tap to walk, %s";

/// `%s` is the pause button's symbol, `{pause}`.
pub const PAUSE_LESSON: &str = "Press %s to pause";

/// Said over the whole city when the loudspeakers stop.
pub const CITY_WENT_QUIET: &str = "The loudspeakers cut out mid-sentence.";

/// Turn back at a barrier: with an arrow (a true way back), and without one.
pub const THOUGHT_BLOCKED_GO_BACK: &str = "The way is blocked. I'd better turn back.";

pub const THOUGHT_BLOCKED: &str = "I can't get through here.";

/// Off the way the opening shot showed, on day 1, with the arrow up: on a way that goes on, only that it is not
/// the way she planned; on a street that is shut, that this is not right and that she will try a different way.
/// Neither names a direction, since she cannot know where the park is. Once the arrow is off, the last line
/// says what she is after, a park and not the park (she may not have seen one).
pub const THOUGHT_OFF_THE_PLAN: &str = "This isn't the way I planned. I'll go back to it.";

pub const THOUGHT_WRONG_WAY: &str = "This doesn't look right. I'll try a different way.";

pub const THOUGHT_WRONG_WAY_NO_ARROW: &str = "I should find a park.";

pub const THOUGHT_USE_CROSSWALK: &str = "I shouldn't walk in the road. I'll use the crosswalk.";

pub const THOUGHT_CROSS_STREET: &str = "The sidewalk is blocked. I should cross the street.";

/// On day 1 where the route turns, with both sidewalks ahead of her blocked: the reason first, then what she
/// does.
pub const THOUGHT_TURN_HERE: &str = "Both sidewalks are blocked. I'll turn here.";

pub const THOUGHT_PARK: &str = "I should take her to a park. She'll sleep there.";

pub const THOUGHT_CHALK_MARK: &str = "Hmm, what is that chalk mark?";

/// The first time she sees the baby asleep (`HeadHomeWatcher`).
pub const THOUGHT_HEAD_HOME: &str = "She's asleep. I should head back home.";

/// The thought of a district door she may walk through (`WalkThroughHutWatcher`), a checkpoint hut.
pub const THOUGHT_GUARD_HUT: &str = "I can walk through the gatehouse.";

/// **What she calls each thing to avoid, and the sound it makes**, by the key its row declares
/// (`ThoughtSpec::called()`): the name as it stands in a sentence, lower case, and the sound as a verb phrase
/// that agrees with the name ("is barking", "are shouting"). `HintWords` builds a thing's line from its case's
/// sentence below and these two.
pub const THING_NAMES: &[(&str, &str)] = &[
    ("yeller", "that guy"),
    ("dog", "that dog"),
    ("quiet_dog", "that dog"),
    ("loose_dog", "that loose dog"),
    ("cafe", "those diners"),
    ("musician", "that musician"),
    ("kids", "those kids"),
    ("chase", "that robber"),
    ("market_stall", "that seller"),
    ("leaf_blower", "that leaf blower"),
    ("pigeons", "those pigeons"),
    ("ice_cream_van", "that ice cream van"),
    ("loudspeaker", "that loudspeaker"),
    ("raid_van", "that police van"),
    ("protest", "that crowd"),
    ("crash", "those cars"),
    ("steam", "that steam pipe"),
];

pub const THING_SOUNDS: &[(&str, &str)] = &[
    ("yeller", "is yelling"),
    ("dog", "is barking"),
    ("quiet_dog", "is about to bark"),
    ("loose_dog", "is barking"),
    ("cafe", "are chattering"),
    ("musician", "is playing loud"),
    ("kids", "are shouting"),
    ("chase", "is shouting"),
    ("market_stall", "is calling out"),
    ("leaf_blower", "is roaring"),
    ("pigeons", "are flapping"),
    ("ice_cream_van", "is jingling"),
    ("loudspeaker", "is blaring"),
    ("raid_van", "is wailing"),
    ("protest", "is chanting"),
    ("crash", "are honking"),
    ("steam", "is hissing"),
];

/// What she thinks of a thing, by the case it is sorted into (`SeenCase`); the first `%s` is its name and the
/// second the sound it makes. Loud, with the far sidewalk free of it (cross), and loud and none of that (keep
/// away). Each fits the HUD's one line.
pub const THOUGHT_CROSS: &str = "%s %s. I'll cross the street.";

pub const THOUGHT_KEEP_AWAY: &str = "%s %s. I'd better keep away.";

pub const METER_SLEEPINESS: &str = "SLEEPINESS";

pub const METER_EXCITEMENT: &str = "EXCITEMENT";

/// The task line: `%s` is the step's header, lowercased.
pub const TASK_LINE: &str = "out there: %s";

/// The word an arrow shows once its target is on screen (the return-home arrow, the task arrow), and its
/// distance readout while the target is off screen (`%d` metres), shared with the screen-edge badge.
pub const ARROW_HOME: &str = "home";

pub const ARROW_TASK: &str = "task";

pub const DISTANCE_METRES: &str = "%d m";

/// One or two plain sentences a morning, in American English, under `docs/NARRATIVE.md`'s tone rules — nobody
/// explains the politics, the danger is noise, nothing triumphant. Each names the thing that day introduces, so
/// this is also where a new obstacle is first heard of; a line is not tied to its own day's resistance task or
/// once-only happening, so one that would give a task away says something else that is true that morning
/// instead. Looked up by the calendar day alone — `SummaryModel::brief_for()` (a resumed run's own gate) and
/// `day_over()` (the ordinary transition) both read the run's day — never by what an attempt touched, so a lost
/// day's own line reads exactly as it did this morning.
///
/// Written as plain prose, one space between sentences and no `\n` of its own: `SentenceLines
/// .break_for_label()` breaks a multi-sentence entry onto more than one line only where `_brief`'s own width
/// needs it to, at whichever sentence end splits it most evenly.
pub const DAY_BRIEF: &[(i64, &str)] = &[
    (
        1,
        "She won't settle indoors. It is quiet in the park. Walk until she sleeps, then bring \
		her home.",
    ),
    (2, "There are bicycles on the sidewalk again."),
    (3, "The streets smell of smoke today."),
    (4, "It feels like there are more police around now."),
    (5, "They put up masts at the intersections overnight."),
    (
        6,
        "A curfew was announced today. There is not as much time. There are rumors of chalk \
		messages in alleys.",
    ),
    (
        7,
        "There are more posters than yesterday. The same face is on most of them.",
    ),
    (8, "A van took someone from the next street before dawn."),
    (
        9,
        "They have closed the districts off from each other. There are gatehouses at the crossings.",
    ),
    (10, "The stores on the square are boarded up."),
    (
        11,
        "A door down the hall was sealed in the night. The name is still on the bell.",
    ),
    (12, "They are fencing off the parks."),
    (13, "There are army trucks on the main road."),
    (14, "The last night."),
];

/// `%d` the day, `%d` the run's length in days.
pub const SUMMARY_DAY: &str = "Day %d of %d";

/// `%s` the nerves as stars, by `nerve_stars()`: never a digit or a word for the count.
pub const SUMMARY_NERVES: &str = "Nerves left: %s";

/// A lost day that is tried again; `%d` is the day.
pub const SUMMARY_TRY_AGAIN: &str = "You try day %d again.";

/// A normal run's last nerve, sent back to its checkpoint; `%d` is that day.
pub const SUMMARY_BACK_TO_CHECKPOINT: &str = "Your nerves gave out. Back to day %d.";

/// When the day ended, `%s` the clock as `m:ss`. A won day.
pub const SUMMARY_FELL_ASLEEP: &str = "She fell asleep after %s.";

/// A lost day whose reason is one sentence: `%s` the reason, `%s` the clock.
pub const SUMMARY_REASON_AFTER: &str = "%s after %s.";

/// A lost day whose reason is more than one sentence: the first, the clock, the rest.
pub const SUMMARY_REASON_AFTER_REST: &str = "%s after %s.%s";

/// Any other reason, whole, with the clock a sentence of its own after it.
pub const SUMMARY_REASON_THEN_CLOCK: &str = "%s After %s.";

/// The resistance tally once the work is done enough.
pub const SUMMARY_TALLY_DONE: &str = "You have done enough. There is one more night.";

/// `%d` errands run, `%d` the goal.
pub const SUMMARY_TALLY: &str = "Errands run: %d of %d";

/// Appended to the tally: one contact lost, and `%d` of them when there are more.
pub const SUMMARY_TALLY_LOST_ONE: &str = "   (1 contact lost)";

pub const SUMMARY_TALLY_LOST: &str = "   (%d contacts lost)";

/// What a day's loss says. The key is the id of what ended the day (an event's id, or a `ParkCordon` cause);
/// `DAY_LOST_DEFAULT` answers one that has no line of its own.
pub const DAY_LOST_DUSK: &str = "Dusk. I'm still out here.";

pub const DAY_LOST_CRYING: &str = "She started crying. I can't settle her now.";

pub const DAY_LOST_DEFAULT: &str = "It went wrong.";

/// **What wore the baby down, for a crying day no one thing caused**, by the group `LossCause` names it
/// (`crowd`, `traffic`, `self`): one plain sentence after the first, so the reason says on its own what the
/// picture, which has no one cause to frame, cannot. The wording is the builder's, open to the player's
/// overturn. A crying day lost to one thing in the world (a catalogue row) keeps `DAY_LOST_CRYING`, whose cause
/// the beat shows.
pub const CRYING_BY_GROUP: &[(&str, &str)] = &[
    (
        "crowd",
        "She started crying. Too many people crowded around her.",
    ),
    (
        "traffic",
        "She started crying. The traffic noise was too much for her.",
    ),
    (
        "self",
        "She started crying. All the rushing around upset her.",
    ),
];

pub const HARD_FAIL_TEXT: &[(&str, &str)] = &[
    ("abduction", "The van door opened. Nobody saw where I went."),
    // The unmarked van's own strike, driving down the street she stood in: a car's line with the van
    // named, never the van door's, which is its man's catch.
    (
        "unmarked_van",
        "The van never slowed down. I was in the road.",
    ),
    ("alley_robbery", "They were waiting in the alley."),
    // Day 13's task guard, the alley robber under a row of his own, and his line.
    ("task_guard", "They were waiting in the alley."),
    // The same man, sent after her by a handed-over task rather than met in an alley, so the line
    // is the alley robber's with the alley taken out of it.
    ("robber_giving_chase", "They were waiting for me."),
    // Day 13's task guard sent from out of her view: the robber a task sends, under a row of its
    // own, and his line.
    ("task_guard_sent", "They were waiting for me."),
    // The van's own guard, sent after her the same way — but he is the door's own man rather than
    // the alley's, so his line follows `door_guard`'s tone (a detention, not a killing) with the
    // package named as the reason, the same "what is lost is named, never dwelt on" rule.
    (
        "van_guard_giving_chase",
        "He caught me with the package. They took me in.",
    ),
    // The pursuer on foot a torn poster sends, or an investigating car lets out — the robber's line
    // in a uniform: who caught her, then what it means, plainly, with the poster left unnamed, since
    // the same man gets out of a car that never saw one torn.
    (
        "policeman_giving_chase",
        "The policeman caught up with me. They took me in.",
    ),
    (
        "guardsman_giving_chase",
        "The guard caught up with me. They took me in.",
    ),
    ("firefight", "I walked into the middle of it."),
    // Not an event, and the only hard fail the player can walk into rather than be caught by.
    ("car_strike", "It never slowed down. I was in the road."),
    // The patrol car strikes the way a car does, in front of it on the carriageway, so its line is
    // the car's with the car named.
    (
        "police_patrol",
        "The patrol car never slowed down. I was in the road.",
    ),
    // The fire engine, driving to the fire down a street she stood in: a car's line with the engine named.
    (
        "fire_truck",
        "The fire engine never slowed down. I was in the road.",
    ),
    // Act I's two, and they are deliberately the most ordinary sentences in this table:
    // the danger act I was missing is not sinister, it is a street.
    ("cyclist", "The bell, and then the bike. She is screaming."),
    (
        "reversing_lorry",
        "It never saw me. Nobody was looking behind it.",
    ),
    // The escape's own catch, on the stairs rather than the street — the same figure as
    // `roadblock`'s guard (`EventCatalogue`, `masked_pursuer`'s own doc), and the same tone rule
    // the rest of this table already keeps: what is lost is named, never dwelt on.
    ("masked_pursuer", "He caught me on the stairs."),
    // The roadblock's guard, who leaves his post when she is near enough and catches her in the
    // street, on a day and in the escape city alike: the same man as the stairs' (`EventCatalogue`,
    // `_roadblock_draft()`), caught on a street, so the line names his post and ends the way a
    // detention's does (`door_guard`): what happened, then what it means, never dwelt on. The
    // closing roadblock's guard is the same man at the same kind of post.
    (
        "roadblock",
        "The roadblock's guard caught up with me. They took me in.",
    ),
    (
        "closing_roadblock",
        "The roadblock's guard caught up with me. They took me in.",
    ),
    // The dog that charges at her, in act I's teaching day and every day after: it is the run
    // button's lesson, so the line says what answers it, once, in the ordinary voice of the cyclist's
    // and the lorry's.
    ("charging_dog", "The dog was on me before I could run."),
    (
        "charging_dog_tutorial",
        "The dog was on me before I could run.",
    ),
    // The door's own guard, after she walked under a raised boom rather than through a hut: a
    // detention, not a death — *"She gets detained/imprisoned or whatever in that case"* — said as
    // plainly as the rest of the table, with the reason in the first half and the baby left out of
    // it, since the regime never puts her in narrative danger directly (docs/NARRATIVE.md, the
    // tone rules).
    ("door_guard", "I went under the barrier. They took me in."),
    // Day 12's park, cordoned off by the police with her still inside (`ParkCordon`): not a catch
    // but a place closed round her, said as plainly as the rest, with what it means left to the
    // reader.
    ("park_cordon", "They taped the park shut with me inside."),
];

/// The day brief's own line for a resumed run whose save said a day was under way — handed to `DaySummary` by
/// `main.gd`, which knows what opening the save cost.
pub const RESUMED_DAY_LOST: &str =
    "Left before the day ended. That cost a nerve — it starts over from dawn.";

/// The same line when the nerve the load charged was a normal run's last, which sends it back to its checkpoint
/// rather than the same dawn — `%d` is the checkpoint's day.
pub const RESUMED_LAST_NERVE: &str =
    "Left before the day ended. That was the last nerve — back to day %d.";

/// The one line on the ending screen that is not writing.
///
/// Every ending title in this file is a **sentence out of the fiction** — *"You stop going out."*, *"Silence."*
/// — which is right for what they are and is exactly why they do not read as the end of anything on their own.
/// A run that has finished has to say so before it says anything else.
///
/// **It is not the same word for all three, and that is a decision rather than the request being trimmed.** The
/// screen the complaint came off is the `BAD` one, where the nerves ran out, and `GAME OVER` is what that is.
/// Stamping it over a run somebody *won* would be telling them they lost. `THE END` is the same size, the same
/// weight and the same job on the other two.
pub const ENDING_HEADING: &[(Ending, &str)] = &[
    (Ending::Bad, "GAME OVER"),
    (Ending::Neutral, "THE END"),
    (Ending::Good, "THE END"),
];

pub const ENDING_HEADING_DEFAULT: &str = "THE END";

pub const ENDING_TITLE: &[(Ending, &str)] = &[
    (Ending::Bad, "You stop going out."),
    (Ending::Neutral, "The city is quiet now."),
    (Ending::Good, "Silence."),
];

pub const ENDING_TITLE_DEFAULT: &str = "The end.";

/// Plain prose, one space between sentences: `DaySummary` breaks it onto more than one line through
/// `SentenceLines::break_for_label()`, the same helper `Texts::DAY_BRIEF` and every other screen's prose goes
/// through, rather than a `\n` typed into each entry.
pub const ENDING_BODY: &[(Ending, &str)] = &[
    (
        Ending::Bad,
        "There is nothing left in you for another walk. \
		The city goes on without the two of you in it.",
    ),
    (
        Ending::Neutral,
        "She sleeps through most nights now. \
		The streets you learned to avoid are empty of everything worth avoiding. \
		Nobody is out.",
    ),
    (
        Ending::Good,
        "The loudspeakers cut out mid-sentence. \
		For the first time since the masts went up, you walk home in the quiet.",
    ),
];

/// The bad ending's extra line; `%d` is the last day played.
pub const ENDING_DAY_REACHED: &str = "\nYou made it to day %d.";

/// `%s` the body, `%s` the run's total length as a clock, `%s` `TIME_PLAYED_INACCURATE` or "", `%s` the last
/// day's own length (`ENDING_LAST_DAY`) or "", `%s` the line above or "".
pub const ENDING_PLAYED: &str = "%s\n\nTime played: %s%s%s%s";

/// Under a run total that a reload in the middle of a day made short, on every screen that shows one.
pub const TIME_PLAYED_INACCURATE: &str = "\nInaccurate: the game was reloaded mid-day";

/// The last day's own clock, beside the total on a run's ending; `%s` is its clock.
pub const ENDING_LAST_DAY: &str = "\nThe last day: %s";

pub const FINALE_HEADING: &str = "THE END";

pub const FINALE_TITLE: &str = "You are out.";

/// The bridge's body, which is also the one for an exit `FINALE_BODY` has no entry for.
pub const FINALE_BODY_DEFAULT: &str = "The water is under you and the city is behind you. \
		She does not wake.";

/// The key is a `CityExit`. What is behind her, and it is the same sentence either way: she is out,
/// nobody is following, and the city is still there. The two differ only in what she is standing on. Plain
/// prose, one space between sentences: `DaySummary` breaks it through `SentenceLines::break_for_label()`, the
/// same helper the rest of this file's prose goes through, rather than a `\n` of its own.
pub const FINALE_BODY: &[(CityExit, &str)] = &[
    (
        CityExit::Tunnel,
        "The mountain closes over the road behind you. \
		She does not wake.",
    ),
    (CityExit::Bridge, FINALE_BODY_DEFAULT),
];

/// `%s` the body, `%s` the time the escape took as a clock, `%s` the whole run's time as a clock, `%s`
/// `TIME_PLAYED_INACCURATE` or "".
pub const FINALE_OUT_IN: &str = "%s\n\nOut in: %s\nTime played: %s%s";

pub const ESCAPE_BUILDING: &str = "Escape the building";

pub const ESCAPE_CITY: &str = "Escape the city";

pub const MARK_TITLE: &str = "A chalk mark";

pub const MARK_TITLE_MORE: &str = "Another mark";

pub const NOTE_TITLE: &str = "A note for a stranger";

pub const NOTE_BRIEF: &str = "Give it to the one who won't stop shouting.";

pub const NOTE_HEADER: &str = "the one who won't stop shouting";

pub const PACKAGE_TITLE: &str = "The package";

pub const PACKAGE_BRIEF: &str = "A van is waiting on the sidewalk. Don't come home empty-handed.";

pub const PACKAGE_HEADER: &str = "a van, waiting";

pub const BURNT_SHELL_TITLE: &str = "The burnt shell";

pub const BURNT_SHELL_BRIEF: &str = "Take what's in the stroller to the burnt building.";

pub const BURNT_SHELL_HEADER: &str = "the burnt building";

pub const CROSSING_TITLE: &str = "The crossing";

pub const CROSSING_BRIEF: &str = "Cross at this district door. See if they let you through.";

pub const CROSSING_HEADER: &str = "the district door";

pub const NEIGHBOR_TITLE: &str = "Warn the neighbor";

pub const NEIGHBOR_BRIEF: &str = "They come for your neighbor tonight. Get to them first.";

pub const NEIGHBOR_HEADER: &str = "your neighbor, on the way home";

pub const MAST_TITLE: &str = "Silence a mast";

pub const MAST_BRIEF: &str = "Silence the loudspeaker mast. The wire is at its foot.";

pub const MAST_HEADER: &str = "the loudspeaker mast";

pub const SWING_TITLE: &str = "The swing";

pub const SWING_BRIEF: &str = "Go to the swing. Get there before they close the gate.";

pub const SWING_HEADER: &str = "the park's own swing";

pub const ROADBLOCK_TITLE: &str = "Into a roadblock's band";

pub const ROADBLOCK_BRIEF: &str = "Walk up to the roadblock. See how close they let you come.";

pub const ROADBLOCK_HEADER: &str = "the roadblock";

pub const LAST_NIGHT_TITLE: &str = "The last night";

pub const LAST_NIGHT_HEADER: &str = "the power station's front door";

/// Shown on a page opened with `?starttimes=1`: the seconds from the page's opening until the city stood and
/// until she could walk.
pub const START_TIMES: &str = "Since the page opened: city %.1f s, walking %.1f s";

/// The same for a start that built no city.
pub const START_TIMES_NO_CITY: &str = "Since the page opened: walking %.1f s";

/// The button beside it, which saves the figures as a file.
pub const START_TIMES_SAVE: &str = "Save figures";

/// What the page says while the browser has taken its drawing surface and not yet given it back.
pub const PICTURE_AWAY: &str = "Waiting for the picture to come back";

/// What the page says while a sheet of the day did not come.
pub const PICTURE_MISSING: &str =
    "A picture did not load: what is on it is missing until it comes.";

/// What the page says when the game stopped by a fault of ours.
pub const FAULT: &str =
    "Something in the game broke: tap to begin this day again, at no cost of a nerve.";

/// What it says when it never came as far as a game.
pub const NO_START: &str = "The game did not load: tap to try again.";

// What stands written in the page's HTML: it is read before, or without, the program that could ask for it here, so the
// page holds a copy of each and a test of the shell holds the two equal.

/// The name of the page, in the browser's tab.
pub const PAGE_TITLE: &str = "Nappy — walk a baby through a city until she sleeps";

/// That the program is still coming. The page shows it to a developer alone (`?debug=1`).
pub const PAGE_LOADING: &str = "Loading the game";

/// The line, itself a link, on a page whose server has a newer version.
pub const PAGE_NEWER: &str = "A newer version is there: tap here to load it.";

/// What a browser that runs no script is told.
pub const PAGE_NEEDS_JAVASCRIPT: &str = "The game needs JavaScript.";

/// What stands under the game.
pub const PAGE_FIRST_LOOK: &str = "A first look at the new game. No sound yet.";

/// The link beside it that saves the figures as a file.
pub const PAGE_SAVE_FIGURES: &str = "Save the figures";

/// And the one that saves the log.
pub const PAGE_SAVE_LOG: &str = "Save the log";

/// The line for `what` is still coming, with the pieces of it counted where there is more than one: for a developer
/// (`?debug=1`) and the page's own checks, and no player reads it.
pub fn loading(what: &str, done: usize, of: usize) -> String {
    if of > 1 {
        format!("Loading {what}, {done} of {of}")
    } else {
        format!("Loading {what}")
    }
}

/// What a crying day's reason says for the cause `LossCause` named: the group's own sentence, else the general
/// one.
pub fn crying_reason(cause: &str) -> String {
    CRYING_BY_GROUP
        .iter()
        .find(|&&(group, _)| group == cause)
        .map_or(DAY_LOST_CRYING, |&(_, reason)| reason)
        .to_string()
}

/// The one place nerves become text on screen: a star per nerve, `-` for none, and never a digit. The HUD, the
/// summary screens and the pause screen all read the count through it, so a digit or a word for the count
/// cannot creep back into one more place that shows it.
pub fn nerve_stars(nerves: i64) -> String {
    if nerves > 0 {
        "*".repeat(usize::try_from(nerves).unwrap_or(0))
    } else {
        "-".to_string()
    }
}
