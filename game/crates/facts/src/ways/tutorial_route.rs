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
    /// The mouths shut from house to house, each with the seal pictures that may do it, the first that has room.
    pub shut_across: OrderedMap<(StreetId, bool), &'static [&'static str]>,
    /// The road past the things on the sidewalks of a mouth, by which the day's other branches leave the walk.
    pub roads_out: CellSet,
}

/// The walk of a lesson day.
#[derive(Clone, Debug)]
pub struct TutorialRoute {
    laid: LaidLessonWalk,
    /// The lesson streets, in the order she walks them.
    streets: Vec<LessonStreet>,
    /// The boxes of the junctions she passes: one more than there are lesson streets.
    boxes: Vec<CellRect>,
    /// The one cell of the park's edge the walk ends on; no area where the park does not touch the last junction.
    end_cell: CellRect,
    remembered: Remembered,
    home_runs_across: bool,
    /// The middle of the junction where she leaves the doorstep's street.
    first_box_middle: Vec2,
    /// The blocks of the park's lot.
    park_blocks: CellSet,
    /// The park with the streets and the junctions round it.
    round_the_park: CellRect,
    /// None for a walk with no park.
    park_edge: Option<CalmEdge>,
    /// The tiles of the line, of its corners and of the whole walk, worked out once from the units.
    ground: CellSet,
    line_ground: CellSet,
    corners: CellSet,
}

impl TutorialRoute {
    /// The walk as the part `routes` laid it on `map`.
    pub fn laid(laid: LaidLessonWalk, map: &CityMap) -> Self {
        let boxes: Vec<CellRect> = laid
            .junctions
            .iter()
            .map(|junction| map.lattice().box_rect(*junction))
            .collect();
        let streets: Vec<LessonStreet> = laid
            .lesson_streets
            .iter()
            .zip(&boxes)
            .map(|(key, arrival)| LessonStreet::new(map, *key, *arrival))
            .collect();
        // The unit behind the last box, where there is one: every other unit is a street, a box or her front step.
        let end_cell = laid
            .units
            .last()
            .filter(|unit| boxes.last().is_some_and(|last| unit.rect != *last))
            .map_or_else(CellRect::default, |unit| unit.rect);
        let remembered = Remembered::of(map, &laid, &boxes);
        let mut route = Self {
            ground: tiles_of(laid.units.iter().map(|unit| unit.rect)),
            line_ground: CellSet::new(),
            corners: CellSet::new(),
            home_runs_across: street_of(map, laid.doorstep_street).is_horizontal(),
            first_box_middle: boxes
                .first()
                .map_or(Vec2::ZERO, |first| map.grid().rect_of(*first).center()),
            park_blocks: map
                .lot_blocks(laid.park_block)
                .cells()
                .filter(|block| map.anchor_of(*block) == laid.park_block)
                .collect(),
            round_the_park: map.lattice().with_the_streets_round(laid.park_rect),
            park_edge: laid
                .park_rect
                .has_area()
                .then(|| map.calm_edge(laid.park_block).cloned())
                .flatten(),
            streets,
            boxes,
            end_cell,
            remembered,
            laid,
        };
        route.line_ground = tiles_of(
            route
                .streets
                .iter()
                .zip(&route.laid.sides)
                .map(|(street, side)| street.sidewalks[*side as usize])
                .chain(route.boxes.iter().copied())
                .chain([end_cell]),
        );
        route.corners = route.find_the_corners(map);
        route
    }

    /// What was laid, for a file.
    pub fn found(&self) -> &LaidLessonWalk {
        &self.laid
    }

    /// The block that anchors the tutorial park, as `CityMap.calm_blocks_now()` names it.
    pub fn park_block(&self) -> Cell {
        self.laid.park_block
    }

    /// Whether one of `blocks` lies in the tutorial park: the parks she settled in, each named by the anchor block
    /// of its lot (`CityMap.lot_holding()`), as a calm zone's any other block answers too.
    pub fn has_its_park_among(&self, blocks: &[Cell]) -> bool {
        blocks.iter().any(|block| self.park_blocks.has(block))
    }

    /// The doorstep's street: the first block, which the route starts in.
    pub fn doorstep_street(&self) -> StreetId {
        self.laid.doorstep_street
    }

    /// The junctions the route passes, in the order she walks them: the one it leaves the doorstep's street at,
    /// then the far end of each lesson street, one more than `lesson_streets()`; the last is the junction on the
    /// park's near corner, where the route ends.
    pub fn junctions(&self) -> Vec<Cell> {
        self.laid.junctions.clone()
    }

    /// Which way she faces once the game has walked her out of her door on days 1 and 2 (`DoorStepOut`), standing
    /// on `doorstep`: along the doorstep's street toward the junction where the route leaves it, as a step along
    /// the street's axis. The camera leads where she faces, so the first picture of play shows the street the route
    /// takes rather than the front of her own building.
    pub fn facing_from(&self, doorstep: Vec2) -> Vec2 {
        let junction = self.first_box_middle;
        match self.home_runs_across {
            true if junction.x > doorstep.x => Vec2::RIGHT,
            true => Vec2::LEFT,
            false if junction.y > doorstep.y => Vec2::DOWN,
            false => Vec2::UP,
        }
    }

    /// The lesson streets, in the order she walks them, the first leaving the doorstep's street at the junction the
    /// route leaves it by.
    pub fn lesson_streets(&self) -> &[StreetId] {
        &self.laid.lesson_streets
    }

    /// The ground no other branch of the day's tree may use: the lesson streets, every junction box past the first,
    /// every street the route leaves open and its far box, the half of each side street past the first block
    /// nearest the route (its mouth, where `SealPlanner` stands its seal), and the tutorial park.
    pub fn kept_ground(&self) -> &CellSet {
        &self.laid.kept_ground
    }

    /// The side streets past the first block, each with the end of it that opens onto the route (`true` for its `a`
    /// end), one entry per mouth: every real street meeting the route at a junction past the first, or a street it
    /// leaves open at that street's far junction, that is neither a lesson street nor a street left open. A side
    /// street with both ends on the route has two.
    pub fn side_street_mouths(&self) -> &[LessonMouth] {
        &self.laid.side_street_mouths
    }

    /// The mouths of the route whose seal picture the walk names (`TutorialLessons.Layout.named_mouths()`), as
    /// `mouth_key()` of the street and its end to the id of the picture: day 2's is the street straight on at the
    /// bend, which the loud car accident closes instead of a rolled soft pair.
    pub fn named_mouths(&self) -> &OrderedMap<(StreetId, bool), String> {
        &self.laid.named_mouths
    }

    /// The mouths of the route that are shut from house to house, as `mouth_key()` of the street and its end to the ids of
    /// the seal pictures that may do it, the first that has room there: on day 1 the straight way to the park.
    pub fn shut_across(&self) -> &OrderedMap<(StreetId, bool), &'static [&'static str]> {
        &self.laid.shut_across
    }

    /// The road by which the day's other branches leave the route at a mouth with a thing on each sidewalk, as far as
    /// the sidewalks past them. A branch walks no other road between two junctions.
    pub fn roads_out(&self) -> &CellSet {
        &self.laid.roads_out
    }

    /// Where the route turns off the street she comes by, for the thought that says so (`TurnHereWatcher`): the one
    /// answer to where that thought belongs. Null on a route that never turns, on one walked again (day 2's, whose
    /// bend she knows and whose street straight on holds the loud crash), and where the city has no street straight
    /// on, since nothing then stands ahead of her to be the reason.
    pub fn bend(&self) -> Option<&Bend> {
        self.laid.bend.as_ref()
    }

    /// What names one mouth of a side street in `named_mouths()`: the street's key and which of its ends opens onto
    /// the route (`true` for its `a` end).
    pub fn mouth_key(segment: &Segment, at_a: bool) -> (StreetId, bool) {
        (segment.key(), at_a)
    }

    /// The through-alleys with a mouth on a lesson street, a street left open or a side street's mouth half past
    /// the first block (the stub between the route's junction box and the side street's seal), each with which
    /// mouth (`true` for the one at its rect's start), one entry per such mouth.
    pub fn alley_mouths(&self) -> &[AlleyMouth] {
        &self.laid.alley_mouths
    }

    /// The units the route runs through past the first block, as tile rects, which is how `Location.part_of()`
    /// names a unit: each lesson street's, and the junction box at each end of one, the box where the route leaves
    /// the doorstep's street included. What day 1's lessons are stood among and every other location of is drawn
    /// empty (`DawnTutorial`).
    pub fn units_past_the_first_block(&self) -> Vec<CellRect> {
        self.streets
            .iter()
            .map(|street| street.tiles)
            .chain(self.boxes.iter().copied())
            .collect()
    }

    /// Whether `segment` is a street the route leaves open: the street that goes on from the last junction along
    /// its park, which the route ends beside and does not run down, and on day 2 day 1's park street, which goes on
    /// from day 1's park junction along day 1's park.
    pub fn leaves_open(&self, segment: &Segment) -> bool {
        let key = segment.key();
        self.laid.park_street == Some(key) || self.laid.also_open.contains(&key)
    }

    /// The units of the streets the route leaves open, as tile rects: each street and its far junction box. None is
    /// part of the route, so no lesson stands on one, and each is drawn as bare as the route's units
    /// (`DawnTutorial`) so its sidewalks stay open and empty. Empty for a route laid with none.
    pub fn left_open_units(&self) -> Vec<CellRect> {
        self.laid.left_open.clone()
    }

    /// Whether `tile` is on the street `lesson` stands on (`_lesson_street()`): what the director asks before it
    /// sends lesson (3)'s dog walker. False for a crossing, or on a route too short for the lesson.
    pub fn is_on_lesson(&self, lesson: &Lesson, tile: Cell) -> bool {
        self.street_of_lesson(lesson)
            .is_some_and(|index| self.streets[index].tiles.has_cell(tile))
    }

    /// Whether `tile` is on her way to `lesson`'s street or on it: going to the park, every tile of the route from
    /// her front step through the street itself (the doorstep's street, each junction box and lesson street before
    /// it, the junction box she comes onto it by); `homeward`, the street before it on that way, the junction box
    /// she comes onto it by, and the street itself.
    /// The old default of `homeward`: `false`.
    pub fn is_coming_to_lesson(&self, lesson: &Lesson, tile: Cell, homeward: bool) -> bool {
        let Some(index) = self.street_of_lesson(lesson) else {
            return false;
        };
        let street = &self.streets[index];
        if street.tiles.has_cell(tile) {
            return true;
        }
        if homeward {
            return self.boxes[index + 1].has_cell(tile)
                || self
                    .streets
                    .get(index + 1)
                    .is_some_and(|before| before.tiles.has_cell(tile));
        }
        let steps = self.steps_along(tile);
        steps >= 0 && steps < self.steps_through(street)
    }

    /// Whether she on `tile`, walking `heading`, has turned onto `lesson`'s street on her way to the park: she
    /// stands on it, or in the junction box she comes onto it by and walks down it. Before that she has taken
    /// neither of its sidewalks: she may yet walk straight on over the street, or stand on its corner. False for a
    /// crossing, or on a route too short for it.
    pub fn has_turned_onto_lesson(&self, lesson: &Lesson, tile: Cell, heading: Vec2) -> bool {
        let Some(index) = self.street_of_lesson(lesson) else {
            return false;
        };
        let down_it = self.laid.junctions[index + 1] - self.laid.junctions[index];
        self.streets[index].tiles.has_cell(tile)
            || self.boxes[index].has_cell(tile)
                && heading.dot(Vec2::new(down_it.x.into(), down_it.y.into())) >= TURNED_COSINE
    }

    /// Whether `tile` is on `lesson`'s street or on the route past it toward the park: its street, the junction box
    /// she comes onto it by from home, and every lesson street and junction box after it. On her walk home the
    /// director holds its route bag here until lesson (3)'s street has sent her its dog walker (`EventDirector`).
    /// False for a crossing, or on a route too short for it.
    pub fn lies_toward_the_park(&self, lesson: &Lesson, tile: Cell) -> bool {
        self.street_of_lesson(lesson).is_some_and(|index| {
            let mut from_here_on = self.streets[index..]
                .iter()
                .map(|street| street.tiles)
                .chain(self.boxes[index..].iter().copied());
            from_here_on.any(|ground| ground.has_cell(tile))
        })
    }

    /// The way along `lesson`'s street toward her, on the sidewalk on her side of it, for her at `at` going to the
    /// park or `homeward`, as two world points down the middle of that sidewalk: the end she has still to come to,
    /// then the end she comes onto it at. A thing that walks it comes down her sidewalk toward her, round the
    /// corner she has still to turn.
    /// The old default of `homeward`: `false`.
    pub fn way_toward_her_along(&self, lesson: &Lesson, at: Vec2, homeward: bool) -> Vec<Vec2> {
        self.street_of_lesson(lesson)
            .map_or_else(Vec::new, |index| {
                self.streets[index].way_toward(at, homeward)
            })
    }

    /// The sidewalk she walks along `segment`, a lesson street: the band of its tile rect
    /// (`StreetLattice.sidewalk_bands()`) the line keeps to, which the day's tree walks (`line_ground()`). An empty
    /// rect for a street the route does not run down.
    pub fn line_sidewalk(&self, segment: &Segment) -> CellRect {
        self.sidewalk_of(segment, |side| side)
    }

    /// The sidewalk across the carriageway from the line on `segment`, a lesson street: where the moving van
    /// stands, and the one the delivery van shuts. An empty rect for a street the route does not run down.
    pub fn far_sidewalk(&self, segment: &Segment) -> CellRect {
        self.sidewalk_of(segment, |side| 1 - side)
    }

    /// The rows the dawn stands on this route, in the order it stands them (`TutorialLessons.Layout.slots()`): day
    /// 1's three, day 2's two.
    pub fn lesson_slots(&self) -> &[LessonSlot] {
        &self.laid.slots
    }

    /// Whether she has walked this route's first streets before: the route remembers the park of the walk walked
    /// before it (day 2's remembers day 1's), so she is heading for a park she knows and the way-to-park bubble
    /// does not spend its show at the start (`WayToParkWatcher`).
    pub fn is_walked_again(&self) -> bool {
        self.laid.remembered_park.has_area()
    }

    /// The calm ground of the park of the walk walked before, as a tile rect, empty for none: day 2's is day 1's
    /// park, which the day's dawn spoils (`DawnSpoilers`) and the line passes the corner of.
    pub fn remembered_park(&self) -> CellRect {
        self.laid.remembered_park
    }

    /// The tiles of the junction box the route passes at the remembered park's corner: the park junction, where day
    /// 1's route ended and day 2's line goes on across, the place she is to see the remembered park from
    /// (`DawnContext.seen_from()`). Empty for a route with no remembered park, or whose junctions none touches it.
    pub fn remembered_park_junction(&self) -> Vec<Cell> {
        self.remembered.park_junction.cells().collect()
    }

    /// **The ground she stands on when the cars come in**, as tile rects: everything of the route past lesson (4)'s
    /// street, from the box at its far end on (the old `CarFreeStart`). Not on that street itself: a thought tells her
    /// to cross it again half way up, where no crosswalk is, and who does as it says walks onto a road she has not
    /// looked at. Empty on a route too short for lesson (4).
    pub fn ground_where_the_cars_come_in(&self) -> Vec<CellRect> {
        self.street_of_lesson(&Lesson::CrossingWithCars)
            .map_or_else(Vec::new, |index| self.ground_from(index + 1))
    }

    /// **The ground from which on a car waits before the crosswalk of lesson (4)'s street**, out of her sight, until
    /// she is near it: the whole street before it with the box she comes onto that by, and everything of the route from
    /// there on. So early that whoever of the crowd is on that crosswalk is over it by then. Empty on a route too short
    /// for lesson (4), or with no street before it.
    pub fn ground_where_a_car_waits_for_her(&self) -> Vec<CellRect> {
        self.street_of_lesson(&Lesson::CrossingWithCars)
            .and_then(|index| index.checked_sub(1))
            .map_or_else(Vec::new, |before| self.ground_from(before))
    }

    /// **The ground before that crosswalk, on which she sees cars come to it**: the third of the street before lesson
    /// (4)'s that is nearer it, and in the box between them the side the van stands on, which she steps off. So far
    /// before it that the car which waited is in her picture by the time she is at the curb, and so near that none is
    /// until the dog walker is behind her; any sooner and the car comes to a stand on the crosswalk itself, where she
    /// walks. Empty where `ground_where_a_car_waits_for_her()` is.
    pub fn ground_before_the_crossing_with_cars(&self) -> Vec<CellRect> {
        let Some(index) = self
            .street_of_lesson(&Lesson::CrossingWithCars)
            .filter(|&index| index > 0)
        else {
            return Vec::new();
        };
        let before = &self.streets[index - 1];
        let on = self.laid.junctions[index] - self.laid.junctions[index - 1];
        let mut last = before.tiles;
        if before.runs_across {
            last.size.x /= 3;
        } else {
            last.size.y /= 3;
        }
        if on.x + on.y > 0 {
            last.position = before.tiles.end() - last.size;
        }
        let crossed = &self.streets[index];
        let sidewalk = crossed.sidewalks[1 - self.laid.sides[index] as usize];
        let mut side = self.boxes[index];
        if crossed.runs_across {
            side.position.y = sidewalk.position.y;
            side.size.y = sidewalk.size.y;
        } else {
            side.position.x = sidewalk.position.x;
            side.size.x = sidewalk.size.x;
        }
        vec![last, side]
    }

    /// **The ground she is on once she has stepped off that curb**, asked after
    /// `ground_before_the_crossing_with_cars()`, which lies in part on it: the box she crosses in, lesson (4)'s street
    /// and everything after it. Empty on a route too short for lesson (4).
    pub fn ground_over_the_crossing_with_cars(&self) -> Vec<CellRect> {
        self.street_of_lesson(&Lesson::CrossingWithCars)
            .map_or_else(Vec::new, |index| self.ground_from(index))
    }

    /// **The street she crosses with cars about**, lesson (4)'s, at the junction she comes onto it by
    /// (`arrives_at()`); none on a route too short for it.
    pub fn street_crossed_with_cars(&self) -> Option<StreetId> {
        self.street_of_lesson(&Lesson::CrossingWithCars)
            .map(|index| self.laid.lesson_streets[index])
    }

    /// The ground no row drawn after the lessons may be loud on, as tile rects: the street lesson (3) is met on
    /// (both sidewalks and the carriageway) and the junction box at each end. The director sends a dog walker
    /// toward her down that street going to the park and again going home, and his thought sends her across it, so
    /// the far sidewalk and the box she crosses in are where she lands, from either end.
    pub fn quiet_ground(&self) -> Vec<CellRect> {
        self.street_of_lesson(&Lesson::NoiseWithLessRoom)
            .map_or_else(Vec::new, |index| {
                vec![
                    self.streets[index].tiles,
                    self.boxes[index],
                    self.boxes[index + 1],
                ]
            })
    }

    /// The junction where she comes onto `segment`, a lesson street: its end nearer the doorstep along the route.
    /// `NO_JUNCTION` for a street the route does not run down.
    pub fn arrives_at(&self, segment: &Segment) -> Cell {
        self.place_of(segment)
            .map_or(Self::NO_JUNCTION, |index| self.laid.junctions[index])
    }

    /// Whether `tile` is on the route: her front step, the doorstep's street, a lesson street, either of its
    /// sidewalks or its carriageway, or one of the junction boxes along it. The director asks it on each of her
    /// steps on day 1, so it reads the rects rather than building the route's tiles.
    pub fn runs_over(&self, tile: Cell) -> bool {
        self.steps_along(tile) >= 0
    }

    /// How far along the route a tile is, in steps, or -1 off the route (so `steps_along(tile) >= 0` is
    /// `runs_over(tile)`). The steps count tiles along each street's own axis from the end of the doorstep's street
    /// away from the route's first junction, on to the junction box on the park's corner.
    pub fn steps_along(&self, tile: Cell) -> i64 {
        self.unit_at(tile).map_or(-1, |unit| unit.steps_at(tile))
    }

    /// The step along the route toward the park from `tile`, as a unit step on the screen: along the doorstep's
    /// street toward the first junction, along a lesson street toward its far junction, and in a junction box along
    /// the route's next street. Zero in the last box, in the end cell and off the route. It is the route's own open
    /// ground, so the step can be walked.
    pub fn way_on(&self, tile: Cell) -> Cell {
        self.unit_at(tile).map_or(Cell::ZERO, |unit| unit.step)
    }

    /// The step toward the park from `tile`, as a unit step on the screen: `way_on()` wherever it has one, and
    /// where it has none, the route's last two stretches as they are laid.
    pub fn way_to_park(&self, tile: Cell) -> Cell {
        let step = self.way_on(tile);
        let end = self.end_cell;
        if step != Cell::ZERO || !end.has_area() {
            return step;
        }
        if end.has_cell(tile) {
            return step_across(self.laid.park_rect, end);
        }
        let Some(last) = self.boxes.last().filter(|last| last.has_cell(tile)) else {
            return Cell::ZERO;
        };
        let out = step_across(end, *last);
        // Beside the end cell the step out to it; elsewhere in the box the step across toward it.
        if out == Cell::ZERO {
            Cell::ZERO
        } else if out.y != 0 {
            if tile.x < end.position.x {
                Cell::RIGHT
            } else if tile.x < end.end().x {
                out
            } else {
                Cell::LEFT
            }
        } else if tile.y < end.position.y {
            Cell::DOWN
        } else if tile.y < end.end().y {
            out
        } else {
            Cell::UP
        }
    }

    /// Every tile the route runs over, as a set of tiles: exactly the tiles `runs_over()` answers.
    pub fn ground(&self) -> &CellSet {
        &self.ground
    }

    /// Whether `tile` is beside the tutorial park: the park's own ground grown by one street's width on every side
    /// (the park, the four streets round it and their four junction boxes), or ground that touches it
    /// (`touches_its_park()`). Nothing she does there is the way away from the park, which is in sight and a step
    /// off.
    pub fn is_beside_its_park(&self, tile: Cell) -> bool {
        self.round_the_park.has_cell(tile) || self.touches_its_park(tile)
    }

    /// Whether `tile` is in the tutorial park: its own ground.
    pub fn has_in_its_park(&self, map: CityNow<'_>, tile: Cell) -> bool {
        self.laid.park_rect.has_cell(tile) && Tile::is_calm(map.tile_at(tile))
    }

    /// The line she is meant to walk, as ground: the sidewalk she walks along each lesson street
    /// (`line_sidewalk()`), every junction box the route passes and the end cell, the one cell of the park's edge
    /// it ends on.
    pub fn line_ground(&self) -> &CellSet {
        &self.line_ground
    }

    /// The corners of the junction boxes the line's sidewalks end at, as a set of tiles: in each box the route
    /// passes, the square of sidewalk where the sidewalk she comes by ends and the one where the sidewalk she
    /// leaves by begins, the first box's from her own front door's sidewalk and the last box's to the end cell. The
    /// rest of a box `line_ground()` holds whole is ground the line has no business on.
    pub fn corners_of_the_line(&self) -> &CellSet {
        &self.corners
    }

    /// Which place of the route `tile` is in, for the milestones the page counts of a day walked again (`Place`):
    /// the route's own park's ground, then the remembered park's ground, the box at the far end of that park's
    /// street, where the remembered way overshoots, and the box of the junction where the walk before arrived at
    /// its park, which the way on starts in.
    pub fn place_at(&self, map: CityNow<'_>, tile: Cell) -> WalkPlace {
        if self.has_in_its_park(map, tile) {
            WalkPlace::Park
        } else if self.laid.remembered_park.has_cell(tile) && Tile::is_calm(map.tile_at(tile)) {
            WalkPlace::RememberedPark
        } else if self.remembered.park_junction.has_cell(tile) {
            WalkPlace::RememberedParkJunction
        } else if self.remembered.dead_end.has_cell(tile) {
            WalkPlace::DeadEnd
        } else {
            WalkPlace::None
        }
    }

    /// Whether `tile` is on ground that touches the tutorial park: either lane of a sidewalk along it
    /// (`CalmEdge.touches()`, cell grain). She has not left the way to the park there, which the back-to-the-route
    /// bubble and the director's hold read.
    pub fn touches_its_park(&self, tile: Cell) -> bool {
        self.park_edge
            .as_ref()
            .is_some_and(|edge| edge.touches(tile))
    }

    /// Whether a calm area other than the park is reachable from the doorstep's street and its two junction boxes
    /// with the route's kept ground out, the carriageway crossed only in a junction box or walked where the route lets
    /// others out by it (`roads_out()`), and the main road walked only across: the ground the day's other branches grow on.
    ///
    /// The park of the day before is taken as shut and is not counted: on the day this walk is walked it is spoiled.
    pub fn reaches_a_second_area(&self, map: CityNow<'_>) -> bool {
        let mut other_areas = CellSet::new();
        for area in map.calm_areas() {
            if area.block != self.laid.park_block {
                let calm = |tile: &Cell| Tile::is_calm(map.tile_at(*tile));
                for tile in area.rect.cells().filter(calm) {
                    other_areas.insert(tile);
                }
            }
        }
        let remembered = self.laid.remembered_park;
        let is_shut = |tile: Cell| self.laid.kept_ground.has(&tile) || remembered.has_cell(tile);
        let home = street_of(map.map, self.laid.doorstep_street);
        let lattice = map.map.lattice();
        let sources = [
            home.tile_rect(),
            lattice.box_rect(home.a()),
            lattice.box_rect(home.b()),
        ];
        let mut seen: CellSet = sources
            .into_iter()
            .flat_map(CellRect::cells)
            .filter(|tile| map.is_walkable(*tile) && !is_shut(*tile))
            .collect();
        let mut queue: Vec<Cell> = seen.iter().copied().collect();
        let has_a_main_road = map.map.main_road_corridor() >= 0;
        let is_no_way = |tile: Cell| {
            !self.laid.roads_out.has(&tile)
                && lattice.junction_at(tile) == Self::NO_JUNCTION
                && (Tile::is_road(map.tile_at(tile))
                    || has_a_main_road && map.street_kind_at(true, tile) == StreetKind::Main)
        };
        while let Some(tile) = queue.pop() {
            if other_areas.has(&tile) {
                return true;
            }
            for step in [Cell::RIGHT, Cell::LEFT, Cell::UP, Cell::DOWN] {
                let next = tile + step;
                let is_open = !is_shut(next) && map.in_bounds(next) && map.is_walkable(next);
                if is_open && !is_no_way(next) && seen.insert(next) {
                    queue.push(next);
                }
            }
        }
        false
    }

    /// Where a junction would be that a walk does not have.
    pub const NO_JUNCTION: Cell = Cell::new(-1, -1);

    /// Which of the lesson streets `lesson` is on; none for a crossing, for a lesson this walk does not teach, and on a
    /// walk too short for it.
    fn street_of_lesson(&self, lesson: &Lesson) -> Option<usize> {
        let index = usize::try_from(*self.laid.lessons.get(lesson)?).ok()?;
        (index < self.streets.len()).then_some(index)
    }

    /// Every lesson street from the one at `index` on, and then every junction box from the one she comes onto it by;
    /// only the last box past the last street.
    fn ground_from(&self, index: usize) -> Vec<CellRect> {
        let streets = self.streets[index..].iter().map(|street| street.tiles);
        streets.chain(self.boxes[index..].iter().copied()).collect()
    }

    /// Which of the lesson streets `segment` is.
    fn place_of(&self, segment: &Segment) -> Option<usize> {
        let key = segment.key();
        self.laid.lesson_streets.iter().position(|one| *one == key)
    }

    /// The sidewalk of `segment` that `chosen` gives of the line's side; an empty rect off the walk.
    fn sidewalk_of(&self, segment: &Segment, chosen: impl Fn(i64) -> i64) -> CellRect {
        self.place_of(segment)
            .map_or_else(CellRect::default, |index| {
                self.streets[index].sidewalks[chosen(self.laid.sides[index]) as usize]
            })
    }

    fn unit_at(&self, tile: Cell) -> Option<&WalkUnit> {
        self.laid.units.iter().find(|unit| unit.rect.has_cell(tile))
    }

    /// The steps count one past the last tile of `street`.
    fn steps_through(&self, street: &LessonStreet) -> i64 {
        self.laid
            .units
            .iter()
            .find(|unit| unit.rect == street.tiles)
            .map_or(0, WalkUnit::end_steps)
    }

    /// The tiles `corners_of_the_line()` answers.
    fn find_the_corners(&self, map: &CityMap) -> CellSet {
        let home = street_of(map, self.laid.doorstep_street);
        let mut found = Vec::new();
        for (index, junction) in self.laid.junctions.iter().enumerate() {
            let side_of = |street: usize| {
                let segment = street_of(map, self.laid.lesson_streets[street]);
                segment.corner_at(self.laid.sides[street], *junction)
            };
            let mut corners = Vec::new();
            if index == 0 {
                corners.push(home.corner_at(map.side_of_the_door(home), *junction));
            } else {
                corners.push(side_of(index - 1));
            }
            if index < self.streets.len() {
                corners.push(side_of(index));
            } else if self.end_cell.has_area() {
                // The walk ends at the last junction, so this is its box.
                let middle = map.lattice().box_middle(*junction);
                let at = self.end_cell.position;
                corners.push(Cell::new(
                    i32::from(f64::from(at.x) >= middle.x()),
                    i32::from(f64::from(at.y) >= middle.y()),
                ));
            }
            found.extend(
                corners
                    .into_iter()
                    .map(|corner| map.lattice().corner_rect(*junction, corner)),
            );
        }
        tiles_of(found)
    }
}

/// How closely her heading lies along a street for her to have turned onto it: the cosine of the angle between the two.
const TURNED_COSINE: f64 = 0.7;

/// A lesson street as the questions of the walk read it.
#[derive(Clone, Debug)]
struct LessonStreet {
    tiles: CellRect,
    runs_across: bool,
    /// The upper or the left one first.
    sidewalks: [CellRect; 2],
    /// The same in px.
    sidewalks_in_px: [Rect; 2],
    /// The middle of the junction she comes onto it by from home.
    arrival: Vec2,
}

impl LessonStreet {
    fn new(map: &CityMap, key: StreetId, arrival: CellRect) -> Self {
        let segment = street_of(map, key);
        let tiles = segment.tile_rect();
        let bands = map.lattice().sidewalk_bands(tiles, segment.is_horizontal());
        let sidewalks = [bands[0], bands[1]];
        Self {
            tiles,
            runs_across: segment.is_horizontal(),
            sidewalks,
            sidewalks_in_px: sidewalks.map(|band| map.grid().rect_of(band)),
            arrival: map.grid().rect_of(arrival).center(),
        }
    }

    /// The two ends of the middle of the sidewalk nearer `at`, the one she comes to last first.
    fn way_toward(&self, at: Vec2, homeward: bool) -> Vec<Vec2> {
        let [one, other] = self.sidewalks_in_px;
        let across = if self.runs_across {
            Vec2::DOWN
        } else {
            Vec2::RIGHT
        };
        let off = |band: Rect| (at - band.center()).dot(across).abs();
        let band = if off(one) <= off(other) { one } else { other };
        let half_a_tile = tuning::TILE_SIZE as f64 * 0.5;
        let half = if self.runs_across {
            Vec2::new(band.size.x() * 0.5 - half_a_tile, 0.0)
        } else {
            Vec2::new(0.0, band.size.y() * 0.5 - half_a_tile)
        };
        let (mut near, mut far) = (band.center() - half, band.center() + half);
        if far.distance_squared_to(self.arrival) < near.distance_squared_to(self.arrival) {
            std::mem::swap(&mut near, &mut far);
        }
        if homeward {
            vec![near, far]
        } else {
            vec![far, near]
        }
    }
}

/// The two boxes of the way of the day before: the junction at its park's corner, and the far end of the street along that
/// park, where who walks on as she did the day before goes too far. No area where there is none.
#[derive(Clone, Copy, Debug, Default)]
struct Remembered {
    park_junction: CellRect,
    dead_end: CellRect,
}

impl Remembered {
    fn of(map: &CityMap, laid: &LaidLessonWalk, boxes: &[CellRect]) -> Self {
        if !laid.remembered_park.has_area() {
            return Self::default();
        }
        let round_it = map.lattice().with_the_streets_round(laid.remembered_park);
        let passed = laid.junctions.iter().copied().zip(boxes.iter().copied());
        let Some((junction, park_junction)) = passed
            .skip(1)
            .find(|(_, ground)| round_it.intersects(*ground))
        else {
            return Self::default();
        };
        let dead_end = laid
            .also_open
            .iter()
            .map(|key| street_of(map, *key))
            .find(|street| street.a() == junction || street.b() == junction)
            .map_or_else(CellRect::default, |street| {
                map.lattice().box_rect(street.other_end(junction))
            });
        Self {
            park_junction,
            dead_end,
        }
    }
}

impl WalkUnit {
    /// The steps count of `tile`, one of this unit's: a street counts a step a tile along it, anything else one step in all.
    fn steps_at(&self, tile: Cell) -> i64 {
        if !self.is_street {
            return self.starts_after;
        }
        let (first, last) = (self.rect.position, self.rect.end() - Cell::ONE);
        let along = match (self.step.x, self.step.y) {
            (1.., _) => tile.x - first.x,
            (..=-1, _) => last.x - tile.x,
            (0, 1..) => tile.y - first.y,
            (0, ..=0) => last.y - tile.y,
        };
        self.starts_after + i64::from(along)
    }

    /// The steps count the next unit starts at.
    fn end_steps(&self) -> i64 {
        let size = self.rect.size;
        let long = match (self.is_street, self.step.x) {
            (false, _) => 1,
            (true, 0) => size.y,
            (true, _) => size.x,
        };
        self.starts_after + i64::from(long)
    }
}

/// The street `key` names on `map`, on which the walk was laid.
fn street_of(map: &CityMap, key: StreetId) -> &Segment {
    map.street_network()
        .by_key(key)
        .expect("a walk is laid on streets of its own map")
}

/// The screen step from `from` to the rect `to` where the two share an edge, else none.
fn step_across(to: CellRect, from: CellRect) -> Cell {
    let is_abreast_across = to.position.x < from.end().x && from.position.x < to.end().x;
    let is_abreast_up = to.position.y < from.end().y && from.position.y < to.end().y;
    if is_abreast_across && to.position.y == from.end().y {
        Cell::DOWN
    } else if is_abreast_across && to.end().y == from.position.y {
        Cell::UP
    } else if is_abreast_up && to.position.x == from.end().x {
        Cell::RIGHT
    } else if is_abreast_up && to.end().x == from.position.x {
        Cell::LEFT
    } else {
        Cell::ZERO
    }
}

/// The tiles of `rects`, one after another and each once.
fn tiles_of(rects: impl IntoIterator<Item = CellRect>) -> CellSet {
    rects.into_iter().flat_map(CellRect::cells).collect()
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
        self.beyond.iter().any(|rect| rect.has_cell(tile))
    }

    /// The screen step she comes to the junction by.
    pub fn came_by(&self) -> Cell {
        self.came
    }

    /// The screen step the route takes from the junction.
    pub fn way_on(&self) -> Cell {
        self.way_on
    }

    /// Which of the two far corners `tile` is on, as an index into `sidewalks_ahead()`; -1 for neither.
    pub fn corner_at(&self, tile: Cell) -> i64 {
        self.corners
            .iter()
            .zip(0..)
            .find(|(corner, _)| corner.has_cell(tile))
            .map_or(-1, |(_, index)| index)
    }

    /// The near stretch of each sidewalk of her own street past the junction, as tile rects.
    pub fn sidewalks_ahead(&self) -> Vec<CellRect> {
        self.ahead.clone()
    }

    /// Whether the way on is one she can walk from `tile`: in the junction's box or on the street the route takes.
    pub fn has_the_way_on_from(&self, tile: Cell) -> bool {
        self.ground.iter().any(|rect| rect.has_cell(tile))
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

#[cfg(test)]
mod tests;
