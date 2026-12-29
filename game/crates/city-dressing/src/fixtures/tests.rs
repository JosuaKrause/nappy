use super::*;
use base::hash::hash_text;
use base::{CitySizes, Json, OrderedMap, StreetLattice};
use facts::map::city_draft::CityDraft;
use facts::map::street_network::Segment;
use facts::{CityMap, LaidLessonWalk, TutorialRoute, WalkUnit};

fn read(path: &str) -> Json {
    let file = std::fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR")));
    Json::parse(&file.expect("a checked-in file")).expect("it is JSON")
}

/// A recorded old city and the same city drafted anew.
pub(crate) fn recorded(seed: i64, uneven: bool) -> (CityMap, CityDraft) {
    let file = read(&format!("../facts/tests/old_game/answers/city-{seed}.json"));
    drafted(&file, uneven)
}

/// The city of `file` finished as the old game made it, and drafted anew.
pub(crate) fn drafted(file: &Json, uneven: bool) -> (CityMap, CityDraft) {
    let asked: OrderedMap<String, String> = [
        ("block", "10x10"),
        ("streets-up", "80,128"),
        ("streets-across", "72,96"),
    ]
    .iter()
    .filter(|_| uneven)
    .map(|(name, said)| (name.to_string(), said.to_string()))
    .collect();
    let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
    let value = file.get("value").expect("a file holds a value");
    let rule = lattice.ground_rule();
    let map = CityMap::of_a_file(value, &lattice, &rule).expect("a finished city");
    let mut draft = CityDraft::of_a_file(value, &lattice, &rule).expect("a drafted city");
    draft.repaint();
    (map, draft)
}

/// The baked sizes, read once for all tests.
pub(crate) fn sizes() -> &'static PictureSizes {
    static SIZES: std::sync::OnceLock<PictureSizes> = std::sync::OnceLock::new();
    SIZES.get_or_init(|| {
        PictureSizes::read(&read("../rows/data/picture_sizes.json")).expect("the baked sizes")
    })
}

/// Each fixture as one line, so that a difference names it.
pub(crate) fn lines(fixtures: &CityFixtures, kind: Kind) -> Vec<String> {
    fixtures
        .of_kind(kind)
        .iter()
        .map(|one| {
            format!(
                "{:?} {:?} {:?} {:?} {:?} {:?}",
                (one.place().x, one.place().y),
                one.tile(),
                one.faces(),
                (one.foot().position, one.foot().size),
                (one.hides().position, one.hides().size),
                one.refused_extent(),
            )
        })
        .collect()
}

/// The answers of the old game in `tests/old_game/`, which `game/recordings/city-dressing/ask.sh` wrote.
pub(crate) fn answers(name: &str) -> Vec<String> {
    let path = format!("{}/tests/old_game/{name}", env!("CARGO_MANIFEST_DIR"));
    let file = std::fs::read_to_string(path).expect("a checked-in file");
    file.lines().map(str::to_owned).collect()
}

/// Every line says the same, and the first that differ are shown.
pub(crate) fn same(ours: &[String], theirs: &[String]) {
    let differ: Vec<String> = theirs
        .iter()
        .zip(ours)
        .filter(|(old, new)| old != new)
        .take(4)
        .map(|(old, new)| format!("old: {:.200}\nnew: {:.200}", old, new))
        .collect();
    assert!(differ.is_empty(), "\n{}", differ.join("\n"));
    assert_eq!(ours.len(), theirs.len());
}

/// The bytes of a place's two parts in hex, as `ask.sh`'s script writes them.
pub(crate) fn bits(of: Vec2) -> String {
    [of.x(), of.y()]
        .into_iter()
        .flat_map(|part| (part as f32).to_le_bytes())
        .map(|byte| format!("{byte:02x}"))
        .collect()
}

pub(crate) fn cells_of(of: impl IntoIterator<Item = Cell>) -> String {
    let each: Vec<String> = of.into_iter().map(|c| format!("{},{}", c.x, c.y)).collect();
    each.join(" ")
}

/// A long list by its length and the hash of its text.
pub(crate) fn summed(of: &[String]) -> String {
    format!("{} {}", of.len(), hash_text(&of.join("\n")))
}

/// Side lamps and the things in the spots too, which the game leaves out of a city.
pub(crate) fn every_kind_is_laid_as_the_old_game_lays_it(
    seed: i64,
    old: &CityMap,
    draft: &CityDraft,
    walked: &OrderedSet<Cell>,
    answers: &[String],
) {
    let kinds: Vec<Kind> = [
        Kind::StreetLamp,
        Kind::SideLamp,
        Kind::TrafficLight,
        Kind::WalkLight,
        Kind::Hydrant,
        Kind::Mailbox,
        Kind::RelayBox,
        Kind::NewsBoxes,
        Kind::BikeStand,
        Kind::Bicycle,
        Kind::Bin,
    ]
    .into();
    let trees: Vec<Fixture> = old
        .fixtures()
        .of_kind(Kind::StreetTree)
        .into_iter()
        .cloned()
        .collect();
    let ours: Vec<String> = laid_on(draft.so_far(), walked, &trees, &kinds)
        .iter()
        .map(|one| {
            format!(
                "fixture {seed} {} {} {} {} {} {}",
                one.kind() as i32,
                bits(one.place()),
                cells_of([one.tile()]),
                cells_of([one.faces()]),
                bits(one.foot().position),
                bits(one.foot().size)
            )
        })
        .collect();
    let mut theirs = answers.to_vec();
    theirs.retain(|line| line.starts_with("fixture "));
    assert!(!theirs.is_empty(), "the fixtures of city {seed}");
    same(&ours, &theirs);
}

/// Every fixture the game lays, with the corners in `walked` kept free.
pub(crate) fn laid_anew(draft: &CityDraft, walked: &OrderedSet<Cell>) -> CityFixtures {
    with_corners_walked(draft.so_far(), walked, sizes())
}

/// The corners the lessons' walks go round, as a `walk` line for each says them.
pub(crate) fn corners_in(answers: &[String]) -> OrderedSet<Cell> {
    let mut walked = OrderedSet::new();
    for walk in answers.iter().filter_map(|line| line.strip_prefix("walk ")) {
        for cell in walk.split(' ').skip(2).filter(|cell| !cell.is_empty()) {
            let (x, y) = cell.split_once(',').expect("a tile");
            let part = |of: &str| of.parse().expect("a number");
            walked.insert(Cell::new(part(x), part(y)));
        }
    }
    assert!(!walked.is_empty(), "the walks of a city");
    walked
}

#[test]
fn a_recorded_city_gets_the_fixtures_of_the_old_game() {
    for (seed, uneven) in [(4242, false), (4245, false), (4247, true)] {
        let (old, draft) = recorded(seed, uneven);
        let answers = answers(&format!("city-{seed}.txt"));
        let walked = corners_in(&answers);
        every_kind_is_laid_as_the_old_game_lays_it(seed, &old, &draft, &walked, &answers);
        let made = laid_anew(&draft, &walked);
        for kind in fixture_kinds::laid() {
            same(&lines(&made, kind), &lines(old.fixtures(), kind));
        }
    }
}

struct Lessons([TutorialRoute; 2]);

impl LessonRoutes for Lessons {
    fn route_for(&self, walk: TutorialWalk) -> Option<&TutorialRoute> {
        match walk {
            TutorialWalk::First => Some(&self.0[0]),
            TutorialWalk::Second => Some(&self.0[1]),
            TutorialWalk::None => None,
        }
    }
}

/// A walk from her street over `street` to its other end.
fn a_walk(map: &CityMap, street: &Segment) -> TutorialRoute {
    let home = map.home_street();
    let units = [street.a(), street.b()].map(|junction| WalkUnit {
        rect: map.lattice().box_rect(junction),
        step: Cell::ZERO,
        starts_after: 0,
        is_street: false,
    });
    let laid = LaidLessonWalk {
        doorstep_street: home.key(),
        junctions: vec![street.a(), street.b()],
        lesson_streets: vec![street.key()],
        lessons: OrderedMap::new(),
        sides: vec![0],
        also_open: Vec::new(),
        left_open: Vec::new(),
        park_block: Cell::ZERO,
        park_rect: base::CellRect::default(),
        park_street: None,
        remembered_park: base::CellRect::default(),
        units: units.to_vec(),
        slots: Vec::new(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: OrderedMap::new(),
        kept_ground: OrderedSet::new(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    TutorialRoute::laid(laid, map)
}

/// A lamp on a corner she walks round would stand in her way before she has learned to look: none stands on a corner of
/// the first walk or of the second, where the same city has one with no lesson.
#[test]
fn both_first_walks_keep_their_corners_free_of_lamps() {
    let (map, draft) = recorded(4242, false);
    let city = draft.so_far();
    let lamps = |made: &CityFixtures| -> Vec<Cell> {
        let of_it = made.of_kind(Kind::StreetLamp);
        of_it.iter().map(|lamp| lamp.tile()).collect()
    };
    let bare = lamps(&laid_anew(&draft, &OrderedSet::new()));
    let mut walks = Vec::new();
    for street in map.street_segments() {
        let walk = a_walk(&map, &street);
        if bare
            .iter()
            .any(|&tile| walk.corners_of_the_line().has(&tile))
        {
            walks.push(walk);
        }
    }
    let second = walks.pop().expect("a street with a lamp at its corner");
    let lessons = Lessons([walks.swap_remove(0), second]);
    let with = lamps(&fixtures_for(city, &lessons, sizes()));
    for walk in &lessons.0 {
        let corners = walk.corners_of_the_line();
        assert!(bare.iter().any(|tile| corners.has(tile)));
        assert!(!with.iter().any(|tile| corners.has(tile)));
    }
    assert!(with.len() + 4 > bare.len(), "and every other lamp stands");
}

/// A light at each arm of the main road's crossings and none elsewhere, facing who drives toward it; and the walk
/// lights stand on the sidewalk and face across the main road.
#[test]
fn lights_stand_along_the_main_road_alone() {
    let (map, draft) = recorded(4242, false);
    let made = laid_anew(&draft, &OrderedSet::new());
    let main = map.main_road_corridor();
    let heads = TrafficSignals::new(&map).heads().len();
    let lights = made.of_kind(Kind::TrafficLight);
    assert_eq!(lights.len(), heads);
    for light in &lights {
        // Whoever it stops drives toward its box and sees its face.
        let from_the_box = map.lattice().offsets_at(light.tile());
        assert!(
            from_the_box.x < 0 || from_the_box.y < 0,
            "before the crossing"
        );
        let on = light.tile() - light.faces();
        let ahead = (0..8).map(|by| on - light.faces() * by).find(|&tile| {
            let into = map.lattice().offsets_at(tile);
            into.x >= 0 && into.y >= 0
        });
        assert!(ahead.is_some(), "{:?} turns its back", light.tile());
    }
    let walk = made.of_kind(Kind::WalkLight);
    assert!(!walk.is_empty());
    let of_it = map.lattice().box_rect(Cell::new(main as i32, 0));
    let across = map.grid().rect_of(of_it).center().x();
    for light in walk {
        let toward = across - light.place().x();
        assert_eq!(light.faces(), Cell::new(toward.signum() as i32, 0));
        assert_eq!(map.laid_tile(light.tile()), TileType::Sidewalk);
    }
}

/// One lamp at a crossing of two ordinary streets, on the sidewalk at a corner between two streets, facing one of them;
/// and along the sides one lamp at the fourth tile from an end, on every side of the main road that has a clear end
/// and on a quarter of the others with neither trees nor a spot.
#[test]
fn a_crossing_has_one_lamp_and_a_quarter_of_the_bare_sides_has_one() {
    let (map, draft) = recorded(4242, false);
    let city = draft.so_far();
    let none = OrderedSet::new();
    let lamps = laid_on(city, &none, &[], &[Kind::StreetLamp]);
    let mut crossings = BTreeSet::new();
    let mut facings = BTreeSet::new();
    for lamp in &lamps {
        let tile = lamp.tile();
        let into = map.lattice().offsets_at(tile);
        assert!(into.x >= 0 && into.y >= 0, "in a box");
        let junction = Cell::new(
            map.lattice().up().index_at(i64::from(tile.x)) as i32,
            map.lattice().across().index_at(i64::from(tile.y)) as i32,
        );
        assert!(
            crossings.insert((junction.x, junction.y)),
            "two at {junction:?}"
        );
        assert!(is_ordinary(city, junction));
        assert_eq!(map.laid_tile(tile), TileType::Sidewalk);
        let faces = lamp.faces();
        let road = tile + faces * 2;
        assert_ne!(
            map.laid_tile(road),
            TileType::Building,
            "{tile:?} {faces:?}"
        );
        facings.insert((faces.x, faces.y));
    }
    let count = StreetNetwork::junction_count();
    let ordinary = (0..count.y)
        .flat_map(|y| (0..count.x).map(move |x| Cell::new(x, y)))
        .filter(|&junction| {
            is_ordinary(city, junction) && !corners_for_a_lamp(city, junction, &none).is_empty()
        });
    assert_eq!(lamps.len(), ordinary.count());
    assert_eq!(facings.len(), 4);

    let along = laid_on(city, &none, &[], &[Kind::SideLamp]);
    let of_the_main_road =
        |lamp: &&Fixture| map.is_main_road(lamp.street().runs_up, lamp.street().junction.x.into());
    let on_it = along.iter().filter(of_the_main_road).count();
    let opened = spots::openings(city);
    let clear = sides(city, base::StreetKind::Main)
        .into_iter()
        .filter(|side| {
            [false, true]
                .into_iter()
                .any(|far| spots::is_clear(side, side.stretch(far, 4, 1), 0.0, &opened))
        });
    assert_eq!(on_it, clear.count(), "each side of the main road");
    let spotted: BTreeSet<SideId> = laid_on(city, &none, &[], &fixture_kinds_of_the_spots())
        .iter()
        .map(|thing| thing.side().expect("on a side").identity())
        .collect();
    let bare = sides(city, base::StreetKind::Ordinary)
        .into_iter()
        .filter(|side| !spotted.contains(&side.identity()))
        .count();
    let share = (along.len() - on_it) as f64 / bare as f64;
    assert!((share - 0.25).abs() < 0.06, "{share}");
    assert!((farthest_of(&along) - 6.0).abs() < 0.01);
    for lamp in &along {
        let side = lamp.side().expect("on a side");
        assert!(!spotted.contains(&side.identity()));
        let at_an_end = [false, true].map(|far| side.stretch(far, 4, 1));
        assert!(
            at_an_end.iter().any(|end| end.encloses(lamp.foot())),
            "{:?}",
            lamp.place()
        );
        assert_eq!(lamp.faces(), side.toward_the_road());
    }
}

fn fixture_kinds_of_the_spots() -> Vec<Kind> {
    vec![
        Kind::Hydrant,
        Kind::Mailbox,
        Kind::RelayBox,
        Kind::NewsBoxes,
        Kind::BikeStand,
        Kind::Bicycle,
        Kind::Bin,
    ]
}

/// How far the lamp farthest off its tile's near end stands from it, in px.
fn farthest_of(lamps: &[Fixture]) -> f64 {
    let mut farthest = 0.0_f64;
    for lamp in lamps {
        let side = lamp.side().expect("on a side");
        let along = |of: Vec2| if side.runs_up() { of.y() } else { of.x() };
        for far in [false, true] {
            let tile = side.stretch(far, 4, 1);
            if tile.encloses(lamp.foot()) {
                farthest = farthest.max(if far {
                    along(tile.end()) - along(lamp.foot().end())
                } else {
                    along(lamp.foot().position) - along(tile.position)
                });
            }
        }
    }
    farthest
}

/// Her own street has nothing on its sides, and the streets of her first walks no spot, so that nothing new is met
/// while something is learned.
#[test]
fn her_own_street_and_the_lesson_streets_are_left_alone() {
    let (map, draft) = recorded(4242, false);
    let city = draft.so_far();
    let home = map.home_street().key();
    let all = [base::StreetKind::Main, base::StreetKind::Ordinary];
    let sides: Vec<StreetSide> = all.into_iter().flat_map(|kind| sides(city, kind)).collect();
    assert!(!sides.is_empty() && sides.iter().all(|side| side.street() != home));
    let lessons = lesson_streets(city);
    assert!(sides.iter().any(|side| lessons.contains(&side.street())));
    let spots = laid_on(city, &OrderedSet::new(), &[], &fixture_kinds_of_the_spots());
    assert!(!spots.is_empty());
    assert!(spots.iter().all(|thing| !lessons.contains(&thing.street())));
}
