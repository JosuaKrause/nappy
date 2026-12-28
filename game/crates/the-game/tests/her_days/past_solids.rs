//! Her walk past the solid things of the streets and the parks: the posts of a car-free street, the footing of a
//! statue or fountain, and the lanes and trunks of the parks. Carries her walks of `test_bollards.gd`,
//! `test_monument_footing.gd`, `test_park_lanes.gd` and `test_park_trunks.gd`.
//!
//! The bodies are the ones a day's street things stand on a real city (`street-things`), and she is moved by her own
//! slide. Where one walk asks about one thing alone, the rest of the street is left out, as the old rigs left it out.

use crate::rig;
use base::floats::deg_to_rad;
use base::{Rect, Vec2, tuning};
use facts::{WorldMap as _, map::world_map::OpenGround};
use her::{Her, HerMakeup};
use ports::{
    HerFigure, HerKeys, HerOrder, Slide as _, SolidNearHer, SolidShape, SolidThings as _,
    TakesOrders as _,
};
use rows::picture_names::MONUMENT_FOOTING_RADIUS;
use slide::BodySlide;
use street_things::StreetThings;

/// The city whose first row of posts, statue and fountain are walked at.
const CITY: i64 = 1000;
/// How far before what is walked at she sets off.
const RUN_UP: f64 = 120.0;
const RADIUS: f64 = tuning::PLAYER_BODY_RADIUS;

/// Where her stroller's circle lies with her facing `way`.
fn stroller(way: Vec2) -> Option<Vec2> {
    Some(way * RADIUS)
}

/// A straight sweep of her body in steps of `step`, with her facing `facing`, until something stops her: how far she
/// got, at most `distance`.
fn sweep(
    from: Vec2,
    heading: Vec2,
    facing: Vec2,
    distance: f64,
    step: f64,
    solid: &SolidNearHer,
) -> f64 {
    let (mut at, mut walked) = (from, 0.0);
    while walked < distance {
        let pushed = BodySlide.push(at, stroller(facing), heading * step, solid);
        if !pushed.met.is_empty() {
            break;
        }
        at = pushed.to;
        walked += step;
    }
    walked
}

/// The posts of the first row on the map: along which line the row stands and where each post stands across it, in
/// their order. A row stands across its street, so the street runs along `x` where its posts share one `x`.
struct Row {
    along: f64,
    across: Vec<f64>,
    /// Whether the street runs up the screen.
    runs_up: bool,
}

impl Row {
    fn of(posts: &[Vec2]) -> Self {
        let first = posts[0];
        let runs_up = posts[1].y() == first.y();
        let along = if runs_up { first.y() } else { first.x() };
        let spacing = first.distance_to(posts[1]);
        let mut across = Vec::new();
        for post in posts {
            let (on, off) = if runs_up {
                (post.y(), post.x())
            } else {
                (post.x(), post.y())
            };
            let follows = across
                .last()
                .is_none_or(|last: &f64| (off - last - spacing).abs() < 1e-6);
            if on != along || !follows {
                break;
            }
            across.push(off);
        }
        Self {
            along,
            across,
            runs_up,
        }
    }

    fn heading(&self) -> Vec2 {
        if self.runs_up {
            Vec2::DOWN
        } else {
            Vec2::RIGHT
        }
    }

    fn sideways(&self) -> Vec2 {
        if self.runs_up {
            Vec2::RIGHT
        } else {
            Vec2::DOWN
        }
    }

    /// A place `along` the street and `across` it.
    fn at(&self, along: f64, across: f64) -> Vec2 {
        if self.runs_up {
            Vec2::new(across, along)
        } else {
            Vec2::new(along, across)
        }
    }

    fn across_of(&self, place: Vec2) -> f64 {
        if self.runs_up { place.x() } else { place.y() }
    }

    fn first(&self) -> f64 {
        self.across[0]
    }

    fn last(&self) -> f64 {
        self.across[self.across.len() - 1]
    }
}

/// The posts' own bodies, and nothing else of the street.
fn posts_of(things: &StreetThings, row: &Row) -> SolidNearHer {
    let mut found = SolidNearHer::new();
    things.solid_within(
        Rect::at(row.at(row.along, row.first()), Vec2::ZERO).grow(200.0),
        &mut found,
    );
    found.retain(|solid| {
        matches!(solid.shape, SolidShape::Disc(_))
            && row
                .across
                .iter()
                .any(|&across| solid.at == row.at(row.along, across))
    });
    assert_eq!(
        found.len(),
        row.across.len(),
        "every post of the row has its body"
    );
    found
}

/// The posts, the pavement beside them and the pavement across, walked at straight.
#[test]
fn a_row_of_posts_stops_her_and_the_sidewalks_beside_it_do_not() {
    let made = rig::made();
    let city = rig::city(CITY, &made);
    let map = city.now().map;
    let row = Row::of(&map.post_positions());
    assert!(row.across.len() > 3, "{:?}", row.across);
    let things = rig::street_things(&city, &made);
    let posts = posts_of(&things, &row);
    let band = map.lattice().streets(row.runs_up).road_px();
    let spacing = row.across[1] - row.across[0];
    let margin = (band - (row.across.len() - 1) as f64 * spacing) * 0.5;
    let band_starts = row.first() - margin;
    let tile = tuning::TILE_SIZE as f64;
    let cases = [
        ("a post", row.first(), false),
        (
            "the gap between two posts",
            (row.across[0] + row.across[1]) * 0.5,
            false,
        ),
        ("the pavement beside the row", band_starts - tile, true),
        (
            "the pavement on the other side",
            band_starts + band + tile,
            true,
        ),
    ];
    for (what, across, passes) in cases {
        let start = row.at(row.along - RUN_UP, across);
        let walked = sweep(
            start,
            row.heading(),
            row.heading(),
            RUN_UP * 2.0,
            8.0,
            &posts,
        );
        assert_eq!(
            walked >= RUN_UP * 2.0,
            passes,
            "walking at {what} she gets {walked} px"
        );
    }
    // Facing need not be the way she goes: from nine places across the band, turned to either side, she stops.
    for degrees in [0.0, 30.0, 45.0] {
        for side in [-1.0, 1.0] {
            let facing = row.heading().rotated(deg_to_rad(degrees * side));
            for step in 0..9 {
                let across = row.first() + (row.last() - row.first()) * f64::from(step) / 8.0;
                let start = row.at(row.along - RUN_UP, across);
                let walked = sweep(start, row.heading(), facing, RUN_UP * 2.0, 8.0, &posts);
                assert!(
                    walked < RUN_UP,
                    "from {step}, turned {}, she gets {walked} px",
                    degrees * side
                );
            }
        }
    }
}

/// Holding a diagonal she slides along the row and gets past it only round its end, never through it.
#[test]
fn a_held_diagonal_gets_her_past_a_row_of_posts_only_round_its_end() {
    let made = rig::made();
    let city = rig::city(CITY, &made);
    let row = Row::of(&city.now().map.post_positions());
    let things = rig::street_things(&city, &made);
    let posts = posts_of(&things, &row);
    let along_from = OpenGround::new(base::GroundRule::shipped()).goes_along_a_wall_from();
    for side in [-1.0, 1.0] {
        let held = (row.heading() + row.sideways() * side).normalized();
        for step in 0..7 {
            let across =
                row.first() - 30.0 + (row.last() - row.first() + 60.0) * f64::from(step) / 6.0;
            let start = row.at(row.along - 60.0, across);
            let (mut at, mut crossed, mut past) = (start, None, false);
            for _ in 0..240 {
                at = BodySlide
                    .slide(at, stroller(held), held * 8.0, &posts, along_from)
                    .to;
                let progress = (at - start).dot(row.heading());
                if crossed.is_none() && progress > 60.0 {
                    crossed = Some(row.across_of(at));
                }
                if progress > 60.0 + 2.0 * RADIUS + 20.0 {
                    past = true;
                    break;
                }
            }
            let crossed = crossed
                .unwrap_or_else(|| panic!("she never crossed, holding {held:?} from {step}"));
            assert!(past, "holding {held:?} from {step} she is held at {at:?}");
            assert!(
                crossed <= row.first() || crossed >= row.last(),
                "through the row at {crossed}"
            );
        }
    }
}

/// The same on the day as the page walks it: held keys, her step, her slide and everything the day put there.
#[test]
fn on_a_day_of_the_game_a_row_of_posts_holds_her_keys() {
    let made = rig::made();
    let city = rig::city(CITY, &made);
    let row = Row::of(&city.now().map.post_positions());
    let middle = (row.first() + row.last()) * 0.5;
    let start = row.at(row.along - 60.0, middle);
    let mut play = rig::begin(
        CITY,
        rig::run(2, 1),
        &format!("invincible=1&{}", rig::at(start)),
        &made,
    );
    let keys = HerKeys {
        way: row.heading(),
        runs: false,
    };
    for _ in 0..90 {
        play.step(1.0 / 30.0, keys);
        let came = (play.day().her().now().place - start).dot(row.heading());
        assert!(came < 60.0, "she is {came} px on, past the row at 60");
    }
    let came = (play.day().her().now().place - start).dot(row.heading());
    assert!(
        came > 60.0 - 2.0 * RADIUS - 12.0,
        "she reaches the row: {came}"
    );
}

/// Her at `from`, facing `way`, as a day makes her.
pub fn mother(from: Vec2, way: Vec2) -> Her {
    let makeup = HerMakeup {
        figure: HerFigure {
            is_the_father: false,
            is_carrying: false,
        },
        step_rate: Vec2::new(1.0, 1.0),
        lead_grows: Vec2::ZERO,
    };
    let mut her = Her::new(makeup, from, way);
    her.carry_out(&[HerOrder::ResetAt(from, way)]);
    her
}

/// A statue or a fountain stops her on its footing from every side, and she goes by beside it.
#[test]
fn a_monuments_footing_stops_her_from_every_side() {
    let made = rig::made();
    let city = rig::city(CITY, &made);
    let map = city.now().map;
    let things = rig::street_things(&city, &made);
    let monuments: Vec<(Vec2, base::Cell)> = map
        .blocks_with_plans()
        .into_iter()
        .filter_map(|block| {
            let layout = map.layout_of(block)?;
            layout
                .has_monument()
                .then(|| (map.grid().rect_of(layout.monument_rect()).center(), block))
        })
        .collect();
    assert!(monuments.len() > 1, "a statue and a fountain");
    let allowed = MONUMENT_FOOTING_RADIUS + RADIUS;
    for (center, block) in monuments {
        let mut solid = SolidNearHer::new();
        things.solid_within(Rect::at(center, Vec2::ZERO).grow(4.0), &mut solid);
        solid.retain(|solid| solid.at == center);
        assert_eq!(solid.len(), 1, "the monument of {block:?} has one body");
        for step in 0..8 {
            let heading = Vec2::RIGHT.rotated(base::angles::TAU * f64::from(step) / 8.0);
            let start = center - heading * RUN_UP;
            let walked = sweep(start, heading, heading, RUN_UP * 2.0, 4.0, &solid);
            let nearest = RUN_UP - walked;
            assert!(
                walked < RUN_UP && nearest >= allowed - 4.0,
                "{block:?} side {step}: {nearest} px"
            );
            assert!(
                nearest <= allowed + RADIUS + 8.0,
                "{block:?} side {step} stops far off: {nearest}"
            );
            let beside = heading.orthogonal() * (allowed + 10.0);
            let past = sweep(
                start + beside,
                heading,
                heading.orthogonal(),
                RUN_UP * 2.0,
                4.0,
                &solid,
            );
            assert!(
                past >= RUN_UP * 2.0,
                "{block:?} side {step}: held beside it after {past} px"
            );
        }
        // Held keys walk round its base and never through it.
        let mut her = mother(center - Vec2::DOWN * RUN_UP, Vec2::DOWN);
        let keys = HerKeys {
            way: Vec2::DOWN,
            runs: false,
        };
        let world = OpenGround::new(base::GroundRule::shipped());
        let mut closest = f64::INFINITY;
        for _ in 0..90 {
            let now = her.step(1.0 / 30.0, &keys, &world, &BodySlide, &solid);
            her.end_the_step();
            closest = closest.min(now.place.distance_to(center));
        }
        assert!(
            closest >= allowed - 1.0 && closest < allowed + RADIUS + 8.0,
            "{block:?}: {closest}"
        );
    }
}
