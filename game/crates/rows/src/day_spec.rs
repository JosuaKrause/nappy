//! Replaces `src/day/day_spec.gd`.

use crate::{EventCatalogue, EventDef};
use base::{CityExit, OrderedMap, Vec2, tuning};
use std::rc::Rc;

#[cfg(test)]
mod tests;

/// What the event director may send her while she walks (`director_sends()`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum DirectorSends {
    /// The rows the calendar's day sends, by the day's number: the route's bag of cats, cyclists, dog walkers,
    /// patrols and the rest, with the day-one rig and the sprinkled charging dog.
    TheDaysRows,
    /// Nothing: no route bag, nothing owed from the plan, no rig and no sprinkled dog.
    Nothing,
    /// **The rows its own plan hands it** (`hands_the_director()`): a route bag of the sent-ahead rows the
    /// walk's plan leaves unplaced for the director, one marble each, and nothing else: no row of an ordinary
    /// day, no rig and no sprinkled dog. The escape city's, whose bag's army trucks are those rows.
    SentAheadRowsOfItsPlan,
}

/// Where the walk is: the city, or the building the escape starts in.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum World {
    City,
    Building,
}

/// Which of the run's two laid tutorial walks (`TutorialGround::walks()`, in that order) a day walks: day 1's,
/// day 2's, or neither.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum TutorialWalk {
    None,
    First,
    Second,
}

/// What winning the day is.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Goal {
    /// Her own front door, reached with the baby asleep — every one of the fourteen days.
    Home,
    /// The building's service exit. The world says when she is through it, once its fade has covered the screen
    /// (`InteriorScene::exit_requested`), and `DayController::reach_the_exit()` is what that reaches.
    ServiceExit,
    /// The threshold of the tunnel or the bridge (`exit_points()`): her centre on the spine's last row, reached
    /// however the baby is. Her own control ends there and the game walks her in.
    CityEdge,
}

/// The escape's two sections, and `NONE` for every one of the fourteen days. **The values are the save's**:
/// `run.facts().escape_section()` holds one as a plain `int` and `GameSave` writes it, so a save written before
/// this enum moved here reads the same.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Section {
    None,
    Building,
    City,
}

/// Where she is put down as the walk starts, each a place in the world the walk stands in
/// (`DayWorldSource::stand()` answers the point).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Start {
    /// Her own front door, on the street: every one of the fourteen days.
    Doorstep,
    /// Her own flat's door, inside the building: the escape's first section.
    Flat,
    /// The building's service exit, on the street beside the home block: the escape's city.
    ServiceExit,
}

/// Which seal pictures close the streets off the walk (`SealPlanner::plan_day()`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum SealPictures {
    /// The table's pictures, soft and hard, each from its own act on (`SealPlanner::candidates()`).
    Day,
    /// The escape's four, all hard (`SealPlanner::_escape_candidates()`).
    Escape,
}

/// **The escape's marble bags, by name**: a marble -> how many of it one fill holds, in the order the player
/// gave for how many of each there are *(inbox #785 in minty-lemur: "frequency order is trucks > explosions >
/// vans > barriers > empty")*: army trucks, off-screen explosions, unmarked vans and roadblocks (the barriers),
/// then empty. **The two rows that take her have the fewest marbles of the four**, vans and roadblocks, and the
/// trucks and explosions, which only wake the baby, make up the rest: the catch of the man a van lets out and a
/// guard's end the section.
///
/// The empty marbles, where the street that draws one stands nothing, are counted apart from that order, since
/// a marble a street's rules refuse stays in the bag (`ViewBag`), so the empty marbles are what leaves a street
/// with nothing. **A truck's or a van's marble is not one of a street's marbles** (`MarbleDraw`): it is taken
/// and owed to the event director and the street draws on, so a street stands one placed row whenever the bag
/// holds one that fits, and a street owes every truck and van marble it draws on the way (at most
/// `MarbleDrawJob::OWED_A_UNIT_AT_MOST`), laid nowhere in the street. **The default bag is drawn about two full
/// bags over the escape, two to three on the median seed** *(inbox #2030 in leafy-yak: "it's the bag count. I
/// would expect her to draw a couple of full bags during the entire escape", of the order "trucks >
/// explosions > vans > barriers > empty", inbox #785 in minty-lemur)*: the whole walk draws from one bag, a plan draws a
/// marble for each of its streets and one for every truck or van it owes on the way, and the bag fills again
/// where it holds nothing (`ViewBag`). With about 29 open streets that is a bag of 25 marbles, drawn two and a
/// half times on the median plan (both exits' streets, drawn before she sets off): the order kept strict with
/// the fewest marbles it allows for the vans, the roadblocks and the one empty marble (3, 2 and 1), and the
/// trucks to the explosions as in bag `F` (36 to 26) as whole marbles allow (11 to 8), the trucks the most.
/// `DEFAULT_ESCAPE_BAG` is the one the game plays; **the size is the orchestrator's pick, open to the player**:
/// a plan draws the marbles of its streets and what it owes, so the vans and roadblocks it draws rise with the
/// bags it draws, to about seven owed vans and five placed roadblocks (the record striped-puffin has the
/// figures). Two and a half rather than two is the reading of "a couple of full bags" as at least two whole
/// bags on nearly every escape, so the median sits above two; a size between 25 and 32 marbles is not measured.
/// The others are what `--escape-bag` plays, to compare: `A` the bag the escape shipped with (nine empty
/// marbles), `B` the player's order with the freed marbles spread over the other rows in proportion, `C` the
/// bag of `A` drawn twice a street (`ESCAPE_MARBLES_A_STREET`), `D` the default of the lilac-marten entry (one
/// empty marble), `F` the 36, 26, 3, 2 and 1 whose plan draws less than one bag, and `G` the default with one
/// van fewer and one roadblock fewer (11, 8, 2, 1 and 1), which gives the plain walker more walks out and holds
/// as many empty marbles as roadblocks, so it leaves the order's "barriers > empty".
const BAG_A: &[(&str, i64)] = &[
    ("military_convoy", 10),
    ("finale_explosion", 8),
    ("abduction", 3),
    ("roadblock", 2),
    (EMPTY_MARBLE, 9),
];

const BAG_E: &[(&str, i64)] = &[
    ("military_convoy", 11),
    ("finale_explosion", 8),
    ("abduction", 3),
    ("roadblock", 2),
    (EMPTY_MARBLE, 1),
];

const BAG_F: &[(&str, i64)] = &[
    ("military_convoy", 36),
    ("finale_explosion", 26),
    ("abduction", 3),
    ("roadblock", 2),
    (EMPTY_MARBLE, 1),
];

const BAG_G: &[(&str, i64)] = &[
    ("military_convoy", 11),
    ("finale_explosion", 8),
    ("abduction", 2),
    ("roadblock", 1),
    (EMPTY_MARBLE, 1),
];

pub const ESCAPE_BAGS: &[(&str, &[(&str, i64)])] = &[
    ("A", BAG_A),
    (
        "B",
        &[
            ("military_convoy", 13),
            ("finale_explosion", 11),
            ("abduction", 4),
            ("roadblock", 3),
            (EMPTY_MARBLE, 1),
        ],
    ),
    ("C", BAG_A),
    (
        "D",
        &[
            ("military_convoy", 14),
            ("finale_explosion", 12),
            ("abduction", 3),
            ("roadblock", 2),
            (EMPTY_MARBLE, 1),
        ],
    ),
    ("E", BAG_E),
    ("F", BAG_F),
    ("G", BAG_G),
];

/// The bag the escape plays when no `--escape-bag` names another.
pub const DEFAULT_ESCAPE_BAG: &str = "E";

/// How many marbles each street of a bag draws: one, but for the bag `C`, which draws two.
pub const ESCAPE_MARBLES_A_STREET: &[(&str, i64)] = &[
    ("A", 1),
    ("B", 1),
    ("C", 2),
    ("D", 1),
    ("E", 1),
    ("F", 1),
    ("G", 1),
];

/// **The share of the director's usual wait between two handouts that the escape city lets pass**
/// (`handout_wait_share()`). The escape is one walk of about a minute and the army trucks and vans its plan
/// owes (about 27 and 7 under the default bag) are all owed to it, so at a day's pace of 11 to 26 seconds
/// between handouts she would meet about half the trucks the escape met while they stood on its streets, and
/// none at all in over half her walks. The filer's proposal, set by measurement
/// (`tests/probes/escape_winnable.gd`, twelve seeds and both exits) so that she meets as many trucks a minute
/// as with the trucks placed; open to the player. It sets how many she meets, not which walks meet one: where a
/// truck can come is the lanes' (`docs/EVENTS.md`, the escape's section).
pub const ESCAPE_HANDOUT_WAIT_SHARE: f64 = 0.25;

/// The share `wall_row_share` is on a day the region wall stands, set by `for_day()`.
pub const GATEHOUSE_DAY_WALL_ROW_SHARE: f64 = 0.5;

/// The first of the escape's two day numbers: the building, the day after the last.
pub const BUILDING_DAY: i64 = tuning::RUN_LENGTH_DAYS + 1;

/// The city.
pub const CITY_DAY: i64 = tuning::RUN_LENGTH_DAYS + 2;

/// The marble a slot that stands nothing draws.
pub const EMPTY_MARBLE: &str = "";

/// What one day is: its number, its words, its clock, its goal, who is on its streets, what stands on them and
/// how it is placed, and what losing or winning it costs.
///
/// **The escape is a day with special settings, run by the day's own code** *(minty-lemur #785)*. A run is a
/// sequence of these — the fourteen days, then the building, then the city — and one `DayController` is handed
/// whichever is being walked (`DayController::use_the_spec()`), so the clock, the goal, the loss and its cause,
/// the finish path, the counters and the run log are the same code for all sixteen; the city's dressing
/// (`City::start_day()`), its seals (`SealPlanner::plan_day()`) and its events (`EventScheduler::build_day()`)
/// are the same code for the fourteen days and the city's section. What differs between a day and a section of
/// the escape is written here, as values, and read where it matters, rather than asked of a global "are we in
/// the escape" anywhere else: the walk's bag, what it holds standing and its seals, what the event director may
/// send her while she walks (`director_sends()`), who is on its streets, and what losing it costs.
///
/// Data only: no node, no autoload, nothing that runs, and no words of its own — whoever builds one hands it
/// its title, so this layer names nothing of the UI's. `for_day()` and `for_section()` are the two shapes the
/// run uses; a test builds one either way, or by hand.
#[derive(Clone, Debug)]
pub struct DaySpec {
    /// The day number (`day_number()`): 1 to 14 for the days, and `BUILDING_DAY` and `CITY_DAY` for the
    /// escape's two sections. Starts as `1`.
    number: i64,
    /// The day's own words where "Day N of 14" stands, on its brief and its outcome screen, and the line the
    /// HUD says once she is walking it: "" for a day, "Escape the building" or "Escape the city" for a section.
    /// Read through `title()`. Starts as `""`.
    title: &'static str,
    /// Which section of the escape this is, `Section::None` for a day. Read through `section_kind()`. Starts as
    /// `Section::None`.
    section: Section,
    /// Where the walk is (`World`). Read through `world_kind()`. Starts as `World::City`.
    world: World,
    /// Starts as `Goal::Home`.
    goal: Goal,
    /// Where `Goal::CityEdge`'s two ways out stand, in world space — `CityExit` -> position, the middle
    /// of the carriageway on the spine's last row at each end, the threshold, rather than where the portal's
    /// picture is anchored. Handed in by the start once the world it stands in is stood (`DayWorld::exits()`,
    /// through `use_exits()`); empty for any other goal. Read through `exit_points()`.
    exits: OrderedMap<CityExit, Vec2>,
    /// How wide the road out is, in px. Read through `exit_road_px()`. Starts as `0.0`.
    exit_road_px: f64,
    /// How deep the last row of that road is, in px. Read through `exit_row_px()`. Starts as `0.0`.
    exit_row_px: f64,
    /// Seconds on the clock. Starts as `tuning::DAY_LENGTH_SECONDS`.
    length: f64,
    /// Whether the clock reads to the hundredth and tells the HUD every frame, rather than to the whole second
    /// *(inbox #746 in woolly-penguin)*: the escape's tension is its clock. Starts as `false`.
    clock_hundredths: bool,
    /// Whether the light follows the clock from dawn to dusk, or stays at night all the way through: the escape
    /// happens after the last day, and its tension is the clock rather than the light. Read through
    /// `runs_the_daylight_down()`. Starts as `true`.
    daylight_runs_down: bool,
    /// Whether the city is dark from its first frame, all its power off, rather than going dark only once the
    /// sabotage is done and she is far from the station: the escape is the same night as the blackout. Starts
    /// as `false`.
    dark_from_the_start: bool,
    /// Starts as `Start::Doorstep`.
    start: Start,
    /// Whether the run photographs what it holds at the walk's dawn (`RunCalendar::begin_day()`), which is what
    /// a lost attempt gives back and where a checkpoint is kept: every day's. A section of the escape gives
    /// nothing back (`a_loss_undoes_the_attempt()`) and keeps no checkpoint of its own. Starts as `true`.
    photographs_the_dawn: bool,
    /// Whether the resistance's day runs (`ResistanceDirector::start_day()`): its mark, its contact and its
    /// task on every day; the escape has no subquest to advance. Starts as `true`.
    runs_the_resistance: bool,
    /// Whether the baby is asleep in her arms as the walk starts, sleepiness full: the escape's *"the player
    /// holding the sleeping baby (sleep bar is full)"*, which is also what makes a retry playable at all, since
    /// the meter that just reached a hundred is what lost the section. A day starts with her awake. Starts as
    /// `false`.
    starts_asleep: bool,
    /// Whether the walk's plan draws on the run's one-shots and spends them
    /// (`AttemptSpendState::consumed_one_shots()`, appended to as the day's plan spends one): every day's. The
    /// escape plans from a list of its own, empty, and spends none of the run's. Starts as `true`.
    spends_the_one_shots: bool,
    /// The run's random stream the walk's events are planned on (`RunCalendar::day_rng()`): `"events"` for a
    /// day, `"finale"` for the escape's city, so a restarted section is the same city rather than a thinner
    /// one. The building is planned on a seed of its own, which its night shares (`DayWorld::plan_rng()`).
    /// Starts as `"events"`.
    events_stream: &'static str,
    /// Whether the act's calm areas she has already used are handed to the dawn's repaint to shut where they
    /// can, and the one park fenced this run is fenced again (`CityMap::set_spent_calm()`,
    /// `set_fenced_park_state()`): every day's. The escape's repaint comes with no handover and shuts nothing.
    /// Starts as `true`.
    shuts_the_spent_calm: bool,
    /// Whether falling asleep owes her a walk home, and with it the return leg's own pressure on the events
    /// (`EventManager::_owe_the_return()`): every day's does. A section is outbound from its first frame to its
    /// last, and the baby is put to sleep at the top of each attempt, so it owes none. Starts as `true`.
    owes_a_return: bool,
    /// What the event director may send her (`director_sends()`). Starts as `DirectorSends::TheDaysRows`.
    director_sends: DirectorSends,
    /// The share of the director's usual wait between two handouts this walk lets pass
    /// (`handout_wait_share()`): all of it on a day. Starts as `1.0`.
    handout_wait_share: f64,
    /// Whether a torn poster sends a pursuer on foot at her (`EventManager::send_a_pursuer()`): on every day,
    /// and never in the escape. Starts as `true`.
    poster_pursuits: bool,
    /// How many of the act's walkers and cars are on its streets, as a share of the act's own
    /// (`tuning::crowd_pedestrians()`, `crowd_cars()`): all of them on a day, and nobody in either of the
    /// escape's sections — *"no regular cars or regular people on the street"*. Starts as `1.0`.
    crowd_density: f64,
    /// Whether the poster crews paste at dawn and the posters can be torn (`PosterWalls::dress_for()`), or the
    /// walls only show what the run left on them (`PosterWalls::show_only()`): a day pastes, and the escape
    /// shows. Starts as `true`.
    pastes_posters: bool,
    /// **The one bag the whole walk draws from**: a marble -> how many of it one fill holds, `EMPTY_MARBLE`
    /// among them, so the mix is exact over each fill of it rather than over each street. Empty where the walk
    /// has no such bag and each of its units draws from a fresh bag of its view's fill: every one of the
    /// fourteen days. Set by `_place_the_escape_city()`; a suite or a probe sets another mix to plan with.
    /// `src/` reads it through `walk_bag()`.
    bag: OrderedMap<&'static str, i64>,
    /// The marbles of `bag` that stand a row, each the id of the row it stands; `EMPTY_MARBLE` has none. Read
    /// as rows of the run's catalogue through `walk_bag_rows()`.
    bag_rows: Vec<&'static str>,
    /// How many marbles a unit of the walk draws and no more (`MarbleDraw`), `ESCAPE_MARBLES_A_STREET` for the
    /// escape's bag: with one, a placed row stands alone in the unit (the trucks and vans owed to the director
    /// stand nowhere in it) and an empty one leaves it with nothing. *(Inbox #1185 in gentle-owl's board
    /// answer: "one per street. fill empty in if any segment or location in the street has an event".)* It also
    /// stands one roadblock a street at most, so a crossing is one band and one guard on her side of it to lure
    /// *(inbox #771 in minty-lemur: "Luring away one guard (the challenge) is not enough to make the obstacle
    /// survivable")*. Zero where a day's unit draws until its room is spoken for. Read through
    /// `marbles_a_street()`. Starts as `0`.
    marbles_a_street: i64,
    /// Whether every unit of the walk is drawn at dawn, in the order the walk names its streets, each judged
    /// among everything drawn before it (`UnitDraw::draw_in_their_order()`): a walk that knows every street she
    /// can take before she sets off. A day's units draw as she comes near them. Read through
    /// `draws_before_she_sets_off()`. Starts as `false`.
    drawn_before_she_sets_off: bool,
    /// Whether nothing dangerous may reach a calm area she has not used yet, and one stays usable
    /// (`CalmAreas::unused_ground()`, `DawnCalmKeptClean`): every day's rule. The escape is the climax and its
    /// chains pass a calm area at every stop, so the player kept it off there (minty-lemur #785). Starts as
    /// `true`.
    keeps_unused_calm_clear: bool,
    /// Whether the home's streets are the day's: nothing on the street her front door opens onto
    /// (`RowGround::tiles_for()`) or round the home block (`CityMap::held`). The escape keeps its own rule
    /// instead, by the player's word (minty-lemur #785): she sets off from the service exit, which opens onto
    /// one of those streets, and only the ground she stands on is refused
    /// (`EventScheduler::clearance_around_her()`), which a day refuses round where she steps out as well. Read
    /// through `keeps_the_home_streets_clear()`. Starts as `true`.
    holds_the_home_streets: bool,
    /// The share of its **wall**-role rows the day draws: every wall-role row's weight in a unit's bag is
    /// scaled by it, while its row marbles are measured against every wall weighed in full (`UnitFills`), so a
    /// wall's place goes to empty and a unit draws a wall that much less often. The day holds about that share
    /// of its walls. `1.0` keeps every wall: every day the region wall does not stand (`region_wall_stands()`)
    /// and every section of the escape. On a day it stands, `for_day()` hands `GATEHOUSE_DAY_WALL_ROW_SHARE`:
    /// the gatehouse day holds about half its walls, not all of them. Starts as `1.0`.
    wall_row_share: f64,
    /// Whether no two waiting guards may notice her from the same ground
    /// (`OneNoticeRule::_keeps_its_notice_to_itself()`), so she deals with one at a time: the escape's. Starts
    /// as `false`.
    one_notice_at_a_time: bool,
    /// Whether everything standing on the walk leaves each street of it a sidewalk open and the walk joined,
    /// past every body and every standing lethal reach (`WalkGround`): the escape's, whose bodies stand on the
    /// one walk rather than off it. A day keeps its routes through its corridor's own rules instead
    /// (`StreetInvalidation`: a route's junctions, its walked sidewalk, a beat's opening). Starts as `false`.
    keeps_the_walk_open: bool,
    /// Read through `seal_pictures()`. Starts as `SealPictures::Day`.
    seal_pictures: SealPictures,
    /// Whether the walk's streets are grown as a day's route tree and closed off it (`City::_close_streets()`:
    /// the tree, the region wall, the closures), or handed in with the walk (`City::tint_the_route()`): the
    /// escape's chains are planned after the city is dressed. Read through `closes_the_streets()`. Starts as
    /// `true`.
    closes_streets: bool,
    /// Whether the main road is sealed off the walk like any other street. A day's tree never routes along the
    /// spine and sealing it too would wall the one street she is meant to cross freely; the escape's chains end
    /// on it, so leaving the rest of it open would join them at the one street that touches both exits. Read
    /// through `seals_off_the_main_road()`. Starts as `false`.
    seals_the_main_road: bool,
    /// Whether every street and every through-alley off the walk is sealed, rather than a share of them from
    /// `tuning::REGION_WALL_FIRST_DAY` on and a `SealPlanner::ALLEY_MOUTH_SEAL_CHANCE` of the alleys: a day
    /// lets a wrong turn be taken and found; in the escape one open alley is a second way through. Read through
    /// `seals_off_every_other_street()`. Starts as `false`.
    seals_every_street_off_the_walk: bool,
    /// Whether a normal run spends a Nerve on a loss. A hard run always does. The escape's sections cost a
    /// normal run nothing *("sounds good at that point you earned it")*, and a hard run's escape has normal
    /// nerve counts and ends when they run out *(gentle-osprey)*. Starts as `true`.
    a_loss_costs_a_normal_run_a_nerve: bool,
    /// Whether a lost attempt gives back what it spent of the run — the resistance's work, the one-shots, the
    /// scars, the arcs — so the retry is the same day exactly as it was first met. The escape touches none of
    /// it, so a lost section has nothing to give back. Read through `a_loss_undoes_the_attempt()`. Starts as
    /// `true`.
    a_loss_gives_back_the_attempt: bool,
    /// Whether a win gives a normal run a Nerve back. Walking out of the building or the city gives none *("the
    /// escape doesn't have nerves")*. Read through `a_win_regains_a_nerve()`. Starts as `true`.
    a_win_gives_a_nerve_back: bool,
    /// The section a win leads into, `Section::None` when a win ends the walk: the building's leads into the
    /// city, and nothing of the run is settled until she is out of that. Read through `a_win_leads_into()`.
    /// Starts as `Section::None`.
    a_win_leads_into: Section,
    /// Whether the save says a day is under way while it is walked, so a game closed mid-day loses that day
    /// when it is opened again. The escape's sections are saved only at their brief, as a checkpoint: closed
    /// inside one, it opens on that section's brief again at no cost. Read through `is_saved_as_under_way()`.
    /// Starts as `true`.
    saved_as_under_way: bool,
    /// Whether the region wall divides the city today, set by `for_day()` and read through
    /// `region_wall_stands()`. Starts as `false`.
    region_wall_stands: bool,
    /// Whether guardsmen walk the city rather than policemen, set by `for_day()` and `for_section()` and read
    /// through `guards_walk_the_city()`. Starts as `false`.
    guards_walk_the_city: bool,
    /// Which of the run's laid tutorial walks the day walks, set by `for_day()` and read through
    /// `tutorial_walk()`. Starts as `TutorialWalk::None`.
    tutorial_walk: TutorialWalk,
}

impl DaySpec {
    /// A spec as it starts, before `for_day()` or `for_section()` writes what differs.
    fn blank() -> Self {
        Self {
            number: 1,
            title: "",
            section: Section::None,
            world: World::City,
            goal: Goal::Home,
            exits: OrderedMap::new(),
            exit_road_px: 0.0,
            exit_row_px: 0.0,
            length: tuning::DAY_LENGTH_SECONDS,
            clock_hundredths: false,
            daylight_runs_down: true,
            dark_from_the_start: false,
            start: Start::Doorstep,
            photographs_the_dawn: true,
            runs_the_resistance: true,
            starts_asleep: false,
            spends_the_one_shots: true,
            events_stream: "events",
            shuts_the_spent_calm: true,
            owes_a_return: true,
            director_sends: DirectorSends::TheDaysRows,
            handout_wait_share: 1.0,
            poster_pursuits: true,
            crowd_density: 1.0,
            pastes_posters: true,
            bag: OrderedMap::new(),
            bag_rows: Vec::new(),
            marbles_a_street: 0,
            drawn_before_she_sets_off: false,
            keeps_unused_calm_clear: true,
            holds_the_home_streets: true,
            wall_row_share: 1.0,
            one_notice_at_a_time: false,
            keeps_the_walk_open: false,
            seal_pictures: SealPictures::Day,
            closes_streets: true,
            seals_the_main_road: false,
            seals_every_street_off_the_walk: false,
            a_loss_costs_a_normal_run_a_nerve: true,
            a_loss_gives_back_the_attempt: true,
            a_win_gives_a_nerve_back: true,
            a_win_leads_into: Section::None,
            saved_as_under_way: true,
            region_wall_stands: false,
            guards_walk_the_city: false,
            tutorial_walk: TutorialWalk::None,
        }
    }

    /// **The escape city's placement**: the streets the chains walk are known before she sets off, so every street is
    /// drawn before she sets off, one marble a street from one bag for the whole walk, by the day's own draw under
    /// three settings, rather than sited round her as a day does *(minty-lemur #785: "so you prefill the events for
    /// escape but that doesn't justify not using a marble bag. those concepts are orthogonal")*, in the player's order
    /// of how many — *"frequency order is trucks > explosions > vans > barriers > empty"* — at `Tuning`'s counts. The
    /// rows: the convoy, as traffic; the masked men in their van; the escape's own roadblock at full heat, whose guards
    /// leave the post and come for her on foot; and the explosion.
    fn place_the_escape_city(&mut self, escape_bag: &str) {
        let counts = ESCAPE_BAGS
            .iter()
            .find(|&&(name, _)| name == escape_bag)
            .map(|&(_, counts)| counts)
            .expect("the escape's bag is a name `DevFlags` answers");
        for &(marble, count) in counts {
            self.bag.insert(marble, count);
        }
        self.bag_rows = vec![
            "military_convoy",
            "finale_explosion",
            "abduction",
            "roadblock",
        ];
        self.keeps_unused_calm_clear = false;
        self.holds_the_home_streets = false;
        self.marbles_a_street = ESCAPE_MARBLES_A_STREET
            .iter()
            .find(|&&(name, _)| name == escape_bag)
            .map(|&(_, marbles)| marbles)
            .expect("every bag says how many marbles a street draws");
        self.drawn_before_she_sets_off = true;
        self.one_notice_at_a_time = true;
        self.keeps_the_walk_open = true;
        self.seal_pictures = SealPictures::Escape;
        self.seals_the_main_road = true;
        self.seals_every_street_off_the_walk = true;
    }

    /// One of the fourteen days, `day_length` seconds long.
    ///
    /// Where a caller has none of its own: `day_length` is `tuning::DAY_LENGTH_SECONDS`.
    pub fn for_day(day: i64, day_length: f64) -> Self {
        let mut spec = Self::blank();
        spec.number = day;
        spec.length = day_length;
        spec.tutorial_walk = match day {
            1 => TutorialWalk::First,
            2 => TutorialWalk::Second,
            _ => TutorialWalk::None,
        };
        spec.region_wall_stands = day >= tuning::REGION_WALL_FIRST_DAY;
        spec.guards_walk_the_city = spec.region_wall_stands;
        if spec.region_wall_stands {
            spec.wall_row_share = GATEHOUSE_DAY_WALL_ROW_SHARE;
        }
        spec
    }

    /// One of the escape's two sections, `section_length` seconds long, titled `section_title` — its own words,
    /// handed in by whoever builds it (`main._escape_section_spec()`). `which` is a `Section` passed as an
    /// `int`, the way `run.facts().escape_section()` holds it; a number that names no section builds the city's,
    /// as the old game did. `escape_bag` is a name of `ESCAPE_BAGS`, which `DevFlags` answers.
    ///
    /// Where a caller has none of its own: `section_title` is `""`, `escape_bag` is `DEFAULT_ESCAPE_BAG`.
    pub fn for_section(
        which: i64,
        section_length: f64,
        section_title: &'static str,
        escape_bag: &str,
    ) -> Self {
        let mut spec = Self::blank();
        spec.section = match which {
            0 => Section::None,
            1 => Section::Building,
            _ => Section::City,
        };
        spec.length = section_length;
        spec.title = section_title;
        spec.clock_hundredths = true;
        spec.daylight_runs_down = false;
        spec.dark_from_the_start = true;
        spec.a_loss_costs_a_normal_run_a_nerve = false;
        spec.a_loss_gives_back_the_attempt = false;
        spec.a_win_gives_a_nerve_back = false;
        spec.saved_as_under_way = false;
        spec.owes_a_return = false;
        spec.director_sends = DirectorSends::Nothing;
        spec.poster_pursuits = false;
        spec.crowd_density = 0.0;
        spec.pastes_posters = false;
        spec.closes_streets = false;
        spec.photographs_the_dawn = false;
        spec.runs_the_resistance = false;
        spec.starts_asleep = true;
        spec.spends_the_one_shots = false;
        spec.shuts_the_spent_calm = false;
        if which == Section::Building as i64 {
            spec.number = BUILDING_DAY;
            spec.world = World::Building;
            spec.goal = Goal::ServiceExit;
            spec.start = Start::Flat;
            spec.a_win_leads_into = Section::City;
        } else {
            spec.number = CITY_DAY;
            spec.world = World::City;
            spec.goal = Goal::CityEdge;
            spec.start = Start::ServiceExit;
            spec.events_stream = "finale";
            spec.director_sends = DirectorSends::SentAheadRowsOfItsPlan;
            spec.guards_walk_the_city = true;
            spec.handout_wait_share = ESCAPE_HANDOUT_WAIT_SHARE;
            spec.place_the_escape_city(escape_bag);
        }
        spec
    }

    /// The day number every counter, loss line and run log header names: 1 to 14 for the days, and
    /// `BUILDING_DAY` and `CITY_DAY` for the escape's two sections. **Not the calendar**: `run.header().day()`
    /// stays on the last day while the escape is walked, since the run has not moved past it — its plan's
    /// random streams and its save are keyed by it (`_number`).
    pub fn day_number(&self) -> i64 {
        self.number
    }

    /// What ends the day for a win (`Goal`).
    pub fn goal_kind(&self) -> Goal {
        self.goal
    }

    /// Which section the day is, `Section::None` for a day of the calendar (`_section`).
    pub fn section_kind(&self) -> Section {
        self.section
    }

    /// Where the walk is, the city or the building (`_world`).
    pub fn world_kind(&self) -> World {
        self.world
    }

    /// The day's own words where "Day N of 14" stands, "" for a day of the calendar (`_title`).
    pub fn title(&self) -> &'static str {
        self.title
    }

    /// The seconds the walk's clock starts with (`_length`).
    pub fn seconds_on_the_clock(&self) -> f64 {
        self.length
    }

    /// How many of the act's walkers and cars are on the walk's streets, as a share of the act's own
    /// (`crowd_density`): nobody at `0.0`.
    pub fn crowd_share(&self) -> f64 {
        self.crowd_density
    }

    /// The finale's exits by `CityExit`, each the point the walk ends at (`_exits`).
    pub fn exit_points(&self) -> &OrderedMap<CityExit, Vec2> {
        &self.exits
    }

    /// How wide the road she leaves by is, in px: how far across it a way out reaches.
    pub fn exit_road_px(&self) -> f64 {
        self.exit_road_px
    }

    /// How deep the last row of that road is, in px: the row a way out's threshold is the middle of, so half of
    /// it lies between the threshold and the map's edge.
    pub fn exit_row_px(&self) -> f64 {
        self.exit_row_px
    }

    /// Whether the countdown is shown and ticked to the hundredth (the escape's).
    pub fn counts_in_hundredths(&self) -> bool {
        self.clock_hundredths
    }

    /// Whether the day grows its closures at dawn.
    pub fn closes_the_streets(&self) -> bool {
        self.closes_streets
    }

    /// Where she is put down as the walk starts (`Start`).
    pub fn start_point(&self) -> Start {
        self.start
    }

    /// Whether the run photographs what it holds at the walk's dawn (`_photographs_the_dawn`).
    pub fn photographs_the_dawn(&self) -> bool {
        self.photographs_the_dawn
    }

    /// Whether the resistance's day runs on this walk (`_runs_the_resistance`).
    pub fn runs_the_resistance(&self) -> bool {
        self.runs_the_resistance
    }

    /// Whether the baby is asleep in her arms as the walk starts (`_starts_asleep`).
    pub fn starts_with_the_baby_asleep(&self) -> bool {
        self.starts_asleep
    }

    /// Whether the walk's plan draws on and spends the run's one-shots (`_spends_the_one_shots`).
    pub fn spends_the_one_shots(&self) -> bool {
        self.spends_the_one_shots
    }

    /// The run's random stream the walk's events are planned on (`_events_stream`).
    pub fn events_stream(&self) -> &'static str {
        self.events_stream
    }

    /// Whether the act's used calm areas are shut at dawn (`_shuts_the_spent_calm`).
    pub fn shuts_the_spent_calm(&self) -> bool {
        self.shuts_the_spent_calm
    }

    /// Whether the light runs from dawn to dusk with the clock (`_daylight_runs_down`).
    pub fn runs_the_daylight_down(&self) -> bool {
        self.daylight_runs_down
    }

    /// Whether the city is dark from its first frame (`dark_from_the_start`).
    pub fn is_dark_from_the_start(&self) -> bool {
        self.dark_from_the_start
    }

    /// The share of its wall-role rows the day draws (`wall_row_share`), which a unit's bag fill scales each
    /// wall by (`UnitFills`).
    pub fn share_of_walls_drawn(&self) -> f64 {
        self.wall_row_share
    }

    /// **The walk's one bag** (`bag`): empty for a walk with none, and an empty bag is the only way a walk says
    /// so, so no yes-or-no beside it can disagree with it.
    pub fn walk_bag(&self) -> OrderedMap<&'static str, i64> {
        self.bag.clone()
    }

    /// The rows the walk bag's marbles stand, a marble -> its row in `rows`, the run's catalogue;
    /// `EMPTY_MARBLE` has none (`_bag_rows`). The roadblock is the escape's own
    /// (`EventCatalogue::escape_roadblock()`), the row at full heat, and the van the escape's own too.
    pub fn walk_bag_rows(&self, rows: &EventCatalogue) -> OrderedMap<&'static str, Rc<EventDef>> {
        let mut found = OrderedMap::new();
        for &marble in &self.bag_rows {
            found.insert(marble, row_of_marble(rows, marble));
        }
        found
    }

    /// How many marbles a unit of the walk draws (`_marbles_a_street`), and so how many events a street of it
    /// stands at most (`MarbleDraw`): zero where a unit draws until its room is spoken for.
    pub fn marbles_a_street(&self) -> i64 {
        self.marbles_a_street
    }

    /// Whether every unit of the walk is drawn before she sets off (`_drawn_before_she_sets_off`).
    pub fn draws_before_she_sets_off(&self) -> bool {
        self.drawn_before_she_sets_off
    }

    /// Hands the walk its ways out, as the world it is walked in answers them (`DayWorld::exits()`): a
    /// `Goal::CityEdge` walk's two, and none for any other (`_exits`), `road_px` the width of the road they
    /// stand on and `row_px` the depth of its last row, whose middle each of them is.
    pub fn use_exits(&mut self, the_exits: &OrderedMap<CityExit, Vec2>, road_px: f64, row_px: f64) {
        self.exits = the_exits.clone();
        self.exit_road_px = road_px;
        self.exit_row_px = row_px;
    }

    /// Whether nothing stands on the street her front door opens onto or round the home block
    /// (`_holds_the_home_streets`): every day's rule, and not the escape's.
    pub fn keeps_the_home_streets_clear(&self) -> bool {
        self.holds_the_home_streets
    }

    /// Whether falling asleep owes her a walk home on this walk (`_owes_a_return`): every day's does, a section
    /// of the escape does not.
    pub fn owes_her_a_return(&self) -> bool {
        self.owes_a_return
    }

    /// What the event director may send her while she walks this walk (`DirectorSends`): an ordinary day's rows
    /// on a day, the trucks of its own bag on the escape's city, nothing in its building. The day's number
    /// decides none of it.
    pub fn director_sends(&self) -> DirectorSends {
        self.director_sends
    }

    /// **Whether a marble of the walk's bag that stands `row` is the director's to send ahead of her** rather
    /// than a place on the street that drew it (`DirectorSends::SentAheadRowsOfItsPlan`): a row the
    /// director sends ahead of her on a day (`EventDef::is_sent_ahead()`), the army truck and the unmarked van.
    /// The street that draws one stands nothing of it, as for the poster crew's marble, and the director is
    /// owed the truck or the van (`EventDirector::start_day()`); the barrier trucks that seal the streets off
    /// her walk stay placed (`SealPlanner`).
    pub fn hands_the_director(&self, row: &EventDef) -> bool {
        self.director_sends == DirectorSends::SentAheadRowsOfItsPlan && row.is_sent_ahead()
    }

    /// **The share of the director's usual wait between two handouts this walk lets pass**
    /// (`EventDirector::AHEAD_INTERVAL`): all of it on a day, `ESCAPE_HANDOUT_WAIT_SHARE` of it in the escape's
    /// city, whose trucks are all owed to one short walk.
    pub fn handout_wait_share(&self) -> f64 {
        self.handout_wait_share
    }

    /// Whether a torn poster sends a pursuer on foot at her on this walk (`_poster_pursuits`): every day's
    /// does, the escape's never.
    pub fn sends_a_pursuer_for_a_torn_poster(&self) -> bool {
        self.poster_pursuits
    }

    /// Whether everything standing on the walk leaves each street of it a sidewalk open and the walk joined
    /// (`_keeps_the_walk_open`): the escape's.
    pub fn keeps_her_walk_open(&self) -> bool {
        self.keeps_the_walk_open
    }

    /// Whether no two waiting guards may notice her from the same ground (`_one_notice_at_a_time`): the
    /// escape's.
    pub fn notices_one_at_a_time(&self) -> bool {
        self.one_notice_at_a_time
    }

    /// Whether the calm areas she has not used this act are kept clear of everything the dawn places
    /// (`_keeps_unused_calm_clear`).
    pub fn keeps_the_unused_calm_clean(&self) -> bool {
        self.keeps_unused_calm_clear
    }

    /// Which seal pictures close the streets off the walk (`_seal_pictures`).
    pub fn seal_pictures(&self) -> SealPictures {
        self.seal_pictures
    }

    /// Whether the main road is sealed off the walk like any other street (`_seals_the_main_road`).
    pub fn seals_off_the_main_road(&self) -> bool {
        self.seals_the_main_road
    }

    /// **Which of the run's laid tutorial walks the day walks** (`TutorialWalks`, `TutorialRoute`): the first
    /// on day 1 and the second on day 2, sealed off past its first block (gentle-owl #1253), and none on every
    /// other day, the escape's sections and an authored scene. A setting of the day rather than a check of its
    /// number, so every reader asks the spec. Whether the route is handed on the day is the city's to say: day
    /// 2's is not where she settled in its park on day 1 (`City::start_day()`).
    pub fn tutorial_walk(&self) -> TutorialWalk {
        self.tutorial_walk
    }

    /// **Whether the day walks a tutorial route at all** (`tutorial_walk()` is not `NONE`): the question a
    /// reader that only needs "is a route handed today" asks.
    pub fn walks_the_tutorial(&self) -> bool {
        self.tutorial_walk != TutorialWalk::None
    }

    /// **Whether the cars are held, parked, until she is past the street of the tutorial's second crossing or
    /// leaves the route**, but for the one at a time she sees come to that crossing (`CarFreeStart`): day 1 alone,
    /// whose lesson is the controls *(minty-dolphin #867)*. The second day's cars drive from the first frame.
    pub fn starts_car_free(&self) -> bool {
        self.tutorial_walk == TutorialWalk::First
    }

    /// **Whether the day opens on a shot of its park** (`OpeningShot`): day 1 alone *(inbox #1954 in
    /// cozy-squirrel, the player: "no opening shots after day 1 -- the player will remember the park and try to
    /// go the same route again")*.
    pub fn opens_on_a_shot(&self) -> bool {
        self.tutorial_walk == TutorialWalk::First
    }

    /// Whether every street and through-alley off the walk is sealed, rather than a share of them
    /// (`_seals_every_street_off_the_walk`).
    pub fn seals_off_every_other_street(&self) -> bool {
        self.seals_every_street_off_the_walk
    }

    /// Whether the crews paste posters at dawn.
    pub fn pastes_the_posters(&self) -> bool {
        self.pastes_posters
    }

    /// **Whether the region wall divides the city today**, with its doors and the gatehouses at them: every day
    /// from the gatehouse day (`tuning::REGION_WALL_FIRST_DAY`) to the last, and neither section of the escape,
    /// since the building has no streets and the escape's city grows no day's tree to stand a wall against
    /// (`closes_the_streets()` is off). Worked out once, by `for_day()`, and asked by what the wall makes
    /// harder to navigate rather than compared with the day number again: the catalogue's walls kept
    /// (`wall_row_share`), the closures (`ClosurePlanner::closures_wanted()`) and the seals
    /// (`SealPlanner::plan_day()`), each thinned by a share of its own. *(azure-puffin, point 4: "when the
    /// guard houses are set up the city gets much harder to navigate".)*
    pub fn region_wall_stands(&self) -> bool {
        self.region_wall_stands
    }

    /// **Whether guardsmen are in the city on this walk** and not policemen: every day the region wall stands
    /// (`region_wall_stands()`), and the escape's city, whose walls are the gatehouses' too. What
    /// `EventCatalogue::on_foot_on()` reads to choose the man a van lets out and the pursuer on foot.
    pub fn guards_walk_the_city(&self) -> bool {
        self.guards_walk_the_city
    }

    /// Whether losing it spends a Nerve, in this run's mode.
    pub fn a_loss_costs_a_nerve(&self, hard_mode: bool) -> bool {
        hard_mode || self.a_loss_costs_a_normal_run_a_nerve
    }

    /// Whether a lost attempt gives back what it spent of the run, so the retry is the same day
    /// (`_a_loss_gives_back_the_attempt`).
    pub fn a_loss_undoes_the_attempt(&self) -> bool {
        self.a_loss_gives_back_the_attempt
    }

    /// Whether a win gives a normal run a Nerve back (`_a_win_gives_a_nerve_back`).
    pub fn a_win_regains_a_nerve(&self) -> bool {
        self.a_win_gives_a_nerve_back
    }

    /// The section a win leads into, `Section::None` when a win ends the walk (`_a_win_leads_into`).
    pub fn a_win_leads_into(&self) -> Section {
        self.a_win_leads_into
    }

    /// Whether the save says the walk is under way while it is walked (`_saved_as_under_way`).
    pub fn is_saved_as_under_way(&self) -> bool {
        self.saved_as_under_way
    }
}

/// The row a marble of the walk's bag stands: the escape's own roadblock (the row at full heat) and van (the row as it
/// comes for her, `EventCatalogue::escape_van()`), the catalogue's row otherwise.
fn row_of_marble(rows: &EventCatalogue, marble: &str) -> Rc<EventDef> {
    match marble {
        "roadblock" => rows.escape_roadblock(),
        "abduction" => Rc::clone(rows.escape_van()),
        other => rows
            .by_id(other)
            .expect("a marble of the walk's bag names a row of the catalogue"),
    }
}
