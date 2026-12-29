use super::*;
use base::{CitySizes, StreetLattice};
use rows::body_spec::Lie;
use rows::event_def::Look;
use rows::picture_sizes::LOOKS;
use rows::{EventCatalogue, EventDef, barrier_kit, event_pictures};
use std::rc::Rc;

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

/// Where a look's silhouette lies among the sheets: the folder of its picture, and the picture's name in it. Nothing for
/// a look with no silhouette.
fn silhouette_place(look: Look) -> Option<(String, String)> {
    let silhouette = event_pictures::silhouette_of(look, barrier_kit::Force::Police);
    let (folder, name) = silhouette.first()?.rsplit_once('/')?;
    Some((folder.to_owned(), name.to_owned()))
}

/// The family of a look whose sheet says how it is laid, `None` for a picture of an event's own, which the parts of
/// its row decide.
fn family_of_its_sheet(folder: &str, name: &str) -> Option<LookFamily> {
    let sheet = folder.strip_prefix("illustrated/")?;
    Some(match sheet {
        "dog-walker" => LookFamily::DogWalker,
        "loose-dog" => LookFamily::LooseDog,
        "charging-dog" => LookFamily::ChargingDog,
        "sweeper" => LookFamily::LeafBlower,
        "sidewalk-fillings" => LookFamily::SidewalkFilling,
        "event-vehicles" => LookFamily::Vehicle,
        "car-crash" => LookFamily::Crash,
        "burst-water-main" | "house-falls" | "works-fence" => LookFamily::StreetLoop,
        "escape-basement" if name.starts_with("rat") => LookFamily::Rat,
        "escape-basement" => LookFamily::Steam,
        "barrier-kit" if name.starts_with("hut") => LookFamily::Checkpoint,
        "barrier-kit" if name.starts_with("boom") => LookFamily::Boom,
        "barrier-kit" => LookFamily::Roadblock,
        // A man known by his reach for her comes after her; known otherwise he only goes about.
        "robber" | "guard" | "policeman" if name.starts_with("lunge") => LookFamily::Pursuer,
        "robber" | "shouter" => LookFamily::Figure,
        _ => panic!("no rule says which family draws what lies on the sheet {folder}"),
    })
}

/// The family of a look drawn from a picture of its own, read off the parts of the row that shows it.
fn family_of_its_parts(row: &EventDef) -> LookFamily {
    let look = row.look().picture();
    if !row.look().is_drawn_in_the_world() {
        LookFamily::Plain
    } else if event_pictures::rolls_on_its_wheels(look) {
        LookFamily::Vehicle
    } else if row.is_a_flock() {
        LookFamily::Flock
    } else if row.body().lies() == Lie::Along {
        LookFamily::Rank
    } else if row.body().lies() == Lie::Spread {
        // What casts no shadow lies flat against the house it was, and nothing of it stands in the street.
        if row.look().casts_a_shadow() {
            LookFamily::Spread
        } else {
            LookFamily::Plain
        }
    } else if !row.look().casts_a_shadow() && !row.moves() {
        // Flames on the building they burn.
        LookFamily::Fire
    } else {
        LookFamily::Figure
    }
}

#[test]
fn every_look_is_drawn_by_the_family_its_sheet_or_its_row_asks_for() {
    let catalogue = catalogue();
    for look in LOOKS {
        if look == Look::None {
            assert_eq!(look_family(look), LookFamily::Plain);
            continue;
        }
        let (folder, name) =
            silhouette_place(look).unwrap_or_else(|| panic!("{} has no silhouette", look.name()));
        let asked = family_of_its_sheet(&folder, &name).unwrap_or_else(|| {
            let row = catalogue
                .all()
                .iter()
                .find(|row| row.look().picture() == look);
            family_of_its_parts(row.unwrap_or_else(|| panic!("no row shows {}", look.name())))
        });
        assert_eq!(look_family(look), asked, "{}", look.name());
    }
}
