//! The smaller seams: house fronts, the lamps, the cordon and the hands that carry it, a part's day, and the page.

use base::{
    Cell, CellRect, FrontPlaces, Random, Rect, Vec2,
    floats::{maxf, minf},
    hash::{self, Hashed},
    tuning,
};
use rows::{
    DaySpec,
    city_kit::{Cage, WindowLook},
    park_person_clock, room_moves,
};

/// A part that lives a day. The root begins and ends each in the order it lists them, where the old day's flow named
/// every one of them. The lent things of a day's beginning are the part's own business and handed to its maker.
pub trait LivesADay {
    fn begin_day(&mut self, spec: &DaySpec);
    fn end_day(&mut self);
}

/// What the events do as a day ends, asked by `day-flow` while it settles the day. Implemented by the root over the
/// events' manager and who sends things to her. Replaces what `DayDirector.finish_day()` called of `EventManager`.
pub trait EndsTheEventsDay {
    /// She won and never came by the fire that had to burn: it is lit off her path, seen by nobody. `her` is where she
    /// stands.
    fn light_what_she_never_met(&mut self, her: Vec2);
    /// Every charge still running ends, cut short by the day, each told as its row counts it.
    fn end_the_charges_still_running(&mut self, told: &mut Vec<crate::Told>);
}

/// Written down, and nothing more.
#[derive(Clone, Debug, Default)]
pub struct FakeEventsDay {
    /// Where she stood at each call for the fire.
    pub lit_from: Vec<Vec2>,
    /// The lines the charges' end tells.
    pub tells: Vec<crate::Told>,
    pub charges_ended: u32,
}

impl EndsTheEventsDay for FakeEventsDay {
    fn light_what_she_never_met(&mut self, her: Vec2) {
        self.lit_from.push(her);
    }
    fn end_the_charges_still_running(&mut self, told: &mut Vec<crate::Told>) {
        self.charges_ended += 1;
        told.extend(self.tells.iter().cloned());
    }
}

/// The fronts of the houses, for a fire that burns in one, a neighbor who goes in and a van that stops before one.
/// Implemented by `houses`.
pub trait Fronts {
    /// The front behind `at`, no farther than `within`.
    fn front_behind(&self, at: Vec2, within: f64) -> Option<FrontNow>;
    /// The front whose door is on this tile's sidewalk.
    fn front_at(&self, tile: Cell) -> Option<FrontNow>;
    /// The front's parts, for a fire that is drawn on it.
    fn parts(&self, front: &FrontNow) -> FrontParts;
    /// The feet of every window above a ground floor, and of every door of a house: where a thing that falls out of a
    /// window or a neighbor who comes home may be.
    fn upper_windows(&self) -> &FrontPlaces;
    fn house_doors(&self) -> &FrontPlaces;
    /// The opening of every way in, for sacks that are put down beside none.
    fn doorways(&self) -> Vec<Rect>;
    /// The ground before every place of today whose sheet is whole in `posters`, on which no heap that stops her lies. **Asked
    /// of the run and not of what hangs**: a house whose wall fell this morning, or stands again, has other places than it was
    /// pasted by.
    fn sheet_ground(&self, posters: &facts::PosterState) -> Vec<Rect>;
    /// Of the fronts whose foot is at the height `wall`, the x of the way in nearest `near`, one each: a road that is dug up
    /// keeps a bridge before every one.
    fn ways_in_along(&self, wall: f64, near: f64) -> Vec<f64>;
    /// The way in of the house right north of this place on a sidewalk, on the door half a tile up it, the one nearest where a
    /// front has several: where a task at a house ends.
    fn way_in_behind(&self, sidewalk: Vec2) -> Option<Vec2>;
    /// Every house by its line that a crew may paste on, each with the places a sheet may hang today, from the west. A place
    /// before no sidewalk is not among them.
    fn walls_to_paste_on(&self) -> Vec<PasteWall>;
    /// The opening of her own door, without the light over it: she comes out of it and is seen in it alone until then.
    fn home_doorway(&self) -> Rect;
    /// Every wall that could fall into a street today, over every house that stands, by the street it would lie in: what
    /// shuts a street of the day is handed them, and lets some fall. Asked at the dawn of a day that may have one and of
    /// the escape.
    fn falls(&self, city: facts::CityNow<'_>) -> facts::FallPlaces;
}

/// The wall of one house as a crew that pastes sees it.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct PasteWall {
    pub house: u32,
    pub is_burnt: bool,
    pub places: Vec<PastePlace>,
}

/// One place a sheet may hang.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct PastePlace {
    /// The column of the front it hangs over, which names it on its house, and the sidewalk's tile before it, which names its
    /// sheet in the run. Over a wide tile two places can lie before one.
    pub column: i64,
    pub tile: Cell,
    /// Whether the resistance's sign may be sprayed there, and whether it is an open shop's glass, which holds one on the
    /// paper alone.
    pub takes_a_sign: bool,
    pub is_glass: bool,
}

/// The fronts as whoever pastes on them has them. Implemented by `houses`, lent to the poster walls.
pub trait Pasting: Fronts {
    /// What hangs on this house from now on, all of it.
    fn hang(&mut self, house: u32, hung: HungNow);
}

/// What hangs on one house, each by the column of the front it hangs over ([`PastePlace::column`]), in the order it is laid.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct HungNow {
    pub posters: Vec<(i64, facts::PosterCell)>,
    /// The tags whose paint lies over the sheet, or on bare wall, and those beneath a sheet.
    pub over: Vec<(i64, TagNow)>,
    pub under: Vec<(i64, TagNow)>,
    /// The neighbor was taken, whose face is then crossed out on the wanted notices.
    pub neighbor_was_taken: bool,
}

/// The parts of one front. Every place is from its foot, the west end of the wall's ground line, x to the east and y down the
/// screen; a part of the kit is told by its ground point.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct FrontParts {
    /// The foot itself, in the world.
    pub foot: Vec2,
    /// Each window: its column and floor, and its ground point.
    pub windows: Vec<(Cell, Vec2)>,
    /// Those that are two floors high, and those no flame comes out of.
    pub tall: Vec<Cell>,
    pub kept_from_fire: Vec<Cell>,
    /// The stretches of wall with nothing on them, each from where to where.
    pub open_wall: Vec<(f64, f64)>,
    /// The px of the wall's upper edge, and the rows of roof over it.
    pub head: f64,
    pub roof_rows: u32,
    /// What stands out of the wall: the picture's name and where it lies, whole. A fire escape alone does, and none is cut at
    /// the wall's end: it hangs over whole bays, and its pictures are narrower than them.
    pub standing_out: Vec<(&'static str, Rect)>,
    /// The windows with heavy stone round them or an entrance under them, which stays whole while they burn.
    pub in_stone: Vec<Cell>,
    /// Its door, a public building's portico or the entrance in its place, and each shop.
    pub entrance: Option<Vec2>,
    pub portico: Option<Vec2>,
    pub stone_entrance: Option<(rows::city_kit::Entrance, Vec2)>,
    pub shops: Vec<Vec2>,
    /// The cells of the roof its equipment stands on: the row over the wall's head, and where the cell begins.
    pub roof_units: Vec<(u32, f64)>,
}

impl FrontParts {
    /// Whether no equipment stands on this row of the roof between `west` and `east`.
    pub fn roof_is_free(&self, row: u32, west: f64, east: f64) -> bool {
        const TILE: f64 = base::tuning::TILE_SIZE as f64;
        self.roof_units
            .iter()
            .all(|(there, at)| *there != row || *at >= east || *at + TILE <= west)
    }
}

/// What is laid on the made city and what lies under it, as others ask for it. Implemented by `city-dressing`; the
/// street, the ground, the houses and the posters ask.
pub trait Dressing {
    /// Which piece of ground this tile is laid with on this day, by its number in [`rows::ground_tiles`].
    fn ground_of(&self, city: facts::CityNow<'_>, tile: Cell, day: u32) -> i64;
    /// The alley tiles where a pile of sacks lies on this day, which some rows are drawn to: the root hands them to the
    /// judge of a dawn ([`crate::JudgeAsk::sack_piles`]).
    fn alley_piles(&self, city: facts::CityNow<'_>, day: u32) -> Vec<Cell>;
    /// The day's litter and then its garbage, each as the picture's name and where it lies; nothing before the day is
    /// laid. **What is built into the sidewalks is not in it**: trees, lamps and the rest are asked of
    /// `facts::CityMap::fixtures()`.
    fn laid(&self) -> &[(&'static str, Vec2)];
    /// The heaps where `what` will stand are moved aside, and from now on nothing is laid there. A heap that is solid
    /// is written on `today` where it went and off it where it was, at once. The root calls it from
    /// [`crate::HoldsGround::make_way_for`], for every plan laid after dawn or moved and every thing that comes without
    /// one. `plans` is the day's list as it stands: a plan that is spent keeps no ground any more, and dawn's plans are
    /// the first of the list, in the order the day was laid with. **As a day begins and before its first plan is made,
    /// the root has yesterday's heaps taken away** (`city-dressing`'s `begin_the_day()`), which know yesterday's list
    /// only: from then until the day is laid, a plan told here moves nothing.
    fn make_way_for(
        &mut self,
        what: WhatComesToStand<'_>,
        plans: &dyn crate::DaysPlans,
        today: &mut facts::Today,
    );
    /// The tag on the front before this tile, and whether that front keeps bare.
    fn tag_at(&self, tile: Cell) -> Option<TagNow>;
    fn keeps_bare(&self, tile: Cell) -> bool;
    /// Whether a tag has its place on that front in this run, sprayed yet or not: on a shop's glass a sheet hangs under it
    /// from the first dawn on.
    fn has_a_tag_place(&self, tile: Cell) -> bool;
}

/// What comes to stand on ground where heaps may lie.
#[derive(Clone, Copy, Debug)]
pub enum WhatComesToStand<'a> {
    /// A plan of the day, by its number, so that whoever keeps it can ask later whether it is spent.
    Plan(facts::PlanId),
    /// A thing outside the day's plan, as it stands ([`facts::EventPlan::as_it_stands`]): it is never spent.
    WithNoPlan(&'a facts::EventPlan),
}

impl<'a> WhatComesToStand<'a> {
    /// The plan that says where it stands.
    pub fn plan(self, plans: &'a dyn crate::DaysPlans) -> &'a facts::EventPlan {
        match self {
            Self::Plan(id) => plans.plan(id),
            Self::WithNoPlan(plan) => plan,
        }
    }
}

/// A tag on a wall: its sign, which of its pictures, and how far along the wall it is moved.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct TagNow {
    pub sign: rows::GraffitiSign,
    pub picture: u32,
    pub shift: f64,
}

/// A city with one kind of ground and what a test lays on it.
#[derive(Clone, Debug, Default)]
pub struct FakeDressing {
    pub ground: i64,
    pub laid: Vec<(&'static str, Vec2)>,
    pub tags: Vec<(Cell, TagNow)>,
    /// The places that get no first sheet.
    pub bare: Vec<Cell>,
    pub piles: Vec<Cell>,
    /// Where each plan was placed that heaps gave way to.
    pub gave_way: Vec<Vec2>,
}

impl Dressing for FakeDressing {
    fn alley_piles(&self, _city: facts::CityNow<'_>, _day: u32) -> Vec<Cell> {
        self.piles.clone()
    }
    fn ground_of(&self, _city: facts::CityNow<'_>, _tile: Cell, _day: u32) -> i64 {
        self.ground
    }
    fn laid(&self) -> &[(&'static str, Vec2)] {
        &self.laid
    }
    fn make_way_for(
        &mut self,
        what: WhatComesToStand<'_>,
        plans: &dyn crate::DaysPlans,
        _today: &mut facts::Today,
    ) {
        self.gave_way.push(what.plan(plans).placed_at());
    }
    fn tag_at(&self, tile: Cell) -> Option<TagNow> {
        self.tags
            .iter()
            .find(|(at, _)| *at == tile)
            .map(|(_, tag)| *tag)
    }
    fn keeps_bare(&self, tile: Cell) -> bool {
        self.bare.contains(&tile)
    }
    fn has_a_tag_place(&self, tile: Cell) -> bool {
        self.keeps_bare(tile) || self.tags.iter().any(|(at, _)| *at == tile)
    }
}

/// The windows of a house as they were dealt, and who moves behind them. Implemented by `city-dressing`, asked by
/// `houses`.
pub trait Windows {
    /// Deals this house its rooms, as it is put up: what every other question here answers from. `draws` is the house's own
    /// stream, taken from here on.
    fn deal(&mut self, house: u32, asked: &WindowsAsk, draws: &mut Random);
    /// The one kind of bars its lowest windows have.
    fn cage(&self, house: u32) -> Cage;
    /// The windows somebody moves behind, in the order they were dealt; and what moves in this column, floor by floor, so
    /// that the house beside it, which is dealt next, shows something else.
    fn moving_windows(&self, house: u32) -> Vec<Cell>;
    fn moving_in_column(&self, house: u32, column: i32) -> Vec<(i32, room_moves::Kind)>;
    /// What was dealt to the window in this column and floor, by day or lit, as the kit lays it
    /// ([`rows::city_kit::window`]); `None` for a wall. The house compares it with the look the window has now, since only
    /// one that still shows its room moves.
    fn look_at(&self, house: u32, window: Cell, is_lit: bool) -> Option<WindowLook>;
    fn is_tall(&self, house: u32, window: Cell) -> bool;
    /// The window whose lamp this one shares.
    fn lights_with(&self, house: u32, window: Cell) -> Cell;
    /// What lies over this window now, `seconds` into the city's own time, by what moves in its room; `None` where the
    /// window is as the front has it. A loop is seen in a lit window alone. Where only the light goes on and off, the piece
    /// is the glass of the window's other look, so it hangs on `is_lit` too. Which kind moves there is
    /// [`Windows::moving_in_column`]. The piece is lent: a loop's pictures stand in the rows' own table and a light's
    /// glass is made with the deal, so nothing is made for a picture.
    fn mover_at(
        &self,
        house: u32,
        window: Cell,
        is_lit: bool,
        seconds: f64,
    ) -> Option<&room_moves::Piece>;
}

/// What a house has windows dealt for.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct WindowsAsk {
    pub columns: u32,
    pub floors: u32,
    /// Each window by its column and floor, and what may stand in it.
    pub windows: Vec<(Cell, WindowPlace)>,
    /// Whether anything may move in its rooms, which is dealt last. Not in the power station nor in the low house on a front
    /// yard, which have no rooms behind their front: nothing is drawn for it there.
    pub may_move: bool,
    /// What moves in the nearest column of the house to the west ([`Windows::moving_in_column`]).
    pub to_the_west: Vec<(i32, room_moves::Kind)>,
}

/// What a window may show.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum WindowPlace {
    /// Anything; nothing that stands out of the wall; and nothing at all, for one behind the landing of a fire escape.
    #[default]
    Open,
    Plain,
    BehindALanding,
}

/// How somebody who stands holds himself at this moment, for his picture: a value of what is seen of a thing, from which
/// its look picks the frame.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct StandsNow {
    pub breathes_out: bool,
    pub weight: StandsOn,
    pub looks: LooksTo,
    pub has_its_eyes_shut: bool,
}

/// Which leg carries him.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum StandsOn {
    #[default]
    Both,
    Left,
    Right,
}

/// Where his head is turned.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum LooksTo {
    #[default]
    Ahead,
    Left,
    Right,
}

/// How somebody who stands shifts about: he breathes, takes his weight from leg to leg, turns his head and blinks.
///
/// **Whoever owns the figure keeps one of these and takes it on each step**, and puts [`StandingMotion::now`] into what is
/// seen of it: a walker, an event, an officer of the cordon. It cannot be worked out from the clock and since when he
/// stands, since its draws go on from one stand to the next: how the second begins hangs on how long the first was. The
/// park's people move by a clock of their own. Replaces `src/world/standing_motion.gd`.
#[derive(Clone, Debug)]
pub struct StandingMotion {
    chance: Random,
    /// The blinks are drawn apart, so that they move nothing else.
    eyes_chance: Random,
    breath: f64,
    now: StandsNow,
    next_leg: StandsOn,
    next_side: LooksTo,
    /// Seconds until the next change of the breath, the weight, the head and the eyes.
    breath_in: f64,
    weight_in: f64,
    look_in: f64,
    eyes_in: f64,
    /// Whether he stood when he was last followed, and when that was.
    stood: bool,
    followed_to: f64,
    keeps_the_head_still: bool,
}

impl StandingMotion {
    /// The least somebody stands before the weight first goes to one leg, in seconds, so that a stop of a moment is only
    /// a stop.
    pub const STANDS_FIRST: f64 = 1.0;

    /// Somebody told apart from the others by this number, at the beginning of a stand. The same number gives the same
    /// breath and waits.
    pub fn of(number: i64) -> Self {
        let seeded = |word| {
            Random::new(hash::hash_list(&[
                Hashed::Whole(number),
                Hashed::Text(word),
            ]))
        };
        let mut chance = seeded("stands");
        let breath = between(&mut chance, park_person_clock::BREATH);
        let mut motion = Self {
            chance,
            // The eyes draw from a row of their own, so that whoever has none to be seen moves as if there were none.
            eyes_chance: seeded("blinks"),
            breath,
            now: StandsNow::default(),
            next_leg: StandsOn::Left,
            next_side: LooksTo::Left,
            breath_in: 0.0,
            weight_in: 0.0,
            look_in: 0.0,
            eyes_in: 0.0,
            stood: false,
            followed_to: 0.0,
            keeps_the_head_still: false,
        };
        motion.begin();
        motion
    }
    /// He stops here and stands from now on; the draws go on where the last stand left them.
    pub fn begin(&mut self) {
        self.now = StandsNow::default();
        self.next_leg = if self.chance.randf() < 0.5 {
            StandsOn::Left
        } else {
            StandsOn::Right
        };
        self.next_side = if self.chance.randf() < 0.5 {
            LooksTo::Left
        } else {
            LooksTo::Right
        };
        self.breath_in = self
            .chance
            .randf_range(0.0, self.breath * park_person_clock::BREATH_IN_SHARE);
        self.weight_in = self
            .chance
            .randf_range(Self::STANDS_FIRST, park_person_clock::ON_ONE_LEG.y());
        self.eyes_in = self.until_the_next_blink();
        // Past the time somebody stops for her, or whoever lets her pass would look round as she does.
        self.look_in = self.chance.randf_range(
            tuning::BUMP_STEP_ASIDE_TIME,
            park_person_clock::BETWEEN_TURNS.y(),
        );
    }
    /// So many seconds of a stand go by. Whether anything of it changed.
    pub fn run_on(&mut self, seconds: f64) -> bool {
        self.breath_in -= seconds;
        self.weight_in -= seconds;
        self.look_in -= seconds;
        self.eyes_in -= seconds;
        let next = minf(
            minf(self.breath_in, self.weight_in),
            minf(self.look_in, self.eyes_in),
        );
        if next > 0.0 {
            return false;
        }
        while self.breath_in <= 0.0 {
            self.now.breathes_out = !self.now.breathes_out;
            let share = if self.now.breathes_out {
                1.0 - park_person_clock::BREATH_IN_SHARE
            } else {
                park_person_clock::BREATH_IN_SHARE
            };
            self.breath_in += self.breath * share;
        }
        while self.weight_in <= 0.0 {
            self.shift_the_weight();
        }
        while self.look_in <= 0.0 {
            self.turn_the_head();
        }
        while self.eyes_in <= 0.0 {
            self.now.has_its_eyes_shut = !self.now.has_its_eyes_shut;
            self.eyes_in += if self.now.has_its_eyes_shut {
                park_person_clock::BLINK
            } else {
                self.until_the_next_blink() - park_person_clock::BLINK
            };
        }
        true
    }
    /// It is `now` on his owner's clock and he stands or does not: he begins a stand, or the time since he was last
    /// followed goes by. Whether anything of it changed.
    pub fn follow(&mut self, stands: bool, now: f64) -> bool {
        let mut changed = false;
        if stands && self.stood {
            changed = self.run_on(maxf(now - self.followed_to, 0.0));
        } else if stands {
            self.begin();
            changed = true;
        }
        self.stood = stands;
        self.followed_to = now;
        changed
    }
    /// He looks at her and not about.
    pub fn keep_the_head_still(&mut self, is_kept: bool) {
        self.keeps_the_head_still = is_kept;
    }
    pub fn now(&self) -> StandsNow {
        let looks = if self.keeps_the_head_still {
            LooksTo::Ahead
        } else {
            self.now.looks
        };
        StandsNow { looks, ..self.now }
    }

    fn until_the_next_blink(&mut self) -> f64 {
        between(&mut self.eyes_chance, park_person_clock::BETWEEN_BLINKS)
    }
    /// Onto one leg, and from it to the other by way of both.
    fn shift_the_weight(&mut self) {
        if self.now.weight != StandsOn::Both {
            self.now.weight = StandsOn::Both;
            self.weight_in += park_person_clock::ON_BOTH_LEGS;
            return;
        }
        self.now.weight = self.next_leg;
        self.next_leg = match self.now.weight {
            StandsOn::Left => StandsOn::Right,
            StandsOn::Right | StandsOn::Both => StandsOn::Left,
        };
        self.weight_in += between(&mut self.chance, park_person_clock::ON_ONE_LEG);
    }
    /// To one side and back ahead, the next time to the other.
    fn turn_the_head(&mut self) {
        if self.now.looks != LooksTo::Ahead {
            self.now.looks = LooksTo::Ahead;
            self.look_in += between(&mut self.chance, park_person_clock::BETWEEN_TURNS);
            return;
        }
        self.now.looks = self.next_side;
        self.next_side = match self.now.looks {
            LooksTo::Left => LooksTo::Right,
            LooksTo::Right | LooksTo::Ahead => LooksTo::Left,
        };
        self.look_in += between(&mut self.chance, park_person_clock::HELD_TURN);
    }
}

/// A wait between the two ends of a pair.
fn between(chance: &mut Random, ends: Vec2) -> f64 {
    chance.randf_range(ends.x(), ends.y())
}

/// The lessons' routes of the first days, by the walk a day has. Implemented by `routes`; asked where a day is dressed
/// before its own route is chosen.
pub trait LessonRoutes {
    fn route_for(&self, walk: rows::day_spec::TutorialWalk) -> Option<&facts::TutorialRoute>;
}

/// The way of the escape, and the building's plan. Implemented by `escape-building`, asked by the planner of a day.
pub trait PlansTheEscape {
    /// The city's stretch of the escape as a day is planned round it: what the planner puts into
    /// [`facts::DayWalk::Escape`] and hands to the seals and the events.
    fn walk_through_the_city(&self, city: facts::CityNow<'_>) -> facts::EscapeWalk;
    /// What stands in the building.
    fn plans_of_the_building(&self, rows: &rows::EventCatalogue) -> Vec<facts::EventPlan>;
}

/// The day as the screens, the log and the counts read it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct DayNow {
    pub day: u32,
    pub phase: base::DayPhase,
    pub is_running: bool,
    pub seconds_left: f64,
    pub seconds_total: f64,
    pub exit_taken: Option<base::CityExit>,
}

/// The day's task as others read it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ResistanceNow {
    pub step: Option<u32>,
    /// Where she has to go for it, and how far she is in what she does there, 0 to 1.
    pub contact: Option<Vec2>,
    pub share_done: f64,
}

/// The keys and the touch buttons as the screens read them.
#[derive(Clone, Debug, PartialEq)]
pub struct ControlsNow {
    pub is_a_joystick: bool,
    pub is_left_handed: bool,
    /// The ground of the screen the buttons cover.
    pub covered: Vec<Rect>,
}

/// One front as others need it.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FrontNow {
    /// The house, by its line in the city's list, and which side of it this is, one of the four.
    pub house: u32,
    pub side: Cell,
    pub wall: Rect,
    /// The door's sill, and the way in.
    pub door: Vec2,
    pub inward: Vec2,
    pub floors: u32,
}

/// What is asked of the house fronts from outside, put on a list and carried out by `houses`
/// ([`crate::StepPart::FrontOrders`]). A fire that burns is no order: the event draws its flames over the front
/// ([`Fronts::parts`]), and what is left of it is a scar of the run.
#[derive(Clone, Copy, Debug, PartialEq)]
pub enum FrontOrder {
    /// Every house of this block shows what the run makes of the block now: lived in, boarded up or burnt out. The
    /// resistance gives it where a market is shut.
    PresentBlock(Cell),
    /// The front behind each scar a fire left is burnt from now on. The day gives it as it begins, the resistance after a
    /// fire of its own.
    ShowTheBurnt,
    /// Her own door is sealed from now on, open or shut: the raid.
    SealHomeDoor,
    /// Her own door stands open or shut. The scene that leads her out of it and in again gives it.
    HomeDoor { is_open: bool },
    /// The neighbor's window nearest her door is boarded up, once. The resistance gives it as a day of the last ones begins.
    BoardNeighborWindow,
    /// Every house that lost a wall is whole again. Each dawn gives it before the walls that lie in the streets of its day,
    /// on a day that has none, too.
    StandWhole,
    /// The house of this wall shows itself without it from now on, broken open where it stood; what is solid of it stays.
    /// A dawn gives it for each of [`facts::FallPlaces::fallen`].
    LoseAWall(rows::WallFall),
}

/// The street lamps' one switch, read by whatever draws a lamp.
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct LampsNow {
    /// The city has power.
    pub has_power: bool,
    /// How strong the light on the ground is, 0 to 1; the glass burns wherever it is over 0.
    pub strength: f64,
}

/// The way through the park round the cordon, kept as more of it is shut. Implemented by `the-cordon`, asked by
/// `resistance`. Replaces `src/resistance/kept_walk_field.gd` as asked from outside.
pub trait KeptWalk {
    fn forget(&mut self);
    /// Tiles from the door, by the map's own numbering of tiles; -1 where none lead.
    fn lay(&mut self, city: facts::CityNow<'_>, door: Cell, shut: &[Cell]) -> &[i32];
    /// As above from every tile round `ground`.
    fn outside(&mut self, city: facts::CityNow<'_>, ground: CellRect, shut: &[Cell]) -> &[i32];
}

/// The cordon as the resistance commands it. Implemented by `the-cordon`; the root holds it and lends it to the
/// resistance for its step.
pub trait Cordon {
    /// It is to go up round the park of this block, the one before having come down; its officers set out in the next step,
    /// from out of her sight. `day_shut` is what the day keeps shut.
    fn go_up(&mut self, city: facts::CityNow<'_>, park: Cell, day_shut: &[Cell]);
    /// Its step, taken inside the resistance's: the officers walk, lay their tape, bring people out and leave, and once
    /// everybody she could be caught by is out the last gap is closed. Tape is written on the ground at once, each stretch
    /// as its own body. Where she is shut in, the day's loss is told ([`crate::Told::HardFail`]).
    fn step(&mut self, delta: f64, around: &mut crate::AroundHer<'_>, folk: &mut dyn ParkFolk);
    /// It is gone, its tape off the ground and its officers off the day's list of who stands where, which lasts longer than
    /// a day.
    fn come_down(&mut self, today: &mut facts::Today, moves: &mut facts::Moves);
    /// Whether every stretch is taped.
    fn is_closed(&self) -> bool;
    /// What its look draws from.
    fn seen(&self) -> &CordonSeen;
    /// Whether it lets nobody through at `at`.
    fn shuts(&self, at: Vec2) -> bool;
    /// Whether everybody it wanted out of the park is out.
    fn is_empty_of_people(&self) -> bool;
}

/// What the cordon is drawn from: its tapes, its poles, its officers, and the people who walk out. Everything is in the
/// order it is made in: a number on one of these lists stands for the thing on it.
#[derive(Clone, Debug, Default, PartialEq)]
pub struct CordonSeen {
    /// Each stretch that is taped, from where to where.
    pub tapes: Vec<(Vec2, Vec2)>,
    /// The tape that is still loose, while any of it shows.
    pub ribbons: Vec<CordonRibbonSeen>,
    pub poles: Vec<CordonPoleSeen>,
    /// Those who are still out; a ribbon to a hand names one of them.
    pub officers: Vec<CordonOfficerSeen>,
    pub leavers: Vec<CordonLeaverSeen>,
}

/// One officer of the cordon.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CordonOfficerSeen {
    pub place_before: Vec2,
    pub place: Vec2,
    /// The way of eight he is drawn in ([`base::eight_direction`]): one who carries the poles keeps to the four sides.
    pub way: u8,
    pub travelled: f64,
    /// What the last step covered of it.
    pub covered_last_step: f64,
    /// How he holds himself where he stands, `None` while he walks.
    pub stands: Option<StandsNow>,
    /// The poles under the arm of one who puts up the barrier, `None` for one with free hands.
    pub carries: Option<CordonCarries>,
}

/// The bundle and the arm of an officer who puts up the barrier.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct CordonCarries {
    /// Whether the line he tapes is at his right.
    pub is_right: bool,
    /// Which of the arm's seven pictures it is in: 0 empty at his side, 6 with the next pole there.
    pub arm: u8,
}

/// One pole of the barrier.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CordonPoleSeen {
    /// Where it stands, or will.
    pub place: Vec2,
    /// Its fall from his hand, `None` once it stands.
    pub falls: Option<CordonFall>,
}

/// A pole on its way down.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CordonFall {
    pub lasts: f64,
    pub since: f64,
    /// The officer's hand as he let go.
    pub from: CordonHandSeen,
}

/// An officer as he let a pole go, from which where his hand was is read ([`HandPlaces`]).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CordonHandSeen {
    /// Where he stood.
    pub place: Vec2,
    pub carries: CordonCarries,
    pub way: u8,
    /// The ground he had covered, `None` where he stood.
    pub walked: Option<f64>,
}

/// Tape that is loose: from a pole to another, or to an officer's hand.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct CordonRibbonSeen {
    /// The pole it runs from, a number on [`CordonSeen::poles`].
    pub from: usize,
    pub to: CordonRibbonEnd,
    /// How far out from its pole, 0 to 1.
    pub out: f64,
    /// How far sunk to the ground, 0 to 1.
    pub sunk: f64,
    /// Whether it is handed across the open gap, its far end on the ground until it is there.
    pub lies: bool,
    /// Whether the stretch goes across the screen, where the far end is a hand.
    pub is_across: bool,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum CordonRibbonEnd {
    /// A number on [`CordonSeen::poles`].
    Pole(usize),
    /// A number on [`CordonSeen::officers`].
    Hand(usize),
}

/// One of the park's people walking out.
#[derive(Clone, Debug, PartialEq)]
pub struct CordonLeaverSeen {
    pub who: ParkPersonSeen,
    /// The roll a grown-up's walk is picked by, the crowd's [`crate::CrowdSeen::dress`].
    pub dress: i64,
}

/// A cordon that is closed as soon as it steps, and counts its steps.
#[derive(Clone, Debug, Default)]
pub struct FakeCordon {
    pub round: Option<Cell>,
    pub steps: u32,
    pub seen: CordonSeen,
}

impl Cordon for FakeCordon {
    fn go_up(&mut self, _city: facts::CityNow<'_>, park: Cell, _day_shut: &[Cell]) {
        self.round = Some(park);
        self.steps = 0;
    }
    fn step(&mut self, _: f64, _around: &mut crate::AroundHer<'_>, _folk: &mut dyn ParkFolk) {
        self.steps += 1;
    }
    fn come_down(&mut self, _today: &mut facts::Today, _moves: &mut facts::Moves) {
        self.round = None;
    }
    fn is_closed(&self) -> bool {
        self.round.is_some() && self.steps > 0
    }
    fn seen(&self) -> &CordonSeen {
        &self.seen
    }
    fn shuts(&self, _at: Vec2) -> bool {
        false
    }
    fn is_empty_of_people(&self) -> bool {
        self.is_closed()
    }
}

/// Who is in a park. Implemented by `park-people`; asked by `the-cordon`, which sends them home, and by `street-things`, which
/// draws the benches and the swings nobody is on.
pub trait ParkFolk {
    /// Those on `ground`: number and place.
    fn people_on(&self, ground: CellRect) -> Vec<(u32, Vec2)>;
    /// The seats people came to this morning, each by the place of who sits there: a bench's own, a swing's
    /// `facts::Playground::seat_at()`. A bench among them is not drawn where it stands, nor is that seat of the swings, since
    /// the picture of who sits there has it, and keeps it once they have got up.
    fn seats_taken(&self) -> Vec<Vec2>;
    /// In how many seconds, `after` at the soonest, this one may get up: `after` for all but who swings, who sits on until the
    /// seat hangs straight down.
    fn gets_up_in(&self, person: u32, after: f64) -> f64;
    /// This one leaves its place and is the asker's to move from here on; what its picture is made from comes with it.
    fn take(&mut self, person: u32) -> Option<ParkPersonSeen>;
}

/// What the picture of somebody in a park is made from, from the moment they are taken from their place
/// ([`ParkFolk::take`]). `the-cordon` keeps this value for each it walks out and carries it on in each of its steps.
/// `park-people` draws a child from it ([`CordonLeaverSeen::who`]) and keeps nothing, so all that goes on from step to
/// step is in here.
#[derive(Clone, Debug, PartialEq)]
pub struct ParkPersonSeen {
    /// Where the last step began, the place itself as they are taken: a picture between two steps lies between the two.
    pub place_before: Vec2,
    pub place: Vec2,
    /// The way they are shown turned, which is not the way the last step went: one of the eight
    /// ([`base::eight_direction::way`]), south as they are taken. After each step that covers more than 0.01 px the mover
    /// holds it by [`base::eight_direction::update`], from `nearest(facing)` with `(place - place_before).normalized()`
    /// and 0.0, so that who turns is drawn the old way until the step's way is 5 degrees past the border. After any other
    /// step it stays.
    pub facing: Vec2,
    /// Which figure, in which coat, doing what.
    pub figure: &'static str,
    /// A child walks as it is drawn at play, a grown one as the crowd does.
    pub is_a_child: bool,
    pub coat: base::Color,
    /// As they are taken, the pose they were in; then "walks" after a step that covers more than 0.01 px and "stands"
    /// after any other.
    pub doing: &'static str,
    /// The ground their walk has covered, in px, which its stride is read from: 0 as they are taken, then the sum of
    /// `place_before.distance_to(place)` over the steps that cover more than 0.01 px. It stays while they stand.
    pub clock: f64,
}

/// Where the hand of the officer who puts up the barrier is on his pictures, a table made with the sheets. Asked by
/// whoever draws what he carries. `arm` is the arm's picture, its side, way and state (`left_north_held000`).
pub trait HandPlaces {
    /// Where the upper left corner of the arm's picture lies, from the officer's place.
    fn corner(&self, arm: &str) -> Vec2;
    /// Where the hand is from there, in the walking frame `frame`, and in 32 the one he stands in.
    fn hand(&self, arm: &str, frame: u32) -> Vec2;
}

/// The screen a picture is laid out on.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ScreenFit {
    /// The window in px.
    pub window: Vec2,
    /// The layout is turned by a quarter, on a phone held upright.
    pub is_turned: bool,
    pub has_touch: bool,
}

impl ScreenFit {
    /// How the game lies on a window of this size: turned on a device with a touchscreen whose window is upright.
    pub fn of(window: Vec2, has_touch: bool) -> Self {
        Self {
            window,
            is_turned: base::screen::wants_rotation(window, has_touch),
            has_touch,
        }
    }

    /// The box the game is laid out in, as it is presented: 1280 by 720, or 720 by 1280 while turned.
    pub fn presented(self) -> Vec2 {
        if self.is_turned {
            base::screen::ROTATED_SIZE
        } else {
            base::screen::DESIGN_SIZE
        }
    }

    /// Where that box lies on the window, in its px: as large as fits with its shape kept, in the middle, black at the
    /// sides (the old game's `window/stretch/aspect` of `keep`). Whole px, as the engine lays it (`Window::_update_viewport_size()`).
    pub fn on_the_window(self) -> Rect {
        let (window, asked) = (self.window, self.presented());
        if window.x() < 1.0 || window.y() < 1.0 {
            return Rect::default();
        }
        let (asked_shape, shape) = (asked.x() / asked.y(), window.x() / window.y());
        let size = if base::floats::is_equal_approx(asked_shape, shape) {
            window
        } else if asked_shape < shape {
            Vec2::new(window.y() * asked_shape, window.y())
        } else {
            Vec2::new(window.x(), window.x() / asked_shape)
        };
        let size = size.floor();
        Rect::at(((window - size) / 2.0).round(), size)
    }

    /// A place on the window, in its px, in the box as it is presented. What lies beside the box comes out beside it.
    pub fn to_presented(self, on_the_window: Vec2) -> Vec2 {
        let lies = self.on_the_window();
        if !lies.has_area() {
            return Vec2::ZERO;
        }
        // The engine's transform turned round, each number in 32 bits.
        let large = self.presented();
        let (across, down) = (lies.size.x / large.x, lies.size.y / large.y);
        let whole = 1.0 / (across * down);
        let (across, down) = (down * whole, across * whole);
        Vec2 {
            x: across * on_the_window.x + across * -lies.position.x,
            y: down * on_the_window.y + down * -lies.position.y,
        }
    }
}

/// The browser's store. Implemented by the shell. What is written is there for the next call at once; whether the
/// browser kept it is told later ([`crate::Told::SaveSettled`]).
pub trait Store {
    fn read(&self, key: &str) -> Option<String>;
    fn write(&mut self, key: &str, text: &str);
    fn delete(&mut self, key: &str);
}

/// Where a new run's seed comes from, the one thing of a game that no seed says. Implemented by the shell, by the
/// browser's own chance; the same number each time in a test, so that nothing that is compared depends on it.
pub trait Chance {
    /// A number of 32 bits, each as likely as another, as the old game drew its seeds.
    fn draw(&mut self) -> u32;
}

/// A chance that always comes to the same.
#[derive(Clone, Debug, Default)]
pub struct FakeChance {
    pub comes_to: u32,
}

impl Chance for FakeChance {
    fn draw(&mut self) -> u32 {
        self.comes_to
    }
}

/// The page's own counts and pictures. Implemented by the shell; nothing it does or fails to do reaches the game.
pub trait Page {
    /// Sends a count by its name.
    fn count(&mut self, name: &str);
    /// Whether the page's counter is there to be handed a count. It loads in its own time, so the answer can change from
    /// one picture to the next.
    fn has_the_counter(&self) -> bool;
    /// Keeps a line of the run log.
    fn log(&mut self, line: &str);
    /// Asks for the picture on the screen under this name, for the log.
    fn keep_the_picture(&mut self, name: &str);
    /// Keeps `text` as a file under this name, beside the pictures: what a sequence of them was, when each was taken.
    fn keep_the_file(&mut self, name: &str, text: &str);
    /// The page's start has come this far. Where the page's address asked for the seconds of its start
    /// ([`rows::RunConfig::asks_for_start_times`]), the shell reads its clock, shows the line and takes it away; else it
    /// reads none. The root says it, in the order of [`StartMoment`].
    fn start_comes_to(&mut self, moment: StartMoment);
}

/// The moments of a page's start by which the old game's and the new one's are compared (docs/TELEMETRY.md, "The page's
/// start, in seconds"). Those of the page's first start alone count.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum StartMoment {
    /// The run's city is made and its scene built, and the day is not yet planned. A start that makes no city, the escape
    /// gone on with in its building, never says it.
    CityStands,
    /// The start's work is done and what opens play is up: she could walk from the next picture drawn.
    SheCanWalkFromTheNextPicture,
    /// The first start is over, however it was left: play is asked for, her walk begins, or the scene is made again. The
    /// line goes and never comes again, and none comes up if the picture it waits for is still to be drawn. Said again, it
    /// does nothing.
    IsOver,
}

/// Fronts that are given, with one list of places for doors and windows.
#[derive(Clone, Debug, Default)]
pub struct FakeFronts {
    pub fronts: Vec<(FrontNow, FrontParts)>,
    /// What [`Fronts::way_in_behind`] answers wherever it is asked, for a wide house whose way in is far along it.
    pub way_in: Option<Vec2>,
    pub places: Option<FrontPlaces>,
    pub home: Rect,
    pub falls: facts::FallPlaces,
    /// The walls a crew may paste on, and what was hung on which house, in the order it was.
    pub walls: Vec<PasteWall>,
    pub hung: Vec<(u32, HungNow)>,
}

impl Pasting for FakeFronts {
    fn hang(&mut self, house: u32, hung: HungNow) {
        self.hung.push((house, hung));
    }
}

impl Fronts for FakeFronts {
    fn upper_windows(&self) -> &FrontPlaces {
        self.places.as_ref().expect("given to this fake")
    }
    fn house_doors(&self) -> &FrontPlaces {
        self.places.as_ref().expect("given to this fake")
    }
    fn falls(&self, _city: facts::CityNow<'_>) -> facts::FallPlaces {
        self.falls.clone()
    }
    fn doorways(&self) -> Vec<Rect> {
        vec![self.home]
    }
    fn sheet_ground(&self, _posters: &facts::PosterState) -> Vec<Rect> {
        Vec::new()
    }
    fn ways_in_along(&self, wall: f64, _near: f64) -> Vec<f64> {
        let on_it = |front: &&(FrontNow, FrontParts)| (front.0.door.y() - wall).abs() < 2.0;
        let fronts = self.fronts.iter().filter(on_it);
        fronts.map(|(front, _)| front.door.x()).collect()
    }
    fn home_doorway(&self) -> Rect {
        self.home
    }
    fn way_in_behind(&self, sidewalk: Vec2) -> Option<Vec2> {
        if self.way_in.is_some() {
            return self.way_in;
        }
        let mut fronts = self.fronts.iter().map(|(front, _)| front);
        fronts
            .find(|front| (front.door.x() - sidewalk.x()).abs() < 16.0)
            .map(|front| front.door)
    }
    fn walls_to_paste_on(&self) -> Vec<PasteWall> {
        self.walls.clone()
    }
    fn front_behind(&self, at: Vec2, within: f64) -> Option<FrontNow> {
        let fronts = self.fronts.iter().map(|(front, _)| *front);
        let near = fronts.filter(|front| front.door.distance_to(at) <= within);
        near.min_by(|one, other| {
            let (one, other) = (one.door.distance_to(at), other.door.distance_to(at));
            one.total_cmp(&other)
        })
    }
    fn front_at(&self, tile: Cell) -> Option<FrontNow> {
        const TILE: f64 = base::tuning::TILE_SIZE as f64;
        let mut fronts = self.fronts.iter().map(|(front, _)| *front);
        fronts.find(|front| {
            let before = front.door - front.inward * (TILE / 2.0);
            Vec2::new(before.x() / TILE, before.y() / TILE)
                .floor()
                .to_cell()
                == tile
        })
    }
    fn parts(&self, front: &FrontNow) -> FrontParts {
        let its = self.fronts.iter().find(|(here, _)| here == front);
        its.map(|(_, parts)| parts.clone()).unwrap_or_default()
    }
}

/// A first day and windows with nothing to them.
#[derive(Clone, Copy, Debug, Default)]
pub struct FakeStill;

impl Windows for FakeStill {
    fn deal(&mut self, _house: u32, _asked: &WindowsAsk, _draws: &mut Random) {}
    fn cage(&self, _house: u32) -> Cage {
        Cage::Box
    }
    fn moving_windows(&self, _house: u32) -> Vec<Cell> {
        Vec::new()
    }
    fn moving_in_column(&self, _house: u32, _column: i32) -> Vec<(i32, room_moves::Kind)> {
        Vec::new()
    }
    fn look_at(&self, _house: u32, _window: Cell, _is_lit: bool) -> Option<WindowLook> {
        None
    }
    fn is_tall(&self, _house: u32, _window: Cell) -> bool {
        false
    }
    fn lights_with(&self, _house: u32, window: Cell) -> Cell {
        window
    }
    fn mover_at(
        &self,
        _house: u32,
        _window: Cell,
        _is_lit: bool,
        _seconds: f64,
    ) -> Option<&room_moves::Piece> {
        None
    }
}

impl LessonRoutes for FakeStill {
    fn route_for(&self, _walk: rows::day_spec::TutorialWalk) -> Option<&facts::TutorialRoute> {
        None
    }
}

impl PlansTheEscape for FakeStill {
    fn walk_through_the_city(&self, _city: facts::CityNow<'_>) -> facts::EscapeWalk {
        facts::EscapeWalk {
            streets: Vec::new(),
            tiles: base::OrderedSet::new(),
            street_tiles: base::OrderedSet::new(),
            end_tiles: base::OrderedSet::new(),
            starts_in: None,
            start: Vec2::INF,
            ends: Vec::new(),
            corridor: None,
        }
    }
    fn plans_of_the_building(&self, _rows: &rows::EventCatalogue) -> Vec<facts::EventPlan> {
        Vec::new()
    }
}

/// A store that keeps what it is given.
#[derive(Clone, Debug, Default)]
pub struct FakeStore(pub Vec<(String, String)>);

impl Store for FakeStore {
    fn read(&self, key: &str) -> Option<String> {
        self.0
            .iter()
            .find(|(kept, _)| kept == key)
            .map(|(_, text)| text.clone())
    }
    fn write(&mut self, key: &str, text: &str) {
        self.delete(key);
        self.0.push((key.to_owned(), text.to_owned()));
    }
    fn delete(&mut self, key: &str) {
        self.0.retain(|(kept, _)| kept != key);
    }
}

/// A page that writes down what it is given.
#[derive(Clone, Debug, Default)]
pub struct FakePage {
    /// The counter's script has not loaded.
    pub counter_is_missing: bool,
    pub counts: Vec<String>,
    pub lines: Vec<String>,
    pub pictures: Vec<String>,
    pub files: Vec<(String, String)>,
    pub start: Vec<StartMoment>,
}

impl Page for FakePage {
    fn count(&mut self, name: &str) {
        self.counts.push(name.to_owned());
    }
    fn has_the_counter(&self) -> bool {
        !self.counter_is_missing
    }
    fn log(&mut self, line: &str) {
        self.lines.push(line.to_owned());
    }
    fn keep_the_picture(&mut self, name: &str) {
        self.pictures.push(name.to_owned());
    }
    fn keep_the_file(&mut self, name: &str, text: &str) {
        self.files.push((name.to_owned(), text.to_owned()));
    }
    fn start_comes_to(&mut self, moment: StartMoment) {
        self.start.push(moment);
    }
}

/// A park and a kept way that are what they are told to be.
#[derive(Clone, Debug, Default)]
pub struct FakePark {
    pub people: Vec<(u32, ParkPersonSeen)>,
    pub seats: Vec<Vec2>,
    /// How long after they are told each of them gets up.
    pub sits_on: f64,
    pub lengths: Vec<i32>,
    pub laid: Vec<(Cell, Vec<Cell>)>,
}

impl ParkFolk for FakePark {
    fn people_on(&self, ground: CellRect) -> Vec<(u32, Vec2)> {
        const TILE: f64 = base::tuning::TILE_SIZE as f64;
        let is_on = |at: Vec2| {
            let tile = Vec2::new(at.x() / TILE, at.y() / TILE).floor().to_cell();
            ground.has_cell(tile)
        };
        let all = self
            .people
            .iter()
            .map(|(person, seen)| (*person, seen.place));
        all.filter(|(_, at)| is_on(*at)).collect()
    }
    fn seats_taken(&self) -> Vec<Vec2> {
        self.seats.clone()
    }
    fn gets_up_in(&self, _person: u32, after: f64) -> f64 {
        after + self.sits_on
    }
    fn take(&mut self, person: u32) -> Option<ParkPersonSeen> {
        let line = self.people.iter().position(|(here, _)| *here == person)?;
        Some(self.people.remove(line).1)
    }
}

impl KeptWalk for FakePark {
    fn forget(&mut self) {
        self.laid.clear();
    }
    fn lay(&mut self, _city: facts::CityNow<'_>, door: Cell, shut: &[Cell]) -> &[i32] {
        self.laid.push((door, shut.to_vec()));
        &self.lengths
    }
    fn outside(&mut self, city: facts::CityNow<'_>, ground: CellRect, shut: &[Cell]) -> &[i32] {
        self.lay(city, ground.position, shut)
    }
}

/// Hands at one place.
#[derive(Clone, Copy, Debug, Default)]
pub struct FakeHands(pub Vec2);

impl HandPlaces for FakeHands {
    fn corner(&self, _arm: &str) -> Vec2 {
        self.0
    }
    fn hand(&self, _arm: &str, _frame: u32) -> Vec2 {
        self.0
    }
}

/// A part whose days are written down.
#[derive(Clone, Debug, Default)]
pub struct FakeDays {
    pub begun: Vec<DaySpec>,
    pub ended: u32,
}

impl LivesADay for FakeDays {
    fn begin_day(&mut self, spec: &DaySpec) {
        self.begun.push(spec.clone());
    }
    fn end_day(&mut self) {
        self.ended += 1;
    }
}

#[cfg(test)]
mod tests;
