//! **The lessons a tutorial route teaches, as data**: for each of the run's two laid walks
//! (`DaySpec::TutorialWalk`) which lesson stands on which of its lesson streets, and the table of rows the dawn
//! stands on the route (`DawnTutorial`), each a row, a lesson street by its index along the walk, a sidewalk of
//! that street and where along it the offers start. A route is built with its walk's layout
//! (`TutorialRoute::on()`) and answers a lesson's street only for a lesson its layout has, so a second walk of
//! five streets never has day 1's lessons counted onto it.
//!
//! **Day 1's layout** is the progression the player gave *(gentle-owl #1253; what stands first, grassy-pelican
//! #2812)*: on its four lesson streets (2) a van that shuts her sidewalk is street 0's, (3) the dog walker's is
//! street 1's, (4) crossing with cars is street 2's and (6) timing the yeller street 3's, the last before the
//! park. (5), crossing where no van says to, as the ordinary traffic comes in, is the junction at the far end
//! of (4)'s street, not a street. The crossing with no cars is (2)'s: at (4)'s one car at a time comes, and the
//! others past its street (the old `CarFreeStart`). **Each of the four stands on the sidewalk she comes onto
//! its street by, and the route's line crosses there** (`TAKES_THE_SIDEWALK_SHE_COMES_BY`): a player who keeps
//! to her sidewalk meets every lesson on it, and one who does what the thoughts ask walks the line (inbox
//! #2578: the obstacle stands on her side, so that she has to act). **Day 2's layout** is on the same four
//! lesson streets and teaches more *(minty-dolphin #834, the player: "we can teach multiple things in a day if
//! we make things progressively harder")*: a pinch on her own sidewalk (street 1), the crossing with cars
//! (street 2), the loud car accident in the mouth of the street straight on at the bend (a seal, not a row),
//! and no row on the street before the park or on the street after it. *Proposed, not asked for:* the two rows,
//! the streets they take and the bend are the design's picks (design section 7; the record
//! merry-lark-mossy-plover).
//!
//! Replaces `src/events/data/tutorial_lessons.gd`.

use crate::day_spec;
use base::OrderedMap;

#[cfg(test)]
mod tests;

/// The lessons along a route, numbered as the progression numbers them: (1) get to the park is the walk itself,
/// then (2) a shut sidewalk, answered on the other one with no cars about, (3) a noise source with little room,
/// (4) crossing the road with cars, (5) crossing once more with no van to send her, and (6) timing the yeller. Day 2's own are (7) a
/// pinch on her sidewalk she squeezes past and (8) crossing where the cars drive, at the start of a street
/// whose arrival sidewalk a row shuts, as (4) does. Each stands on a lesson street of its own
/// (`Layout::street_of()`) but day 1's (5), which is a junction: the far end of (4)'s street, where the line
/// crosses a carriageway again.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Lesson {
    AShutSidewalk = 2,
    NoiseWithLessRoom = 3,
    CrossingWithCars = 4,
    CrossingWithNoVan = 5,
    TimingTheYeller = 6,
    APinchOnHerSidewalk = 7,
    CrossingInTraffic = 8,
}

/// Which sidewalk of a lesson street a row stands on: the one the line walks, or the one across the carriageway
/// from it, which is the one she comes by where the line crosses (above).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Sidewalk {
    Line,
    Far,
}

/// Where along its sidewalk a row's offers start, nearest first: at the middle, or at the junction box she
/// comes onto the street by.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum From {
    Middle,
    ArrivalBox,
}

/// The lessons whose obstacle takes the sidewalk she comes onto the street by, so that the line crosses that
/// street where she comes onto it (`TutorialRoute`): the two vans, the dog walker, the man who shouts, and day
/// 2's repair crew. Day 2's pinch is squeezed past and moves nobody.
pub const TAKES_THE_SIDEWALK_SHE_COMES_BY: &[Lesson] = &[
    Lesson::AShutSidewalk,
    Lesson::NoiseWithLessRoom,
    Lesson::CrossingWithCars,
    Lesson::TimingTheYeller,
    Lesson::CrossingInTraffic,
];

/// The row that teaches (7), a cart at the curb of her sidewalk: a pinch she squeezes past on the building
/// side, not a wall.
pub const A_PINCH: &str = "food_cart";

/// The row that shuts the sidewalk she arrives toward for (8), so she crosses with cars driving.
pub const SHUTS_HER_SIDEWALK_IN_TRAFFIC: &str = "repair_van";

/// The seal picture (`SealPlanner::candidate_named()`) day 2 names for the mouth straight on at the bend: the
/// loud car accident, which the player moved to day 2 *(minty-dolphin #834: "yes, let's keep things light on
/// day 1. move it to day 2")*.
pub const THE_LOUD_CRASH: &str = "car_accident_seal";

/// The row that teaches (2) and the first thing she meets: it shuts the sidewalk she comes by from the houses
/// to the curb, so that it is plain at once that she has to cross *(grassy-pelican #2812: "A truck blocks the
/// whole sidewalk so it's very obvious that you need to cross")*. The longest thing that parks, so it stands on
/// a street running across the screen, as the first lesson street does: her thought waits for half of a body to
/// be in the picture, and on a street running up or down that is only once she stands at this one's ramp.
/// *Proposed, not asked for:* that the truck is the moving van.
pub const SHUTS_HER_FIRST_SIDEWALK: &str = "moving_van";

/// The row that shuts the sidewalk she comes by for (4), so she crosses with cars about. *Proposed, not
/// asked for:* another vehicle than (2)'s, so that she does not meet the same thing twice.
pub const SHUTS_HER_SIDEWALK: &str = "delivery_van";

/// What shuts a street from house to house on the inner side of day 1's walk, the first that has room: a tree felled across it where one of the street's
/// own stands, the burst water main, and the fence round street works, which closes a pedestrian street. *Proposed, not
/// asked for:* which of them and their order.
pub const SHUTS_THE_INNER_SIDE: &[&str] =
    &["fallen_tree_seal", "burst_main_seal", "works_fence_seal"];

/// The row whose beat she times for (6).
pub const PACES_HER_SIDEWALK: &str = "homeless_yeller";

/// The layout of the walk `walk` (`DaySpec::tutorial_walk()`): day 1's lessons, day 2's, and none for no walk.
pub fn layout_for(walk: day_spec::TutorialWalk) -> Layout {
    match walk {
        day_spec::TutorialWalk::First => first_walks_layout(),
        day_spec::TutorialWalk::Second => second_walks_layout(),
        day_spec::TutorialWalk::None => Layout::new(&OrderedMap::new(), &[], &[]),
    }
}

/// **One row the dawn stands on a route**: the row, the lesson street it stands on (an index into the route's
/// lesson streets, the first leaving the doorstep's street), the sidewalk of that street and where along it the
/// offers start.
#[derive(Clone, Debug)]
pub struct Slot {
    row_id: &'static str,
    street: i64,
    sidewalk: Sidewalk,
    from: From,
}

impl Slot {
    pub fn new(row_id: &'static str, street: i64, sidewalk: Sidewalk, from: From) -> Self {
        Self {
            row_id,
            street,
            sidewalk,
            from,
        }
    }

    /// The catalogue row the slot stands.
    pub fn row_id(&self) -> &'static str {
        self.row_id
    }

    /// The index of the lesson street the row stands on.
    pub fn street(&self) -> i64 {
        self.street
    }

    /// Which sidewalk of that street the row stands on.
    pub fn sidewalk(&self) -> Sidewalk {
        self.sidewalk
    }

    /// Where along the sidewalk its offers start.
    pub fn from(&self) -> From {
        self.from
    }
}

/// **A mouth of the route a walk names a picture for**: the street meeting the route at its junction number
/// `junction` (an index into the route's junctions, past the first) that goes on in the direction the route
/// came by, and the seal picture (`SealPlanner`'s candidate id) that stands in its mouth in place of the rolled
/// soft pair.
#[derive(Clone, Debug)]
pub struct NamedMouth {
    junction: i64,
    picture: &'static str,
}

impl NamedMouth {
    pub fn new(junction: i64, picture: &'static str) -> Self {
        Self { junction, picture }
    }

    /// The index of the route junction the street straight on meets the route at.
    pub fn junction(&self) -> i64 {
        self.junction
    }

    /// The seal picture's id.
    pub fn picture(&self) -> &'static str {
        self.picture
    }
}

/// Where a way leads off a walk at one of its junctions, for somebody who comes to it along the walk.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Toward {
    /// The side the walk turns to at its first turn, where a straight way to its park is.
    TheInnerSide,
    TheOuterSide,
    StraightOn,
}

/// With what a way off the walk is shut.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum ShutWith {
    /// From house to house, by the first of these seal pictures that has room there, and never by a soft pair.
    AcrossTheStreet(&'static [&'static str]),
    /// A thing on each sidewalk and the road open, a drawn soft pair as in the mouth of any other side street of the walk.
    AThingOnEachSidewalk,
}

/// **A way off a walk that is shut because an arrow points into it** (inbox #3111 in breezy-llama): at the walk's junction
/// number `junction`, the first being the one where it leaves the doorstep's street. The mouths past the first junction that
/// no walk leaves open are shut without being named.
#[derive(Clone, Copy, Debug)]
pub struct ShutWay {
    junction: usize,
    toward: Toward,
    with: ShutWith,
}

impl ShutWay {
    pub const fn new(junction: usize, toward: Toward, with: ShutWith) -> Self {
        Self {
            junction,
            toward,
            with,
        }
    }

    pub fn junction(&self) -> usize {
        self.junction
    }

    pub fn toward(&self) -> Toward {
        self.toward
    }

    pub fn with(&self) -> ShutWith {
        self.with
    }
}

/// **The lessons of one walk**: which street each lesson stands on, the slots of rows, in the order the dawn
/// stands them, the mouths whose seal picture the walk names, and the ways off it that are shut on its day alone. Built by
/// `TutorialLessons::layout_for()`, or by a test with a table of its own.
#[derive(Clone, Debug)]
pub struct Layout {
    streets: OrderedMap<Lesson, i64>,
    slots: Vec<Slot>,
    mouths: Vec<NamedMouth>,
    shut_ways: Vec<ShutWay>,
}

impl Layout {
    /// `streets` maps a `Lesson` to the index of its lesson street, for the lessons that have one.
    ///
    /// Where a caller has none of its own: `streets` is `{}`, `slots` is `&[]`, `mouths` is `&[]`.
    pub fn new(streets: &OrderedMap<Lesson, i64>, slots: &[Slot], mouths: &[NamedMouth]) -> Self {
        Self {
            streets: streets.clone(),
            slots: slots.to_vec(),
            mouths: mouths.to_vec(),
            shut_ways: Vec::new(),
        }
    }

    /// The same with `ways` off the walk shut.
    pub fn shutting(mut self, ways: &[ShutWay]) -> Self {
        self.shut_ways = ways.to_vec();
        self
    }

    /// The index of the lesson street `lesson` stands on, or -1 where the layout has none (a crossing, which is
    /// a junction, or a lesson the walk does not teach).
    pub fn street_of(&self, lesson: Lesson) -> i64 {
        self.streets.get(&lesson).copied().unwrap_or(-1)
    }

    /// Whether the lesson on street `street` takes the sidewalk she comes onto it by, so that the line crosses
    /// there (`TutorialLessons::TAKES_THE_SIDEWALK_SHE_COMES_BY`).
    pub fn is_crossed_onto(&self, street: i64) -> bool {
        TAKES_THE_SIDEWALK_SHE_COMES_BY
            .iter()
            .any(|&lesson| self.street_of(lesson) == street)
    }

    /// The rows the dawn stands on the route, in the order it stands them.
    pub fn slots(&self) -> &[Slot] {
        &self.slots
    }

    /// The mouths of the route whose seal picture the walk names.
    pub fn named_mouths(&self) -> Vec<NamedMouth> {
        self.mouths.clone()
    }

    /// The ways off the walk that are shut because an arrow points into them, in the order they are to be shut in.
    pub fn shut_ways(&self) -> &[ShutWay] {
        &self.shut_ways
    }
}

/// Day 1's: the streets of lessons 2, 3, 4 and 6, and the three rows the dawn stands; the dog walker of street 1 has no
/// slot of the dawn's. What is shut besides, wherever an arrow of the day points into it: at the corner where the walk leaves
/// her own street, the straight way to the park and the street away from it; where the second van stands, the street that
/// leads over to the straight way, into which the arrow to the other sidewalk points; and at the park's corner the street that
/// goes on along the park.
fn first_walks_layout() -> Layout {
    let mut streets = OrderedMap::new();
    streets.insert(Lesson::AShutSidewalk, 0);
    streets.insert(Lesson::NoiseWithLessRoom, 1);
    streets.insert(Lesson::CrossingWithCars, 2);
    streets.insert(Lesson::TimingTheYeller, 3);
    let slots = [
        Slot::new(SHUTS_HER_FIRST_SIDEWALK, 0, Sidewalk::Far, From::Middle),
        Slot::new(SHUTS_HER_SIDEWALK, 2, Sidewalk::Far, From::ArrivalBox),
        Slot::new(PACES_HER_SIDEWALK, 3, Sidewalk::Far, From::ArrivalBox),
    ];
    let shut_ways = [
        ShutWay::new(
            0,
            Toward::TheInnerSide,
            ShutWith::AcrossTheStreet(SHUTS_THE_INNER_SIDE),
        ),
        ShutWay::new(0, Toward::TheOuterSide, ShutWith::AThingOnEachSidewalk),
        ShutWay::new(
            2,
            Toward::TheInnerSide,
            ShutWith::AcrossTheStreet(SHUTS_THE_INNER_SIDE),
        ),
        ShutWay::new(4, Toward::StraightOn, ShutWith::AThingOnEachSidewalk),
    ];
    Layout::new(&streets, &slots, &[]).shutting(&shut_ways)
}

/// Day 2's: the pinch on street 1's line sidewalk from its middle, the repair crew on street 2's far sidewalk from the
/// box she arrives by (the line changes side there, so the sidewalk she arrives toward is the one the crew shuts), and
/// the loud crash in the mouth straight on at junction 1, the bend where the first street turns onto the second.
fn second_walks_layout() -> Layout {
    let mut streets = OrderedMap::new();
    streets.insert(Lesson::APinchOnHerSidewalk, 1);
    streets.insert(Lesson::CrossingInTraffic, 2);
    let slots = [
        Slot::new(A_PINCH, 1, Sidewalk::Line, From::Middle),
        Slot::new(
            SHUTS_HER_SIDEWALK_IN_TRAFFIC,
            2,
            Sidewalk::Far,
            From::ArrivalBox,
        ),
    ];
    let mouths = [NamedMouth::new(1, THE_LOUD_CRASH)];
    Layout::new(&streets, &slots, &mouths)
}
