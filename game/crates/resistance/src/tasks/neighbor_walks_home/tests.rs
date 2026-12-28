//! The neighbor's end: home before she comes, and gone once she does not look.

use super::*;
use crate::ResistanceHappenings;
use crate::tasks::lending::Bench;
use crate::tasks::pinned::OfAScene;
use crate::tasks::pursuers::Pursuers;
use crate::tasks::{ForTheTask, Ways};
use crate::testing::{Siting, Stage, town};
use base::Random;
use ports::{EventNow, FakeConfirms, FakeSweep, SeenGround, StartRule};
use rows::resistance_steps;
use std::cell::RefCell;
use std::rc::Rc;

#[test]
fn home_the_neighbor_is_lost_and_taken_once_she_does_not_see_it() {
    let mut stage = Stage::on(town());
    let row = stage.rows.neighbor_heading_home();
    let at = stage.her.place;
    let rider = stage.events.stand(EventNow::standing(&row, at));
    let steps = resistance_steps::all();
    let step = steps
        .into_iter()
        .find(|step| step.day == 10 && !step.is_pickup);
    let step = step.expect("day 10 has a task");
    let mut offer = OnOffer::of_a_place(step, at, Cell::default(), Touch::Near, REACH);
    offer.rider = Some(rider);
    let mut task = NeighborWalksHome::default();
    assert_eq!(stage.lend(|around, _| task.why_lost(&offer, around)), None);
    stage.events.live.get_mut(rider).expect("it stands").phase = EventPhase::Parked;
    let why = stage.lend(|around, _| task.why_lost(&offer, around));
    assert_eq!(why, Some("expired: the neighbor walked home into the vans"));
    // In her view it stays; the fake siting refuses that one place.
    stage.view = SeenGround {
        picture: Rect::at(at, Vec2::new(10.0, 10.0)),
        margin: 0.0,
        covered: None,
    };
    stage.ways.refused = vec![at];
    let mut bench = Bench::where_a_way(true);
    bench.lend(&mut stage, |lent| task.after(0.5, lent));
    assert!(stage.events.told.is_empty());
    stage.ways.refused.clear();
    for _ in 0..2 {
        bench.lend(&mut stage, |lent| task.after(0.5, lent));
    }
    assert_eq!(stage.events.told.len(), 1);
    assert_eq!(stage.said(), ["the neighbor is taken with the raid"]);
}

#[test]
fn warned_the_neighbor_runs() {
    let mut stage = Stage::on(town());
    let row = stage.rows.neighbor_heading_home();
    let rider = stage
        .events
        .stand(EventNow::standing(&row, stage.her.place));
    let step = resistance_steps::all()
        .into_iter()
        .find(|step| step.day == 10 && !step.is_pickup)
        .expect("day 10 has a task");
    let mut offer = OnOffer::of_a_place(step, Vec2::ZERO, Cell::default(), Touch::Near, REACH);
    offer.rider = Some(rider);
    let mut task = NeighborWalksHome::default();
    Bench::where_a_way(true).lend(&mut stage, |lent| task.done(&offer, lent));
    assert!(matches!(
        stage.events.told[..],
        [(id, EventWord::LeaveForACompletedTask)] if id == rider
    ));
}

#[test]
fn the_walk_home_goes_straight_on_to_each_of_its_corners_and_ends_at_the_doorstep() {
    let stage = Stage::on(town());
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let size = city.map.size_in_tiles();
    let mut field = vec![-1; usize::try_from(size.x * size.y).expect("tiles")];
    // Up three from where it begins, then two to the west, and a second way round that opens west on the middle of the
    // climb, which is tried before going on up where the walk has not set out already.
    let last = Cell::new(20, 20);
    let way = [
        (0, 0),
        (1, 0),
        (2, 0),
        (2, 1),
        (2, 2),
        (2, 3),
        (1, 1),
        (1, 2),
    ];
    let steps_from_home = [0, 1, 2, 3, 4, 5, 2, 3];
    for ((east, down), far) in way.into_iter().zip(steps_from_home) {
        let tile = last + Cell::new(east, down);
        field[usize::try_from(tile.y * size.x + tile.x).expect("on the map")] = far;
    }
    let walk = walk_home(city, &field, last + Cell::new(2, 3));
    let at = |east: i32, down: i32| city.tile_to_world(last + Cell::new(east, down));
    let door = city.map.doorstep_world_position();
    assert_eq!(walk, [at(2, 3), at(2, 0), door]);
}

/// Her walk home's field, laid over the town's own ground, and which of the two walks was asked for it.
struct LaidWalk {
    city: ports::FakeCity,
    field: Vec<i32>,
    name: u8,
    order: Rc<RefCell<Vec<u8>>>,
}

impl ports::KeptWalk for LaidWalk {
    fn forget(&mut self) {}
    fn lay(&mut self, _: CityNow<'_>, door: Cell, shut: &[Cell]) -> &[i32] {
        self.order.borrow_mut().push(self.name);
        let shut = shut.iter().copied().filter(|tile| *tile != door).collect();
        let (map, today) = (&self.city.map, &self.city.today);
        self.field = CityNow { map, today }.walk_field(door, &shut);
        &self.field
    }
    fn outside(&mut self, _: CityNow<'_>, _: base::CellRect, _: &[Cell]) -> &[i32] {
        panic!("not asked")
    }
}

/// Day 10's task placed on the town, with the walk it was given and which of the two walks were laid for it.
fn a_neighbor_placed() -> (Stage, OnOffer, Vec<u8>) {
    let (stage, offer, order, _) = a_neighbor_from(None);
    (stage, offer.expect("a neighbor"), order)
}

/// The same with the start a scene pins, and what is refused of it.
fn a_neighbor_from(pinned: Option<Vec2>) -> (Stage, Option<OnOffer>, Vec<u8>, Vec<String>) {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    stage.sizes = crate::testing::baked_sizes();
    let mut siting = Siting::that_allows(StartRule::LegalGround);
    siting.starts = Some(
        CityNow {
            map: &stage.city.map,
            today: &stage.city.today,
        }
        .tiles_of_type(base::TileType::Sidewalk)
        .to_vec(),
    );
    siting.by_the_view = true;
    stage.siting = Some(siting);
    let order = Rc::new(RefCell::new(Vec::new()));
    let mut walks = [0, 1].map(|name| LaidWalk {
        city: stage.city.clone(),
        field: Vec::new(),
        name,
        order: order.clone(),
    });
    let step = resistance_steps::all()
        .into_iter()
        .find(|step| step.day == 10 && !step.is_pickup)
        .expect("day 10 has a task");
    let [on_the_sidewalks, anywhere] = &mut walks;
    let mut scene = OfAScene::with(pinned);
    let offer = stage.lend(|around, beside| {
        let mut lent = Lent {
            around,
            task: &mut ForTheTask {
                confirms: &mut FakeConfirms(true),
                sender: &mut *beside.sender,
                happenings: &mut ResistanceHappenings::new(),
                cordon: &mut *beside.cordon,
                neighbors_walks: [on_the_sidewalks, anywhere],
                sweeps: [
                    [&mut FakeSweep::default(), &mut FakeSweep::default()],
                    [&mut FakeSweep::default(), &mut FakeSweep::default()],
                ],
                districts: None,
            },
            chance: &mut Random::new(7),
            ways: &mut Ways::default(),
            pursuers: &mut Pursuers::default(),
            scene: &mut scene,
            day: 10,
        };
        NeighborWalksHome::default().place(&step, Vec2::ZERO, &mut lent)
    });
    let order = order.borrow().clone();
    (stage, offer, order, scene.refusals().to_vec())
}

#[test]
fn a_pinned_neighbor_sets_out_from_there_or_not_at_all() {
    let (stage, drawn, _) = a_neighbor_placed();
    let start = stage.events.spawned[0].1.route[0];
    let (_, offer, _, refused) = a_neighbor_from(Some(start));
    assert_eq!(offer.expect("a day draws from there").at, drawn.at);
    assert_eq!(refused, [""; 0]);

    // Off the tile's middle, and beside her own door, from where the walk is far too short.
    let door = stage.city.map.doorstep_world_position();
    // The road beside it, about as long a walk away.
    let now = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let ways = [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT];
    let begins = now.world_to_tile(start);
    let mut round = (1..=4).flat_map(|far| ways.map(|way| begins + way * far));
    let roads = now.tiles_of_type(base::TileType::Road);
    let road = round.find(|tile| roads.contains(tile));
    let road = now.tile_to_world(road.expect("a street beside the start"));
    for pin in [start + Vec2::RIGHT, door, road] {
        let (stage, offer, _, refused) = a_neighbor_from(Some(pin));
        assert!(offer.is_none(), "never the nearest in its place");
        assert!(stage.events.spawned.is_empty());
        let [why] = &refused[..] else {
            panic!("one reason: {refused:?}");
        };
        let begins = format!("setup.task.neighbor {} is not a start", words::vec2(pin));
        assert!(why.starts_with(&begins), "{why}");
        assert!(why.ends_with("±8 tiles and about 55 s of walk from home, 400px or more from her"));
    }
}

/// The walk is the deadline: 55 seconds at the neighbor's pace, eight tiles more or less.
#[test]
fn the_neighbor_is_55_seconds_of_walk_from_home_along_the_sidewalks_first() {
    let (stage, offer, laid) = a_neighbor_placed();
    assert_eq!(laid, [0], "the walk with the roads left out gave one");
    let route = &stage.events.spawned[0].1.route;
    let travel = stage.city.map.ground_rule().travel();
    let walked: f64 = route
        .windows(2)
        .map(|leg| travel.length(leg[1] - leg[0]))
        .sum();
    let asked = 55.0 * stage.rows.neighbor_heading_home().speed();
    let band = 8.0 * stage.city.map.mean_tile_of_walk();
    assert!((walked - asked).abs() <= band, "{walked} of {asked}");
    let rider = offer.rider.expect("he is in the street");
    assert_eq!(rider, stage.events.spawned[0].0);
}

#[test]
fn the_neighbor_is_warned_from_36_px_and_no_farther() {
    let (mut stage, offer, _) = a_neighbor_placed();
    let at = offer.at;
    let mut warned = |off: f64| {
        let her = at + Vec2::new(off, 0.0);
        stage.lend(|around, _| {
            let (touch, reach, rider) = (offer.touch, offer.reach, offer.rider);
            contact::completes(around, &offer.step, touch, at, reach, rider, her)
        })
    };
    assert!(warned(36.0));
    assert!(!warned(36.5));
}

/// A walk that began beside her would be over before she had gone anywhere.
#[test]
fn the_neighbor_never_begins_within_400_px_of_her() {
    let mut stage = Stage::on(town());
    stage.sizes = crate::testing::baked_sizes();
    let tiles = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    }
    .tiles_of_type(base::TileType::Sidewalk)
    .to_vec();
    let mut siting = Siting::that_allows(StartRule::LegalGround);
    siting.starts = Some(tiles.clone());
    stage.siting = Some(siting);
    let size = stage.city.map.size_in_tiles();
    // Every tile is as far from home as the walk asked for.
    let field = vec![0; usize::try_from(size.x * size.y).expect("tiles")];
    let tile = tiles[0];
    let at = stage.city.tile_to_world(tile);
    let row = stage.rows.neighbor_heading_home();
    let mut task = NeighborWalksHome::default();
    for (away, offered) in [(399.5, false), (400.0, true)] {
        stage.her.place = at + Vec2::new(away, 0.0);
        let found = stage.lend(|around, _| {
            let among = StartsAmong {
                city: around.on.ground.city().expect("a city"),
                view: around.view,
                starts: around.starts,
                field: &field,
                asked: StartAsk {
                    her: around.her.place,
                    drawing: drawn(around, &row),
                    mover: None,
                    in_sight: false,
                },
            };
            task.starts.offered(0, &among)
        });
        assert_eq!(found.contains(&tile), offered, "{away}");
    }
}

/// The walk laid is taken only where its length is the deadline's: eight tiles more or less, and not a px past them.
#[test]
fn a_walk_is_as_long_as_asked_to_within_eight_tiles_either_way() {
    let stage = Stage::on(town());
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let asked = Walk {
        px: 1000.0,
        tile: 32.0,
    };
    // Across the screen, which the ground does not shorten.
    let takes = |px: f64| asked.is_as_long(&[Vec2::ZERO, Vec2::new(px, 0.0)], city);
    assert!(takes(1256.0) && takes(744.0));
    assert!(!takes(1257.0) && !takes(743.0));
}
