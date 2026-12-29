//! Carried over from `tests/test_atlas_events.gd`: every picture an event's look can draw, and what stands for it in a
//! badge or a thought, is on the page of the sheets the old suite named for it, since a name no page holds draws
//! nothing. It stands here since who is drawn from a model is this part's to say.

use super::*;
use base::{CitySizes, StreetLattice};
use ports::{FigurePose, LooksTo, ModelledFigure, StandsNow, StandsOn};
use rows::barrier_kit::{self, Force};
use rows::city_kit::drawn_art;
use rows::event_def::Look;
use rows::event_pictures::{self, family_sources, silhouette_of};
use rows::sidewalk_filling::{self, SidewalkFilling};
use rows::street_loop::{self, StreetLoop};
use rows::{EventCatalogue, EventDef, VehicleKit, car_crash, sidewalk_people, site_crew};
use std::collections::{BTreeMap, BTreeSet};
use std::rc::Rc;

/// The page of the men drawn from a model, of the dogs, and of the escape building's rooms.
const MEN: &str = "men";
const DOGS: &str = "dogs";
const ROOMS: &str = "escape_rooms";

const BASEMENT: &str = "illustrated/escape-basement/";
const WAYS: [&str; 4] = ["east", "south", "west", "north"];

/// Every picture of `figure` in every pose it has a picture of, every way, over more ground than any cycle covers and
/// in every way of standing.
fn all_of(figure: ModelledFigure) -> BTreeSet<String> {
    const POSES: [FigurePose; 15] = [
        FigurePose::Standing,
        FigurePose::Alert,
        FigurePose::Lunging,
        FigurePose::Walking,
        FigurePose::Running,
        FigurePose::Holding,
        FigurePose::Creeping,
        FigurePose::Fleeing,
        FigurePose::Jogging,
        FigurePose::Sitting,
        FigurePose::Rising,
        FigurePose::WalkingBarking,
        FigurePose::RunningBarking,
        FigurePose::AlertBarking,
        FigurePose::Ranting,
    ];
    // A figure has a pose where the art has its first picture.
    let has = |pose| drawn_art::has_picture(&figure.picture(pose, 0, 0.0, None));
    let mut found = BTreeSet::new();
    for pose in POSES.into_iter().filter(|&pose| has(pose)) {
        for way in 0..8 {
            found.extend((0..200).map(|n| figure.picture(pose, way, f64::from(n) * 1.01, None)));
        }
    }
    if !has(FigurePose::Standing) {
        return found;
    }
    for weight in [StandsOn::Both, StandsOn::Left, StandsOn::Right] {
        for looks in [LooksTo::Ahead, LooksTo::Left, LooksTo::Right] {
            for (breathes_out, has_its_eyes_shut) in
                [(false, false), (false, true), (true, false), (true, true)]
            {
                let stands = StandsNow {
                    breathes_out,
                    weight,
                    looks,
                    has_its_eyes_shut,
                };
                let all_ways =
                    (0..8).map(|way| figure.picture(FigurePose::Standing, way, 0.0, Some(stands)));
                found.extend(all_ways);
            }
        }
    }
    found
}

/// Each picture `row`'s look can draw, with its page.
fn pages_of(row: &EventDef) -> BTreeMap<String, String> {
    let look = row.picture();
    let mut pages = BTreeMap::new();
    let mut put = |picture: String, page: &str| {
        pages.insert(picture, page.to_owned());
    };
    let of_the_rest = match (VehicleKit::driving_as(look), look) {
        (_, Look::CarAccident) => car_crash::PAGE,
        (_, Look::CollapsedFrontage) => street_loop::FALLS_PAGE,
        (Some(driving), _) => driving.page(),
        (None, _) => event_pictures::ATLAS_GROUP,
    };
    for picture in family_sources(look) {
        put(picture, of_the_rest);
    }
    for standing in VehicleKit::standing_as(look) {
        for picture in standing.standing_pictures() {
            put(picture, standing.page());
        }
    }
    if let Some(filling) = SidewalkFilling::drawn_as(look) {
        for picture in filling.pictures() {
            put(picture, sidewalk_filling::PAGE);
        }
        let theirs = if look == Look::Roadworks {
            site_crew::PAGE
        } else {
            sidewalk_people::PAGE
        };
        for picture in filling.people().iter().flat_map(|one| one.pictures()) {
            put(picture, theirs);
        }
    }
    for its in barrier_kit::drawn_as(look) {
        put(its.picture(), barrier_kit::PAGE);
    }
    if look != Look::CollapsedFrontage
        && let Some(round) = StreetLoop::drawn_as(look)
    {
        // The water of each street is a page of its own, named for it, and what stands still beside it is one page.
        // What never moves is on the page of the lamps and bollards it stands among.
        for (runs_up, is_paved) in [(false, false), (false, true), (true, false), (true, true)] {
            let loop_of = round.on_a_street(runs_up, is_paved);
            let stands_still = loop_of.parts().iter().all(|part| !part.moves());
            for part in loop_of.parts() {
                for picture in part.pictures() {
                    let page = if stands_still {
                        "street_kit".to_owned()
                    } else if part.moves() {
                        let file = picture.rsplit('/').next().expect("a name");
                        format!("{}_{}", row.id(), &file[..file.len() - 3])
                    } else {
                        format!("{}_still", row.id())
                    };
                    put(picture.clone(), &page);
                }
            }
        }
    }
    for &figure in modelled(look) {
        for picture in all_of(figure) {
            let page = if picture.contains("-dog/") { DOGS } else { MEN };
            put(picture, page);
        }
    }
    if look == Look::LeafBlower {
        for way in WAYS {
            for n in 0..40 {
                put(format!("illustrated/sweeper/stand_{way}_{}", n / 2), MEN);
                put(format!("illustrated/sweeper/air_{way}_{n}"), MEN);
            }
        }
    }
    if look == Look::Steam {
        for (stem, count) in [("steam_rise", 15), ("steam", 16), ("steam_end", 15)] {
            for n in 0..count {
                put(format!("{BASEMENT}{stem}_{n}"), ROOMS);
            }
        }
    }
    if look == Look::Rat {
        for way in paint::SHADOW_WAYS {
            for n in 0..6 {
                put(format!("{BASEMENT}rat_run_{way}_{n}"), ROOMS);
            }
            for n in 0..2 {
                put(format!("{BASEMENT}rat_wait_{way}_{n}"), ROOMS);
            }
        }
    }
    pages
}

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

#[test]
fn every_picture_a_look_can_draw_is_on_its_page() {
    let listed = drawn_art::on_the_pages();
    let rows = catalogue();
    // The basement's rat is no row of a day's own.
    let every: Vec<_> = rows.all().iter().chain([rows.building_rat()]).collect();
    let mut looks = Vec::new();
    let mut wrong = BTreeSet::new();
    for row in every {
        let look = row.picture();
        // A look drawn only in its badge (the explosion's) has nothing in the world to list.
        if !row.look().is_drawn_in_the_world() || looks.contains(&look) {
            continue;
        }
        looks.push(look);
        let pages = pages_of(row);
        assert!(!pages.is_empty(), "{} has no picture listed", row.id());
        for (picture, page) in pages {
            let on = listed.get(&picture).map(|on| on.page.as_str());
            if on != Some(page.as_str()) {
                wrong.insert(format!(
                    "{picture} of {} is not on {page}: {on:?}",
                    row.id()
                ));
            }
        }
    }
    for look in [Look::LeafBlower, Look::Steam, Look::Rat] {
        assert!(looks.contains(&look), "no row is drawn as {look:?}");
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}

/// A badge shows a silhouette off a page the thing in the street draws from, and a badge or a thought shows it in its
/// colors, never by a page of numbers.
#[test]
fn every_badge_silhouette_is_on_a_page_of_the_thing() {
    let listed = drawn_art::on_the_pages();
    let rows = catalogue();
    let mut wrong = BTreeSet::new();
    for row in rows.all().iter().filter(|row| row.picture() != Look::None) {
        let look = row.picture();
        let mut pages = vec![
            event_pictures::ATLAS_GROUP,
            MEN,
            DOGS,
            "vehicle_police_car",
            "vehicle_fire_truck",
        ];
        pages.extend(VehicleKit::standing_as(look).map(VehicleKit::page));
        if SidewalkFilling::drawn_as(look).is_some() {
            pages.push(sidewalk_filling::PAGE);
        }
        if look == Look::CarAccident {
            pages.push(car_crash::PAGE);
        }
        if !barrier_kit::drawn_as(look).is_empty() {
            pages.push(barrier_kit::PAGE);
        }
        // Steam is met in the escape's building alone, which holds its rooms' page.
        if look == Look::Steam {
            pages.push(ROOMS);
        }
        for force in [Force::Police, Force::Army] {
            let badge = silhouette_of(look, force);
            assert!(!badge.is_empty(), "{} has nothing for its badge", row.id());
            let body = &badge[0];
            let on = listed.get(body).map(|on| on.page.as_str());
            if !on.is_some_and(|page| pages.contains(&page)) {
                wrong.insert(format!("the badge {body} of {} is on {on:?}", row.id()));
            }
            let thought = thought_picture_of(&rows::PictureSizes::default(), look, force);
            for part in badge.iter().map(String::as_str).chain(thought.names()) {
                if listed.get(part).is_none_or(|on| on.is_by_number) {
                    wrong.insert(format!("{part} of {} is not there in its colors", row.id()));
                }
            }
        }
    }
    assert!(wrong.is_empty(), "{wrong:#?}");
}
