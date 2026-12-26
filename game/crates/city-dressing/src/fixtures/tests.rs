use super::*;
use base::{CitySizes, Json, OrderedMap, StreetLattice};
use facts::map::city_draft::CityDraft;
use facts::{CityMap, TutorialRoute};
use rows::day_spec::TutorialWalk as Walk;

struct NoLessons;
impl LessonRoutes for NoLessons {
    fn route_for(&self, _walk: Walk) -> Option<&TutorialRoute> {
        None
    }
}

fn read(path: &str) -> Json {
    let file = std::fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR")));
    Json::parse(&file.expect("a checked-in file")).expect("it is JSON")
}

/// A recorded old city and the same city drafted anew.
pub(crate) fn recorded(seed: i64, uneven: bool) -> (CityMap, CityDraft) {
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
    let file = read(&format!("../facts/tests/old_game/answers/city-{seed}.json"));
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
fn lines(fixtures: &CityFixtures, kind: Kind) -> Vec<String> {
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

/// The lamps of the crossings differ where a lesson's walk keeps its corners, which `routes` lays; all else is compared.
#[test]
fn a_recorded_city_gets_the_fixtures_of_the_old_game() {
    for (seed, uneven) in [(4242, false), (4245, false), (4247, true)] {
        let (old, draft) = recorded(seed, uneven);
        let made = fixtures_for(draft.so_far(), &NoLessons, &sizes());
        for kind in fixture_kinds::laid() {
            let ours = lines(&made, kind);
            let theirs = lines(old.fixtures(), kind);
            if kind == Kind::StreetLamp {
                let differ = theirs.iter().filter(|one| !ours.contains(one)).count();
                assert!(
                    ours.len() - theirs.len() <= 4,
                    "city {seed}: {} lamps for {}",
                    ours.len(),
                    theirs.len()
                );
                assert!(differ <= 6, "city {seed}: {differ} of {} lamps", ours.len());
            } else {
                assert_eq!(ours, theirs, "city {seed} {kind:?}");
            }
        }
    }
}
