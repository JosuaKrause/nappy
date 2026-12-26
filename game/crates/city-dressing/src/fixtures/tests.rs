use super::*;
use base::hash::hash_text;
use base::{CitySizes, Json, OrderedMap, StreetLattice};
use facts::CityMap;
use facts::map::city_draft::CityDraft;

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

pub(crate) fn sizes() -> PictureSizes {
    PictureSizes::read(&read("../rows/data/picture_sizes.json")).expect("the baked sizes")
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
    with_corners_walked(draft.so_far(), walked, &sizes())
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
