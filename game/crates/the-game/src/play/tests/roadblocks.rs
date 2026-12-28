//! **The roadblocks of the dark city, walked at**: a band across a sidewalk's side of the street with a guard on each post,
//! the guard the danger and the concrete none. Walking straight past is being caught; drawing the guard off and coming back
//! is the way past; and neither guard walks over a house on his way out.
//!
//! Carried from the old `tests/finale_rig.gd` and `tests/escape_roadblock_rig.gd`, with everything of the night live: her
//! own step, the events, what is sent ahead of her and the bombs. The one case of the corner stands on a drawn map with
//! the guard alone: the event and its way round the house are the game's, and what they are lent is faked.

use super::*;
use an_event::{Event, EveryAbility, compose};
use base::{Cell, CitySizes, StreetLattice};
use facts::{BodyStance, CityDraft, CityMap, EventId, Gates, Moves, TrafficSignals, WorldMap};
use finding_the_way::{ChaseWay, Navigator};
use ports::{
    AroundAnEvent, EventPhase, FakeCity, FakeCrowd, FakeEvents, FakeFronts, FakeLegs, FakeMayGoOn,
    FakePastHer, FakePlans, GroundAndPlans, HerNow, HerOnTheStreet, LampsNow, LiveEvent,
    LiveEvents, SeenGround, Spawn,
};
use rows::{EventCatalogue, PictureSizes};

/// How far past a band a walk goes, and how far short of its notice it begins.
const BEYOND: f64 = 260.0;
const SHORT: f64 = 60.0;

/// The seed the player could not get past the old game's roadblocks on, a city of its own.
const THE_PLAYERS_SEED: i64 = 4_216_201_080;

/// The last night's streets of the recorded city, with her walking.
fn night() -> Play {
    play_with(plays(), "start-escape=city")
}

/// The same of the city and the run of another number.
fn night_of(seed: i64) -> Play {
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = words::run_config("start-escape=city");
    let city = City::of_a_seed(seed, &config, &made, &mut RunTrace::new()).expect("a city");
    let run = run_of(seed, &config);
    Play::begin(plays(), config, made, run, city, "start-escape=city")
}

/// One band of the night, with the straight walk past it: the middle of the widest run of places across its street that
/// keep her clear of its concrete, from `from` to `to`.
#[derive(Clone, Copy, Debug)]
struct Band {
    at: Vec2,
    from: Vec2,
    to: Vec2,
}

/// Every band the night stands, walked both ways.
fn bands(play: &Play) -> Vec<Band> {
    let city = play.city.now();
    let plans = play.events().plans().plans().iter();
    let mut found = Vec::new();
    for plan in plans.filter(|plan| plan.row_id() == "roadblock") {
        let stance = BodyStance::of_plan(&city, plan);
        let at = stance.center();
        let network = city.map.street_network();
        let street = network.segment_containing(city.world_to_tile(plan.placed_at()));
        let street = street.expect("a band stands in a street");
        let along = if street.is_horizontal() {
            Vec2::RIGHT
        } else {
            Vec2::DOWN
        };
        let across = Vec2::new(-along.y(), along.x());
        let ground = city.tile_rect_to_world(street.tile_rect());
        let half = ground
            .size
            .dot(Vec2::new(across.x().abs(), across.y().abs()))
            * 0.5;
        let middle = ground.center() + along * (at - ground.center()).dot(along);
        let body = tuning::PLAYER_BODY_RADIUS;
        let is_clear = |offset: f64| {
            let her = middle + across * offset;
            let is_open = |at: Vec2| city.is_open(city.world_to_tile(at));
            let pieces = stance.pieces();
            [her - across * body, her, her + across * body]
                .into_iter()
                .all(is_open)
                && pieces.iter().all(|piece| {
                    let off = her - piece.center();
                    let axis = piece.axis().normalized();
                    let local = Vec2::new(off.dot(axis), off.dot(Vec2::new(-axis.y(), axis.x())));
                    let shape = piece.ground_shape();
                    let rounding = if shape.is_rect() {
                        0.0
                    } else {
                        shape.rounding_radius()
                    };
                    shape.distance_to_spine(local) >= rounding + body
                })
        };
        let (mut widest, mut run) = ((0.0, 0.0), None);
        for step in 0.. {
            let offset = -half + f64::from(step) * 4.0;
            if offset <= half && is_clear(offset) {
                let from = *run.get_or_insert(offset);
                if offset - from >= widest.1 - widest.0 {
                    widest = (from, offset);
                }
            } else {
                run = None;
            }
            if offset > half {
                break;
            }
        }
        let lane = middle + across * ((widest.0 + widest.1) * 0.5);
        let reach = plan.row().notice_within() + SHORT;
        for way in [along, -along] {
            found.push(Band {
                at,
                from: lane - way * reach,
                to: lane + way * BEYOND,
            });
        }
    }
    found
}

impl Band {
    fn way(&self) -> Vec2 {
        (self.to - self.from).normalized()
    }

    /// The live event of this band's plan, once she is near enough for it to stand.
    fn live(&self, play: &Play) -> Option<EventId> {
        let living = play.events().living();
        living.ids().iter().copied().find(|id| {
            living.now(*id).is_some_and(|event| {
                event.row.id() == "roadblock" && event.body_place.distance_to(self.at) < 48.0
            })
        })
    }
}

/// How a walk past a band went.
#[derive(Debug, Default)]
struct Went {
    /// What the day was lost to, if it was.
    lost_to: Option<String>,
    charged: bool,
    warned: bool,
}

/// A step, noting what the band's guard did in it.
fn step_noting(play: &mut Play, band: &Band, way: Vec2, runs: bool, went: &mut Went) {
    play.step(STEP, HerKeys { way, runs });
    if let Some(event) = band
        .live(play)
        .and_then(|id| play.events().living().now(id))
    {
        went.charged |= event.is.chasing;
        went.warned |= event.is.standing_for_its_notice;
    }
    went.lost_to = play.end().map(|end| end.cause.clone());
}

/// Whether the band's guard is after her in this step.
fn is_after_her(play: &Play, band: &Band) -> bool {
    let living = play.events().living();
    let event = band.live(play).and_then(|id| living.now(id));
    event.is_some_and(|event| event.is.chasing)
}

/// Straight from where she stands to the far end of the walk, and on while a guard is after her.
fn walk_on(play: &mut Play, band: &Band, went: &mut Went) {
    let way = band.way();
    for step in 0..900 {
        let her = play.day.her.now().place;
        let is_there = (band.to - her).dot(way) <= 0.0;
        if went.lost_to.is_some() || is_there && (!is_after_her(play, band) || step > 600) {
            return;
        }
        // Where the street ends she walks on into what is there.
        step_noting(play, band, way, false, went);
    }
}

fn set_down(play: &mut Play, at: Vec2) {
    put(play, at);
    walk(play, Vec2::ZERO, 1);
}

/// **Walking straight past a posted guard is being caught**: he warns her, charges, and the day is over, to him and to no
/// one else.
#[test]
fn walking_straight_past_a_posted_guard_is_caught() {
    let all = bands(&night());
    assert!(!all.is_empty(), "the night stands a roadblock");
    let mut play = night();
    for band in &all {
        try_again(&mut play);
        set_down(&mut play, band.from);
        let mut went = Went::default();
        walk_on(&mut play, band, &mut went);
        assert!(went.warned && went.charged, "{band:?}: {went:?}");
        assert_eq!(went.lost_to.as_deref(), Some("roadblock"), "{band:?}");
    }
}

/// Towards the band until his hand goes up, standing until he comes, then a run back, `aside` of straight, until he is
/// after her no more. Answers how it went.
fn lure(play: &mut Play, band: &Band, aside: f64) -> Went {
    let mut went = Went::default();
    let way = band.way();
    for _ in 0..450 {
        if went.warned || went.lost_to.is_some() {
            break;
        }
        step_noting(play, band, way, false, &mut went);
    }
    for _ in 0..150 {
        if went.charged || went.lost_to.is_some() {
            break;
        }
        step_noting(play, band, Vec2::ZERO, false, &mut went);
    }
    for _ in 0..300 {
        if went.lost_to.is_some() || !is_after_her(play, band) {
            break;
        }
        let across = Vec2::new(-way.y(), way.x());
        step_noting(
            play,
            band,
            (across * aside - way).normalized(),
            true,
            &mut went,
        );
    }
    went
}

/// Whether the band stands unmanned: it is only its barrier, with nobody at either post.
fn is_unmanned(play: &Play, band: &Band) -> bool {
    let living = play.events().living();
    band.live(play).is_some_and(|id| {
        let is_alone = living
            .now(id)
            .is_some_and(|event| event.phase == EventPhase::BarrierAlone);
        let posts = living.seen(id).and_then(|seen| seen.posts.as_ref());
        is_alone && posts.is_some_and(|posts| posts.posted.is_empty())
    })
}

/// **Luring its guard off is the way past a roadblock**: once he has given up and walked off, his partner with him, the walk
/// past the band meets no guard, and the band costs her nothing.
#[test]
fn luring_its_guard_off_is_the_way_past_a_roadblock() {
    let mut play = night();
    for band in &bands(&night()) {
        try_again(&mut play);
        set_down(&mut play, band.from);
        let lured = lure(&mut play, band, 0.0);
        assert!(
            lured.charged && lured.lost_to.is_none(),
            "{band:?}: {lured:?}"
        );
        for _ in 0..1200 {
            if is_unmanned(&play, band) || play.end().is_some() {
                break;
            }
            walk(&mut play, Vec2::ZERO, 1);
        }
        assert!(is_unmanned(&play, band), "{band:?}: a guard stays");
        set_down(&mut play, band.from);
        let mut after = Went::default();
        walk_on(&mut play, band, &mut after);
        assert!(!after.charged && !after.warned, "{band:?}: {after:?}");
        assert_eq!(after.lost_to, None, "{band:?}");
        let id = band.live(&play);
        let landed = id.map(|id| LiveEvents::landed(play.events().living(), id));
        assert_eq!(landed.map(|landed| landed.ever), Some(0.0), "{band:?}");
    }
}

/// The same streets again, as on the section's next try.
fn try_again(play: &mut Play) {
    play.begin_the_section(Section::City);
    let mode = play.flow().mode().number();
    play.go_on_from(mode);
}

/// The night of the player's own seed, on which a guard he did not see made the city one he could not get out of: at
/// every band of it walking straight past is caught, and drawing the guard off and walking on is not.
#[test]
fn the_players_seed_is_passable_past_its_roadblocks() {
    let all = bands(&night_of(THE_PLAYERS_SEED));
    assert!(!all.is_empty(), "it stands a roadblock");
    let mut play = night_of(THE_PLAYERS_SEED);
    for band in &all {
        try_again(&mut play);
        set_down(&mut play, band.from);
        let mut posted = Went::default();
        walk_on(&mut play, band, &mut posted);
        assert_eq!(posted.lost_to.as_deref(), Some("roadblock"), "{band:?}");
        try_again(&mut play);
        set_down(&mut play, band.from);
        let lured = lure(&mut play, band, 0.0);
        assert!(
            lured.charged && lured.lost_to.is_none(),
            "{band:?}: {lured:?}"
        );
        for _ in 0..1200 {
            if is_unmanned(&play, band) || play.end().is_some() {
                break;
            }
            walk(&mut play, Vec2::ZERO, 1);
        }
        set_down(&mut play, band.from);
        let mut after = Went::default();
        walk_on(&mut play, band, &mut after);
        assert!(
            !after.charged && after.lost_to.is_none(),
            "{band:?}: {after:?}"
        );
    }
}

/// **Neither guard walks over a house**: the one who is shaken off and his partner from the far post leave over ground
/// somebody may stand on, from wherever she is as they set off, straight back along the street or aside of it.
#[test]
fn neither_guard_walks_off_over_a_building() {
    let (mut walked, mut far_walked) = (0, 0);
    let mut play = night();
    let all = bands(&play);
    for (band, aside) in all.iter().zip([-1.0, 1.0].into_iter().cycle()) {
        try_again(&mut play);
        set_down(&mut play, band.from);
        lure(&mut play, band, aside);
        for _ in 0..1200 {
            let Some(id) = band.live(&play) else { break };
            let living = play.events().living();
            let (Some(now), Some(seen)) = (living.now(id), living.seen(id)) else {
                break;
            };
            let near = (now.phase == EventPhase::Leaving).then_some(now.place);
            let far = seen.posts.as_ref().and_then(|posts| posts.far_guard);
            walked += usize::from(near.is_some());
            far_walked += usize::from(far.is_some());
            for place in near.into_iter().chain(far.map(|far| far.place)) {
                let tile = play.city.now().world_to_tile(place);
                assert!(
                    play.city.now().is_walkable(tile),
                    "{band:?}: a guard at {tile:?}"
                );
            }
            if now.phase == EventPhase::BarrierAlone || play.end().is_some() {
                break;
            }
            walk(&mut play, Vec2::ZERO, 1);
        }
    }
    assert!(
        walked > 0 && far_walked > 0,
        "{walked} and {far_walked} steps seen"
    );
}

/// Her street of the drawn corner, in tiles: six wide, running up the screen to the cross street.
const HER_STREET: (i32, i32, i32, i32) = (10, 8, 6, 40);
/// How wide the house between her street and the next is, how deep the cross street over both, and how wide the map.
const HOUSE: i32 = 2;
const CROSS_STREET: i32 = 6;
const ACROSS: i32 = 28;

/// **A street that ends at a corner**: her street meets a cross street, which runs on past a house and turns back down
/// the next street, as wide as hers. All else is house, so the only way on from the end of her street is round it.
fn corner_map(lattice: &StreetLattice) -> CityMap {
    let (left, top, wide, deep) = HER_STREET;
    let next = left + wide + HOUSE;
    let is_street = |x: i32, y: i32| {
        let is_in = |from: i32| (from..from + wide).contains(&x);
        let is_down = (top..top + deep).contains(&y) && (is_in(left) || is_in(next));
        let is_across = (top - CROSS_STREET..top).contains(&y) && (left..next + wide).contains(&x);
        is_down || is_across
    };
    let rows: Vec<String> = (0..top + deep)
        .map(|y| {
            let row = (0..ACROSS).map(|x| if is_street(x, y) { '.' } else { '#' });
            row.collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    CityDraft::drawn(lattice, &rows)
        .expect("letters it knows")
        .finish()
}

/// Whether her body fits there.
fn fits(ground: &FakeCity, at: Vec2) -> bool {
    let reach = tuning::PLAYER_BODY_RADIUS - 1.0;
    let ways = [Vec2::ZERO, Vec2::RIGHT, Vec2::LEFT, Vec2::DOWN, Vec2::UP];
    ways.into_iter().all(|way| {
        let tile = ground.world_to_tile(at + way * reach);
        ground.in_bounds(tile) && ground.is_walkable(tile)
    })
}

/// How far her body fits from `at` along `way`, up to `limit`.
fn open_along(ground: &FakeCity, at: Vec2, way: Vec2, limit: f64) -> f64 {
    let mut gone = 0.0;
    while gone < limit && fits(ground, at + way * (gone + 4.0)) {
        gone += 4.0;
    }
    gone
}

/// The way on where the ground ahead stops her: of the two square to `heading`, the one that is open further.
fn the_way_round(ground: &FakeCity, at: Vec2, heading: Vec2) -> Vec2 {
    let side = Vec2::new(-heading.y(), heading.x());
    let ways = [side, -side].map(|way| (way, open_along(ground, at, way, BEYOND)));
    let best = if ways[1].1 > ways[0].1 {
        ways[1]
    } else {
        ways[0]
    };
    best.0
}

/// How a walk round the corner went: whether he charged, how many corners she turned and whether he caught her.
#[derive(Debug, Default)]
struct RoundTheCorner {
    charged: bool,
    turned: u32,
    caught: bool,
}

/// She walks up the far side of her street from out of a guard's notice, past his post at `post_row`, turns the corners
/// round the house once he charges and walks on, until he has her or has given her up.
fn walk_round_the_corner(post_row: i32) -> RoundTheCorner {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.escape_roadblock();
    let map = corner_map(&lattice);
    let (left, _, wide, _) = HER_STREET;
    let grid = map.grid();
    let post = grid.middle_of(Cell::new(left + 1, post_row));
    let lane = grid.middle_of(Cell::new(left + wide - 1, 0)).x();
    let lights = TrafficSignals::new(&map);
    let mut ground = FakeCity::new(map);
    let (mut plans, mut moves, gates) = (FakePlans::default(), Moves::default(), Gates::default());
    let mut chase = ChaseWay::new();
    let (mut told, mut to_others, mut orders) = (Vec::new(), Vec::new(), Vec::new());
    let (mut crowd, mut huts) = (FakeCrowd::default(), FakeCrowd::default());
    let mut trace = RunTrace::new();
    let sizes = Rc::new(PictureSizes::default());

    // Twice his notice short of the band, walking up the screen; the house is on her right.
    let mut at = Vec2::new(lane, post.y() + 2.0 * row.notice_within());
    let (mut heading, mut is_beside_the_house) = (Vec2::UP, false);
    let mut her = HerNow::standing(at, heading);
    let mut event = Event::new(
        EventId {
            seat: 0,
            filling: 1,
        },
        &Spawn::at(&row, post, Vec2::DOWN),
        Some(&her),
        &mut GroundAndPlans {
            ground: &mut ground,
            ways: &Navigator,
            plans: &mut plans,
            moves: &mut moves,
            gates: &gates,
            told: &mut told,
        },
        &sizes,
        compose(&row, &EveryAbility),
    );
    let mut went = RoundTheCorner::default();
    for _ in 0..1800 {
        if went.caught || went.charged && !event.now().is.chasing {
            break;
        }
        // Three tiles of open ground on the house's side is a corner, where no doorway is so deep. She turns it round the
        // house: into the cross street, and where the house ends once more, down the next street.
        let depth = 3.0 * tuning::TILE_SIZE as f64;
        let house_side = Vec2::new(-heading.y(), heading.x());
        let is_open = open_along(&ground, at, house_side, depth) >= depth;
        if went.charged && went.turned < 2 && is_beside_the_house && is_open {
            (heading, went.turned) = (house_side, went.turned + 1);
            is_beside_the_house = false;
        }
        is_beside_the_house |= !is_open;
        if !fits(&ground, at + heading * tuning::WALK_SPEED * STEP) {
            heading = the_way_round(&ground, at, heading);
        }
        let next = at + heading * tuning::WALK_SPEED * STEP;
        if fits(&ground, next) {
            at = next;
        }
        her = HerNow::standing(at, heading);
        her.velocity = heading * tuning::WALK_SPEED;
        event.mind_her(&her);
        let on_the_street = HerOnTheStreet {
            ground: her.ground,
            going: her.velocity,
            crossings: Vec::new(),
            horn_seconds: 0.0,
        };
        event.step(
            &mut AroundAnEvent {
                lands: None,
                her: Some(&her),
                on_the_street: &on_the_street,
                baby: &ports::BabyNow::awake(),
                rows: &rows,
                on: GroundAndPlans {
                    ground: &mut ground,
                    ways: &Navigator,
                    plans: &mut plans,
                    moves: &mut moves,
                    gates: &gates,
                    told: &mut told,
                },
                others: &FakeEvents::default(),
                to_others: &mut to_others,
                view: &SeenGround::around(at),
                ways: &Navigator,
                chase: &mut chase,
                may_go_on: &FakeMayGoOn::default(),
                legs: &FakeLegs::default(),
                turns: &FakePastHer::default(),
                past_her: &FakePastHer::default(),
                fronts: &FakeFronts::default(),
                lamps: &LampsNow::default(),
                placards_point_at: None,
                lights: &lights,
                passers_by: &mut crowd,
                huts: &mut huts,
                orders: &mut orders,
                trace: &mut trace,
            },
            STEP,
        );
        went.charged |= event.now().is.chasing;
        went.caught = event.ends_her_day_at(&ground, &Navigator, &her);
    }
    went
}

/// **A posted guard follows her round the corner**: walking straight past his post and turning the corners round the house
/// she walked beside, so that it stands between them, is caught as a straight walk is, with the band one, two and three
/// tiles short of the cross street.
#[test]
fn a_posted_guard_follows_her_round_the_corner() {
    for post_row in [1, 2, 3].map(|short| HER_STREET.1 + short) {
        let went = walk_round_the_corner(post_row);
        assert!(went.charged && went.turned > 0, "{post_row}: {went:?}");
        assert!(went.caught, "{post_row}: {went:?}");
    }
}
