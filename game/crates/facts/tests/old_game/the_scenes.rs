//! The map of an authored scene beside the old game's: the city of each recipe it built, with what the scene shows laid on it
//! here, asked what `game/recordings/facts/scenes.gd` asked, to the bit.
//!
//! Each scene is asked in the script's three states, `built`, `painted` and `dawned`, and in each with its edges on and, as
//! `whole`, through the map a scene's dawn is planned on.

use crate::asking::{Answers, Asking, Inputs};
use crate::files;
use crate::the_city::{any_tile, ask_all, cells, digest, digest_of_cells, movers};
use base::{Cell, CellRect, CitySizes, Json, OrderedSet, RunTrace, StreetLattice};
use facts::{
    AuthoredScene, CityDraft, CityMap, CityNow, CityState, DawnWishes, Stretch, Tile, Today,
    WorldMap,
};

struct Scene {
    name: String,
    day: i64,
    city: CityDraft,
    scene: AuthoredScene,
}

impl Scene {
    /// The scene the old game wrote as `name`.
    fn read(name: &str) -> Self {
        let text = files::text(&format!("scene-{name}.json"));
        let file = Json::parse(&text).unwrap_or_else(|why| panic!("{name}: {why:?}"));
        let of = |field: &str| file.get(field).unwrap_or_else(|| panic!("{name}: {field}"));
        let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
        let value = of("city").get("value").expect("a file holds a value");
        let city = CityDraft::of_a_file(value, &lattice, &lattice.ground_rule())
            .unwrap_or_else(|why| panic!("{name}: {} {}", why.at, why.why));
        let mut scene = AuthoredScene::default();
        if let [x, y, across, down] = wholes(of("window"))[..] {
            scene.window = CellRect::new(x, y, across, down);
            scene.has_exterior = true;
        }
        if let Some(runs) = of("stretch").as_list() {
            let mut stretch = Stretch::default();
            for run in runs {
                let [y, first, last] = wholes(run)[..] else {
                    panic!("{name}: a run of three numbers");
                };
                for x in first..=last {
                    let tile = Cell::new(x, y);
                    stretch.tiles.insert(tile, city.laid().laid_tile(tile));
                }
            }
            scene.stretch = Some(stretch);
            scene.dawn_tiles = city.tiles_snapshot();
        }
        assert!(scene.has_exterior || scene.stretch.is_some(), "{name}");
        Self {
            name: name.to_owned(),
            day: i64::from(wholes(&Json::List(vec![of("day").clone()]))[0]),
            city,
            scene,
        }
    }

    /// The city with the scene laid on it.
    fn laid(&self) -> CityDraft {
        let mut city = self.city.clone();
        city.lay_a_scene(self.scene.clone());
        city
    }
}

/// The numbers of a list; none of what is no list.
fn wholes(of: &Json) -> Vec<i32> {
    let of = of.as_list().unwrap_or_default();
    of.iter()
        .map(|number| number.as_i64().expect("a whole number") as i32)
        .collect()
}

#[test]
fn a_scenes_map_answers_as_the_old_game_does() {
    let mut asking = Asking::of("scenes");
    for name in files::text("scenes.list").lines() {
        let scene = Scene::read(name);
        let built = scene.laid().finish();
        let whole = built.whole_city();
        let as_laid = Today::new(&built);
        ask(
            &mut asking,
            [&built, &whole],
            &as_laid,
            &format!("{name} built"),
            true,
        );
        let mut painted = scene.laid();
        painted.repaint();
        let painted = painted.finish();
        let label = format!("{name} painted");
        ask(
            &mut asking,
            [&painted, &painted.whole_city()],
            &Today::new(&painted),
            &label,
            true,
        );
        let mut dawned = as_laid;
        let mut state = CityState::new();
        let mut trace = RunTrace::new();
        for day in 1..=scene.day {
            state.begin_day(built.plans_by_block(), day, &mut trace);
        }
        let wishes = DawnWishes {
            day: scene.day,
            ..DawnWishes::default()
        };
        dawned.repaint(&built, &state, &wishes, &mut trace);
        let label = format!("{} dawned", scene.name);
        ask(&mut asking, [&built, &whole], &dawned, &label, false);
    }
    asking.finish();
}

/// One state of a scene, through the map that shows the scene and through that of its whole city, on the same day.
fn ask(
    asking: &mut Asking,
    [shown, whole]: [&CityMap; 2],
    today: &Today,
    label: &str,
    is_laid: bool,
) {
    for (map, label) in [(shown, label.to_owned()), (whole, format!("{label} whole"))] {
        let now = CityNow { map, today };
        asking.ask(&format!("a tile of the scene {label}"), |i, o| {
            scene_tile(i, o, &now)
        });
        asking.ask(&format!("the ground of the scene {label}"), |_, o| {
            scene_ground(o, &now, is_laid)
        });
        ask_all(asking, map, today.clone(), &label);
    }
}

fn scene_tile(i: &mut Inputs, o: &mut Answers, now: &CityNow) {
    let tile = any_tile(i, now.map);
    o.whole(now.tile_at(tile) as i64);
    o.yes(now.map.in_stretch(tile));
    o.yes(now.map.is_void(tile));
    o.yes(now.is_cut_off(tile));
    o.yes(now.is_open(tile));
    o.whole(now.tile_type_at_world(now.tile_to_world(tile)) as i64);
}

fn scene_ground(o: &mut Answers, now: &CityNow, is_laid: bool) {
    let bytes = |o: &mut Answers, of: &[u8]| digest(o, of.iter().map(|byte| i64::from(*byte)));
    let field = |o: &mut Answers, of: Vec<i32>| digest(o, of.into_iter().map(i64::from));
    o.yes(now.map.has_stretch());
    bytes(o, &now.tile_types());
    for kind in Tile::EVERY {
        digest_of_cells(o, now.tiles_of_type(kind).iter());
    }
    digest_of_cells(o, now.calm_tiles().iter());
    bytes(o, now.walk_tiles());
    let doorstep = now.world_to_tile(now.map.doorstep_world_position());
    field(o, now.walk_field(doorstep, &OrderedSet::new()));
    for mover in movers() {
        field(o, now.ground_for(mover));
    }
    if is_laid {
        cells(o, now.map.chalk_marks().tiles().iter());
    }
}
