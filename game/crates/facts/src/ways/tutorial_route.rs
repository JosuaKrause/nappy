//! The walk of a lesson day as a finished value: its streets, its lessons' places, and which way the park lies.
//!
//! Replaces `src/routes/tutorial_route.gd` for what is read of it. Laying it on a map is the part `routes`, which hands what
//! it found to `TutorialRoute::laid()`.

use crate::below::*;

/// Which special place of a lesson walk a tile is in.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum WalkPlace {
    None,
    RememberedParkJunction,
    RememberedPark,
    DeadEnd,
    Park,
}

/// The mouth of a side street on the lesson walk: the street, and the end of it that opens onto the walk, true for its
/// first junction.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct LessonMouth {
    pub street: StreetId,
    pub opens_at_a: bool,
}

/// The mouth of a through alley on the lesson walk: the alley, and which of its two mouths, true for the one at the start
/// of its rect.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct AlleyMouth {
    pub alley: CellRect,
    pub at_start: bool,
}

/// One piece of the walk: the whole of a street between its two junctions, carriageway and both sidewalks, or a whole
/// junction box. Which sidewalk her line is on is not here (`LaidLessonWalk::sides`).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct WalkUnit {
    pub rect: CellRect,
    /// Which way the walk goes on along it.
    pub step: Cell,
    /// How many tiles of the walk come before it.
    pub starts_after: i64,
    pub is_street: bool,
}

/// What the part `routes` laid for a lesson day, as `TutorialRoute::laid()` takes it and as a file holds it.
#[derive(Clone, Debug)]
pub struct LaidLessonWalk {
    pub doorstep_street: StreetId,
    pub junctions: Vec<Cell>,
    /// The lesson streets in the order she walks them, the first leaving the doorstep's street.
    pub lesson_streets: Vec<StreetId>,
    /// Which of the lesson streets each lesson is on, by its place there, lessons that have no slot included: the old
    /// `Layout._streets`.
    pub lessons: OrderedMap<Lesson, i64>,
    /// On which side of each lesson street her line is, in the order of `lesson_streets`: 0 for its upper or left
    /// sidewalk, 1 for the other. The old `_line()`.
    pub sides: Vec<i64>,
    /// Streets kept open beside the walk.
    pub also_open: Vec<StreetId>,
    /// Ground beside the walk that is left open, in units.
    pub left_open: Vec<CellRect>,
    pub park_block: Cell,
    pub park_rect: CellRect,
    pub park_street: Option<StreetId>,
    /// The park of the day before; empty on day 1.
    pub remembered_park: CellRect,
    /// The walk's line, unit by unit.
    pub units: Vec<WalkUnit>,
    pub slots: Vec<LessonSlot>,
    pub bend: Option<Bend>,
    pub side_street_mouths: Vec<LessonMouth>,
    pub alley_mouths: Vec<AlleyMouth>,
    /// The seal picture that stands in a mouth, by the mouth: the street and which end, true at its first junction.
    pub named_mouths: OrderedMap<(StreetId, bool), String>,
    /// The ground no other branch of the day's tree may use.
    pub kept_ground: CellSet,
}

/// The walk of a lesson day.
#[derive(Clone, Debug)]
pub struct TutorialRoute {
    laid: LaidLessonWalk,
    /// The tiles of the line, of its corners and of the whole walk, worked out once from the units.
    ground: CellSet,
    line_ground: CellSet,
    corners: CellSet,
}

impl TutorialRoute {
    /// The walk as the part `routes` laid it on `map`.
    pub fn laid(laid: LaidLessonWalk, map: &CityMap) -> Self {
        todo!()
    }

    /// What was laid, for a file.
    pub fn found(&self) -> &LaidLessonWalk {
        &self.laid
    }

    /// The block that anchors the tutorial park, as `CityMap.calm_blocks_now()` names it.
    pub fn park_block(&self) -> Cell {
        todo!()
    }

    /// Whether one of `blocks` lies in the tutorial park: the parks she settled in, each named by the anchor block
    /// of its lot (`CityMap.lot_holding()`), as a calm zone's any other block answers too.
    pub fn has_its_park_among(&self, blocks: &[Cell]) -> bool {
        todo!()
    }

    /// The doorstep's street: the first block, which the route starts in.
    pub fn doorstep_street(&self) -> StreetId {
        todo!()
    }

    /// The junctions the route passes, in the order she walks them: the one it leaves the doorstep's street at,
    /// then the far end of each lesson street, one more than `lesson_streets()`; the last is the junction on the
    /// park's near corner, where the route ends.
    pub fn junctions(&self) -> Vec<Cell> {
        todo!()
    }

    /// Which way she faces once the game has walked her out of her door on days 1 and 2 (`DoorStepOut`), standing
    /// on `doorstep`: along the doorstep's street toward the junction where the route leaves it, as a step along
    /// the street's axis. The camera leads where she faces, so the first picture of play shows the street the route
    /// takes rather than the front of her own building.
    pub fn facing_from(&self, doorstep: Vec2) -> Vec2 {
        todo!()
    }

    /// The lesson streets, in the order she walks them, the first leaving the doorstep's street at the junction the
    /// route leaves it by.
    pub fn lesson_streets(&self) -> &[StreetId] {
        todo!()
    }

    /// The ground no other branch of the day's tree may use: the lesson streets, every junction box past the first,
    /// every street the route leaves open and its far box, the half of each side street past the first block
    /// nearest the route (its mouth, where `SealPlanner` stands its seal), and the tutorial park.
    pub fn kept_ground(&self) -> &CellSet {
        todo!()
    }

    /// The side streets past the first block, each with the end of it that opens onto the route (`true` for its `a`
    /// end), one entry per mouth: every real street meeting the route at a junction past the first, or a street it
    /// leaves open at that street's far junction, that is neither a lesson street nor a street left open. A side
    /// street with both ends on the route has two.
    pub fn side_street_mouths(&self) -> &[LessonMouth] {
        todo!()
    }

    /// The mouths of the route whose seal picture the walk names (`TutorialLessons.Layout.named_mouths()`), as
    /// `mouth_key()` of the street and its end to the id of the picture: day 2's is the street straight on at the
    /// bend, which the loud car accident closes instead of a rolled soft pair.
    pub fn named_mouths(&self) -> &OrderedMap<(StreetId, bool), String> {
        todo!()
    }

    /// Where the route turns off the street she comes by, for the thought that says so (`TurnHereWatcher`): the one
    /// answer to where that thought belongs. Null on a route that never turns, on one walked again (day 2's, whose
    /// bend she knows and whose street straight on holds the loud crash), and where the city has no street straight
    /// on, since nothing then stands ahead of her to be the reason.
    pub fn bend(&self) -> Option<&Bend> {
        todo!()
    }

    /// What names one mouth of a side street in `named_mouths()`: the street's key and which of its ends opens onto
    /// the route (`true` for its `a` end).
    pub fn mouth_key(segment: &Segment, at_a: bool) -> (StreetId, bool) {
        todo!()
    }

    /// The through-alleys with a mouth on a lesson street, a street left open or a side street's mouth half past
    /// the first block (the stub between the route's junction box and the side street's seal), each with which
    /// mouth (`true` for the one at its rect's start), one entry per such mouth.
    pub fn alley_mouths(&self) -> &[AlleyMouth] {
        todo!()
    }

    /// The units the route runs through past the first block, as tile rects, which is how `Location.part_of()`
    /// names a unit: each lesson street's, and the junction box at each end of one, the box where the route leaves
    /// the doorstep's street included. What day 1's lessons are stood among and every other location of is drawn
    /// empty (`DawnTutorial`).
    pub fn units_past_the_first_block(&self) -> Vec<CellRect> {
        todo!()
    }

    /// Whether `segment` is a street the route leaves open: the street that goes on from the last junction along
    /// its park, which the route ends beside and does not run down, and on day 2 day 1's park street, which goes on
    /// from day 1's park junction along day 1's park.
    pub fn leaves_open(&self, segment: &Segment) -> bool {
        todo!()
    }

    /// The units of the streets the route leaves open, as tile rects: each street and its far junction box. None is
    /// part of the route, so no lesson stands on one, and each is drawn as bare as the route's units
    /// (`DawnTutorial`) so its sidewalks stay open and empty. Empty for a route laid with none.
    pub fn left_open_units(&self) -> Vec<CellRect> {
        todo!()
    }

    /// Whether `tile` is on the street `lesson` stands on (`_lesson_street()`): what the director asks before it
    /// sends lesson (3)'s dog walker. False for a crossing, or on a route too short for the lesson.
    pub fn is_on_lesson(&self, lesson: &Lesson, tile: Cell) -> bool {
        todo!()
    }

    /// Whether `tile` is on her way to `lesson`'s street or on it: going to the park, every tile of the route from
    /// her front step through the street itself (the doorstep's street, each junction box and lesson street before
    /// it, the junction box she comes onto it by); `homeward`, the street before it on that way, the junction box
    /// she comes onto it by, and the street itself.
    /// The old default of `homeward`: `false`.
    pub fn is_coming_to_lesson(&self, lesson: &Lesson, tile: Cell, homeward: bool) -> bool {
        todo!()
    }

    /// Whether she on `tile`, walking `heading`, has turned onto `lesson`'s street on her way to the park: she
    /// stands on it, or in the junction box she comes onto it by and walks down it. Before that she has taken
    /// neither of its sidewalks: she may yet walk straight on over the street, or stand on its corner. False for a
    /// crossing, or on a route too short for it.
    pub fn has_turned_onto_lesson(&self, lesson: &Lesson, tile: Cell, heading: Vec2) -> bool {
        todo!()
    }

    /// Whether `tile` is on `lesson`'s street or on the route past it toward the park: its street, the junction box
    /// she comes onto it by from home, and every lesson street and junction box after it. On her walk home the
    /// director holds its route bag here until lesson (3)'s street has sent her its dog walker (`EventDirector`).
    /// False for a crossing, or on a route too short for it.
    pub fn lies_toward_the_park(&self, lesson: &Lesson, tile: Cell) -> bool {
        todo!()
    }

    /// The way along `lesson`'s street toward her, on the sidewalk on her side of it, for her at `at` going to the
    /// park or `homeward`, as two world points down the middle of that sidewalk: the end she has still to come to,
    /// then the end she comes onto it at. A thing that walks it comes down her sidewalk toward her, round the
    /// corner she has still to turn.
    /// The old default of `homeward`: `false`.
    pub fn way_toward_her_along(&self, lesson: &Lesson, at: Vec2, homeward: bool) -> Vec<Vec2> {
        todo!()
    }

    /// The sidewalk she walks along `segment`, a lesson street: the band of its tile rect
    /// (`StreetLattice.sidewalk_bands()`) the line keeps to, which the day's tree walks (`line_ground()`). An empty
    /// rect for a street the route does not run down.
    pub fn line_sidewalk(&self, segment: &Segment) -> CellRect {
        todo!()
    }

    /// The sidewalk across the carriageway from the line on `segment`, a lesson street: where the moving van
    /// stands, and the one the delivery van shuts. An empty rect for a street the route does not run down.
    pub fn far_sidewalk(&self, segment: &Segment) -> CellRect {
        todo!()
    }

    /// The rows the dawn stands on this route, in the order it stands them (`TutorialLessons.Layout.slots()`): day
    /// 1's three, day 2's two.
    pub fn lesson_slots(&self) -> &[LessonSlot] {
        todo!()
    }

    /// Whether she has walked this route's first streets before: the route remembers the park of the walk walked
    /// before it (day 2's remembers day 1's), so she is heading for a park she knows and the way-to-park bubble
    /// does not spend its show at the start (`WayToParkWatcher`).
    pub fn is_walked_again(&self) -> bool {
        todo!()
    }

    /// The calm ground of the park of the walk walked before, as a tile rect, empty for none: day 2's is day 1's
    /// park, which the day's dawn spoils (`DawnSpoilers`) and the line passes the corner of.
    pub fn remembered_park(&self) -> CellRect {
        todo!()
    }

    /// The tiles of the junction box the route passes at the remembered park's corner: the park junction, where day
    /// 1's route ended and day 2's line goes on across, the place she is to see the remembered park from
    /// (`DawnContext.seen_from()`). Empty for a route with no remembered park, or whose junctions none touches it.
    pub fn remembered_park_junction(&self) -> Vec<Cell> {
        todo!()
    }

    /// The ground past the crossing with no cars, as tile rects: the sidewalk the line leaves lesson (4)'s junction
    /// on (`line_sidewalk()` of its street), every lesson street after it, and every junction box past that
    /// junction, lesson (5)'s at the street's far end first. The sidewalk she arrives toward, which the van shuts
    /// just past the box, is not on it, nor is the street's carriageway: she has not crossed yet.
    pub fn ground_past_the_crossing_with_no_cars(&self) -> Vec<CellRect> {
        todo!()
    }

    /// The ground no row drawn after the lessons may be loud on, as tile rects: the street lesson (3) is met on
    /// (both sidewalks and the carriageway) and the junction box at each end. The director sends a dog walker
    /// toward her down that street going to the park and again going home, and his thought sends her across it, so
    /// the far sidewalk and the box she crosses in are where she lands, from either end.
    pub fn quiet_ground(&self) -> Vec<CellRect> {
        todo!()
    }

    /// The junction where she comes onto `segment`, a lesson street: its end nearer the doorstep along the route.
    /// `NO_JUNCTION` for a street the route does not run down.
    pub fn arrives_at(&self, segment: &Segment) -> Cell {
        todo!()
    }

    /// Whether `tile` is on the route: her front step, the doorstep's street, a lesson street, either of its
    /// sidewalks or its carriageway, or one of the junction boxes along it. The director asks it on each of her
    /// steps on day 1, so it reads the rects rather than building the route's tiles.
    pub fn runs_over(&self, tile: Cell) -> bool {
        todo!()
    }

    /// How far along the route a tile is, in steps, or -1 off the route (so `steps_along(tile) >= 0` is
    /// `runs_over(tile)`). The steps count tiles along each street's own axis from the end of the doorstep's street
    /// away from the route's first junction, on to the junction box on the park's corner.
    pub fn steps_along(&self, tile: Cell) -> i64 {
        todo!()
    }

    /// The step along the route toward the park from `tile`, as a unit step on the screen: along the doorstep's
    /// street toward the first junction, along a lesson street toward its far junction, and in a junction box along
    /// the route's next street. Zero in the last box, in the end cell and off the route. It is the route's own open
    /// ground, so the step can be walked.
    pub fn way_on(&self, tile: Cell) -> Cell {
        todo!()
    }

    /// The step toward the park from `tile`, as a unit step on the screen: `way_on()` wherever it has one, and
    /// where it has none, the route's last two stretches as they are laid.
    pub fn way_to_park(&self, tile: Cell) -> Cell {
        todo!()
    }

    /// Every tile the route runs over, as a set of tiles: exactly the tiles `runs_over()` answers.
    pub fn ground(&self) -> &CellSet {
        todo!()
    }

    /// Whether `tile` is beside the tutorial park: the park's own ground grown by one street's width on every side
    /// (the park, the four streets round it and their four junction boxes), or ground that touches it
    /// (`touches_its_park()`). Nothing she does there is the way away from the park, which is in sight and a step
    /// off.
    pub fn is_beside_its_park(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether `tile` is in the tutorial park: its own ground.
    pub fn has_in_its_park(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The line she is meant to walk, as ground: the sidewalk she walks along each lesson street
    /// (`line_sidewalk()`), every junction box the route passes and the end cell, the one cell of the park's edge
    /// it ends on.
    pub fn line_ground(&self) -> &CellSet {
        todo!()
    }

    /// The corners of the junction boxes the line's sidewalks end at, as a set of tiles: in each box the route
    /// passes, the square of sidewalk where the sidewalk she comes by ends and the one where the sidewalk she
    /// leaves by begins, the first box's from her own front door's sidewalk and the last box's to the end cell. The
    /// rest of a box `line_ground()` holds whole is ground the line has no business on.
    pub fn corners_of_the_line(&self) -> &CellSet {
        todo!()
    }

    /// Which place of the route `tile` is in, for the milestones the page counts of a day walked again (`Place`):
    /// the route's own park's ground, then the remembered park's ground, the box at the far end of that park's
    /// street, where the remembered way overshoots, and the box of the junction where the walk before arrived at
    /// its park, which the way on starts in.
    pub fn place_at(&self, tile: Cell) -> WalkPlace {
        todo!()
    }

    /// Whether `tile` is on ground that touches the tutorial park: either lane of a sidewalk along it
    /// (`CalmEdge.touches()`, cell grain). She has not left the way to the park there, which the back-to-the-route
    /// bubble and the director's hold read.
    pub fn touches_its_park(&self, tile: Cell) -> bool {
        todo!()
    }

    /// Whether a calm area other than the park is reachable from the doorstep's street and its two junction boxes
    /// with the route's kept ground out, the carriageway crossed only in a junction box and the main road walked
    /// only across: the ground the day's other branches grow on.
    pub fn reaches_a_second_area(&self) -> bool {
        todo!()
    }
}

/// The corner of the lesson walk where she turns, for the arrow that says so.
#[derive(Clone, Debug, PartialEq)]
pub struct Bend {
    pub came: Cell,
    pub way_on: Cell,
    pub corners: Vec<CellRect>,
    pub ahead: Vec<CellRect>,
    pub ground: Vec<CellRect>,
    pub beyond: Vec<CellRect>,
}

impl Bend {
    /// Whether she who stands on `tile` has taken the turn: on the route past the junction, or in its park.
    pub fn is_past(&self, tile: Cell) -> bool {
        todo!()
    }

    /// The screen step she comes to the junction by.
    pub fn came_by(&self) -> Cell {
        todo!()
    }

    /// The screen step the route takes from the junction.
    pub fn way_on(&self) -> Cell {
        todo!()
    }

    /// Which of the two far corners `tile` is on, as an index into `sidewalks_ahead()`; -1 for neither.
    pub fn corner_at(&self, tile: Cell) -> i64 {
        todo!()
    }

    /// The near stretch of each sidewalk of her own street past the junction, as tile rects.
    pub fn sidewalks_ahead(&self) -> Vec<CellRect> {
        todo!()
    }

    /// Whether the way on is one she can walk from `tile`: in the junction's box or on the street the route takes.
    pub fn has_the_way_on_from(&self, tile: Cell) -> bool {
        todo!()
    }
}

/// The two lesson walks of a city, whatever day it is: what the ground marks for the whole run. The old game's
/// `TutorialWalks`, which the part `routes` lays.
#[derive(Clone, Debug)]
pub struct TutorialWalks {
    /// None where the city has no such walk.
    pub first: Option<TutorialRoute>,
    pub second: Option<TutorialRoute>,
}
