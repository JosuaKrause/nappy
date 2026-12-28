//! **The roadblocks of the dark city, walked at**: a band across a sidewalk's side of the street with a guard on each post,
//! the guard the danger and the concrete none. Walking straight past is being caught; drawing the guard off and coming back
//! is the way past; and neither guard walks over a house on his way out.
//!
//! Carried from the old `tests/finale_rig.gd` and `tests/escape_roadblock_rig.gd`, with everything of the night live: her
//! own step, the events, what is sent ahead of her and the bombs.

use super::*;
use facts::{BodyStance, EventId};
use ports::{EventPhase, LiveEvents};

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
