//! Carried over from `tests/test_roadblock_men.gd`: **nothing of a roadblock or a checkpoint is drawn over a man who
//! stands in front of it, and a man behind the army's fence is seen through it**, for the police's and the army's, on
//! a street running up the screen and one running across, in every form the game stands one in: the one that shuts its
//! street, the open one from either curb, the three bodies of the wall between two districts, an alley's mouth, and a
//! checkpoint's booths with the boom between them, lowered and raised.
//!
//! It stands in the root since the guarantee spans where a row's pieces lie, how they are cut and sorted, where a man
//! stands and what the pictures show there. The looks are the root's own, and the pixels are read off the PNGs the
//! pages are baked from.

use super::*;
use base::{Cell, CellRect, GroundShape};
use facts::plan::barriers::{
    alley_mouth_body_reach, place_hard_on, sealed_draft, sealed_variant,
};
use facts::ways::dug_up::StreetSpread;
use facts::{CityDraft, CityMap, CityNow, EventPlan, Today, WorldMap, hut_doorway};
use paint::Shape;
use ports::{GuardNow, PostsSeen};
use rows::barrier_kit::ARMY_FROM_DAY;
use rows::city_kit::drawn_art::{self, SOLID};
use rows::event_boxes;

/// How much of him, in px up from his feet, is his boots. A man behind a row that lies across the screen has the wire
/// on the ground behind it nearer to the viewer than himself, and that may stand before his boots and nothing above.
const HIS_BOOTS: f64 = 9.0;
/// Beside a row that lies down the screen, and before one, a loop of wire that lies nearer than he does may touch a
/// toe: this many px and no more.
const A_TOE: usize = 2;
/// How much of him, in px down from the top of his helmet, is his head: nothing lies over it, wherever he stands.
const HIS_HEAD: f64 = 12.0;
/// How far up from his feet, in px, his belt is. Behind the army's fence its rail and the two wires next to it run
/// together there; above it lie mesh and single wires alone.
const HIS_BELT: f64 = 18.0;

/// One body as it stands: its plan, and how the boom it stands as is.
struct Body {
    plan: EventPlan,
    boom_raised: bool,
}

impl Body {
    fn of(plan: EventPlan) -> Self {
        Self {
            plan,
            boom_raised: false,
        }
    }
}

/// One picture of the list, where it lies in the world, what of it shows and at which height it sorts.
struct Laid {
    name: String,
    on: Rect,
    /// The upper left corner of the whole picture in the world, and which part of it is laid.
    corner: Vec2,
    is_mirrored: bool,
    feet: f64,
    /// The body that drew it, and its place in the list.
    of: usize,
    at_line: usize,
}

/// A city of streets as the lattice lays them, and the alleys of `alleys`.
fn streets(lattice: &StreetLattice, alleys: &[CellRect]) -> CityMap {
    let letter = |x: i32, y: i32| {
        let off = lattice.offsets_at(Cell::new(x, y));
        let road = |vertical: bool, at: i32| at >= 0 && lattice.streets(vertical).is_road(at.into());
        if road(true, off.x) || road(false, off.y) {
            '='
        } else if off.x >= 0 || off.y >= 0 {
            '.'
        } else {
            '#'
        }
    };
    let rows: Vec<String> = (0..60)
        .map(|y| (0..60).map(|x| letter(x, y)).collect())
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(lattice, &rows).expect("letters it knows");
    for &alley in alleys {
        draft.add_alley(alley);
    }
    draft.finish()
}

/// What an event shows of `body` once it stands, as far as the looks of barriers read it.
fn seen_of(map: &dyn WorldMap, body: &Body) -> EventSeen {
    let row = body.plan.row();
    let stance = BodyStance::of_plan(map, &body.plan);
    let mut seen = EventSeen::of(&EventNow::standing(row, stance.center()));
    seen.facing = body.plan.faces();
    seen.axis = stance.spine_along(body.plan.faces());
    seen.body_place = stance.center();
    let sides = row.look().guard_sides();
    if !sides.is_empty() {
        seen.posts = Some(PostsSeen {
            chaser_side: 0,
            posted: sides.iter().map(|&side| side as i32).collect(),
            far_guard: None,
        });
    }
    if row.detains_her() || row.is_a_boom() {
        seen.doorway = hut_doorway(Some(map), stance.center());
        seen.guard = Some(GuardNow {
            is_a_boom: row.is_a_boom(),
            is_raised: body.boom_raised,
            moved_at: f64::NEG_INFINITY,
            detains_her: row.detains_her(),
            detains_again: false,
            inspects_her: false,
            is_chatting: false,
            has_chatted: false,
            is_warning: false,
            is_gone: false,
            detain_distance: 0.0,
            detains_for: 0.0,
            feet: stance.center() + event_boxes::hut_guard_beside(seen.doorway),
        });
    }
    seen.stance = Some(Rc::new(stance));
    seen
}

/// Whether the pixel of the world at `at` shows something of `laid` that is more than half opaque.
fn shows(laid: &Laid, x: i64, y: i64) -> bool {
    let art = drawn_art::picture(&laid.name);
    let (px, py) = (
        (x as f64 - laid.corner.x()).round() as i64,
        (y as f64 - laid.corner.y()).round() as i64,
    );
    let px = if laid.is_mirrored {
        art.width() - 1 - px
    } else {
        px
    };
    laid.on.has_point(Vec2::new(x as f64, y as f64)) && art.shows(px, py, SOLID)
}

/// Whether what `part` shows at (`x`, `y`) is a body and not mesh, wire or a rail one sees past: it and every pixel
/// round it are opaque.
fn is_solid(part: &Laid, x: i64, y: i64) -> bool {
    let art = drawn_art::picture(&part.name);
    let (px, py) = (
        (x as f64 - part.corner.x()).round() as i64,
        (y as f64 - part.corner.y()).round() as i64,
    );
    (py - 1..=py + 1).all(|y| (px - 1..=px + 1).all(|x| art.shows(x, y, SOLID)))
}

/// Draws `bodies` together on `day` and holds every man of them to what is sorted in front of him.
fn check(what: &str, made: &Made, map: &CityMap, day: i64, bodies: &[Body], men: usize) {
    let looks = EventLooks::of(&DaySpec::for_day(day, 210.0), &made.sizes);
    let pictures = made.pictures();
    let mut drawn = list();
    let mut ends = Vec::new();
    let today = Today::new(map);
    let now = CityNow { map, today: &today };
    let seen: Vec<EventSeen> = bodies.iter().map(|body| seen_of(&now, body)).collect();
    for one in &seen {
        looks.draw(one, 1.0, pictures, &mut drawn);
        ends.push(drawn.drawn().len());
    }
    let (mut rows, mut guards) = (Vec::new(), Vec::new());
    for (at_line, line) in drawn.drawn().iter().enumerate() {
        if line.layer != paint::Layer::Entities {
            continue;
        }
        let (picture, on, from, is_mirrored) = match line.what {
            Shape::Picture {
                picture, on, turn, ..
            } => (picture, on, Vec2::ZERO, turn.is_mirrored),
            Shape::Part { picture, part, on } => (picture, on, part.position, false),
            _ => continue,
        };
        let name = pictures.name(picture).to_owned();
        let laid = Laid {
            corner: on.position - from,
            on,
            is_mirrored,
            feet: line.feet,
            of: ends.partition_point(|&end| end <= at_line),
            at_line,
            name,
        };
        if laid.name.starts_with("illustrated/barrier-kit/") {
            rows.push(laid);
        } else if laid.name.starts_with("illustrated/guard/")
            || laid.name.starts_with("illustrated/policeman/")
        {
            guards.push(laid);
        }
    }
    assert!(!rows.is_empty(), "{what}: nothing of the barrier is drawn");
    assert_eq!(guards.len(), men, "{what}: men stand at it");
    for him in &guards {
        // Where his feet are on the ground: his picture's lower edge, up by what it holds under them.
        let feet = him.on.end().y() - roadblock_man(false).foot().y();
        let shown = drawn_art::picture(&him.name)
            .drawn_rect()
            .expect("a man is drawn");
        let top = him.on.position.y() + shown.position.y();
        let stands_behind = !seen[0].axis.y().abs().gt(&seen[0].axis.x().abs())
            && feet < seen[0].body_place.y();
        let first = bodies[0].plan.row();
        let is_checkpoint = first.detains_her() || first.is_a_boom();
        let (left, right) = (him.on.position.x() as i64, him.on.end().x().ceil() as i64);
        let (from, to) = (him.on.position.y() as i64, him.on.end().y().ceil() as i64);
        let (mut hidden, mut above_boots, mut solid, mut on_head) = (0, 0, 0, 0);
        let mut by = Vec::new();
        for part in &rows {
            // A part level with his feet counts as covering him, but for one his own event drew before him, under him.
            let is_under = part.feet < him.feet
                || (part.feet == him.feet && part.of == him.of && part.at_line < him.at_line);
            if is_under {
                continue;
            }
            for y in from..to {
                for x in left..right {
                    if !(shows(him, x, y) && shows(part, x, y)) {
                        continue;
                    }
                    let y_of = y as f64;
                    hidden += 1;
                    solid += usize::from(y_of < feet - HIS_BELT && is_solid(part, x, y));
                    on_head += usize::from(y_of < top + HIS_HEAD);
                    above_boots += usize::from(y_of < feet - HIS_BOOTS);
                    if !by.contains(&part.name) {
                        by.push(part.name.clone());
                    }
                }
            }
        }
        let place = Vec2::new(him.on.center().x(), feet) - seen[0].body_place;
        if stands_behind && day >= ARMY_FROM_DAY && !is_checkpoint {
            assert!(
                solid == 0 && on_head == 0,
                "{what}: the man at {place:?} is not seen through the fence ({hidden} px of him under mesh and wire, \
                 {solid} above his belt under something solid, {on_head} on his head, by {by:?})"
            );
            continue;
        }
        assert!(
            above_boots == 0 && (stands_behind || hidden <= A_TOE),
            "{what}: the man at {place:?} is drawn over ({hidden} px of him, {above_boots} above his boots, by {by:?})"
        );
    }
}

#[test]
fn nothing_of_a_roadblock_or_a_checkpoint_is_drawn_over_a_man_before_it() {
    let made = Made::of(&table()).expect("the table is read");
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let by = |id: &str| rows.by_id(id).expect("a row");
    let tile = lattice.sizes().tile();
    let middle_of = |cell: Cell| {
        Vec2::new(
            (f64::from(cell.x) + 0.5) * f64::from(tile.x),
            (f64::from(cell.y) + 0.5) * f64::from(tile.y),
        )
    };
    // A block's inside, three tiles past the first junction.
    let in_a_block = lattice.box_rect(Cell::new(1, 1)).end() + Cell::new(3, 3);
    let map = streets(&lattice, &[]);
    for runs_up in [false, true] {
        let segment = map
            .street_segments()
            .into_iter()
            .find(|street| street.a() == Cell::new(1, 1) && street.is_horizontal() != runs_up)
            .expect("a street from the first junction");
        // The alley that runs the way the street does, through a block.
        let alley = if runs_up {
            CellRect::new(in_a_block.x - 2, in_a_block.y - 1, 6, 2)
        } else {
            CellRect::new(in_a_block.x - 1, in_a_block.y - 2, 2, 6)
        };
        let with_an_alley = streets(&lattice, &[alley]);
        for day in [ARMY_FROM_DAY - 1, ARMY_FROM_DAY] {
            let force = if day == ARMY_FROM_DAY {
                "army's"
            } else {
                "police's"
            };
            let way = if runs_up { "up" } else { "across" };
            let whose = format!("the {force}, street running {way}");
            let today = Today::new(&map);
            let now = CityNow {
                map: &map,
                today: &today,
            };
            let wall = place_hard_on(&rows, now, &segment, "roadblock", true, None);
            assert_eq!(wall.len(), 3, "a wall is three bodies");
            let road = wall[StreetSpread::ROAD as usize].placed_at();
            let section = lattice.streets(runs_up);
            let toward = if runs_up { Vec2::RIGHT } else { Vec2::DOWN };
            let to_the_curb = toward * (section.road_px() * 0.5 - section.sidewalk_px() * 0.25);
            let lone = |id: &str, at: Vec2| vec![Body::of(EventPlan::new(&by(id), at, &[]))];
            for (form, bodies) in [
                ("shutting it", lone("closing_roadblock", road)),
                (
                    "open below or on the right",
                    lone("roadblock", road - to_the_curb),
                ),
                (
                    "open above or on the left",
                    lone("roadblock", road + to_the_curb),
                ),
            ] {
                check(&format!("{whose}, {form}"), &made, &map, day, &bodies, 2);
            }
            let wall: Vec<Body> = wall.into_iter().map(Body::of).collect();
            let what = format!("{whose}, a wall between two districts");
            check(&what, &made, &map, day, &wall, 4);
            let mut mouth = sealed_draft(&by("roadblock"), true);
            let reach = alley_mouth_body_reach(&lattice, !runs_up);
            mouth.body = by("roadblock")
                .body()
                .reshaped(GroundShape::point(reach));
            let mouth = EventPlan::new(&mouth.build(), middle_of(in_a_block), &[]);
            let what = format!("{whose}, an alley's mouth");
            check(&what, &made, &with_an_alley, day, &[Body::of(mouth)], 2);
            for raised in [false, true] {
                let door: Vec<Body> = map
                    .door_positions(&segment)
                    .into_iter()
                    .enumerate()
                    .map(|(at, place)| {
                        let id = if at == StreetSpread::ROAD as usize {
                            "checkpoint_gate"
                        } else {
                            "checkpoint_hut"
                        };
                        let mut plan = EventPlan::new(&sealed_variant(&by(id), true), place, &[]);
                        plan.face(if runs_up { Vec2::DOWN } else { Vec2::RIGHT });
                        Body {
                            plan,
                            boom_raised: raised,
                        }
                    })
                    .collect();
                let arm = if raised { "up" } else { "down" };
                let what = format!("{whose}, a checkpoint with its boom {arm}");
                check(&what, &made, &map, day, &door, 2);
            }
        }
    }
}
