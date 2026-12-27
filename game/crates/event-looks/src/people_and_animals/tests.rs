//! What every look of the module owes whichever row it draws, so asked of all of them at once, here where all are
//! named: between two steps all of an event lies where it is drawn, not where the step left it; what is not cut into
//! slices sorts at its feet; and its caret lies over its own picture.

use super::testing::{Every, Shot, list, place, seen};
use super::{
    ChargingDogLook, DogWalkerLook, FigureLook, FlockLook, LeafBlowerLook, LooseDogLook, PartLayer,
    PursuerLook, RankLook, RatLook, SpreadLook, SteamLook,
};
use base::{CitySizes, Color, Rect, StreetLattice, Vec2};
use paint::{Drawn, Layer, Look};
use ports::{BirdSeen, Caret, EventSeen, FigurePose};
use rows::{EventCatalogue, event_def::Look as Picture};
use std::rc::Rc;

/// The look the root takes for a row of this picture, where it is one of the module's.
fn look_of(picture: Picture) -> Option<Box<dyn Look<EventSeen>>> {
    Some(match picture {
        Picture::Cat
        | Picture::Mouse
        | Picture::Yeller
        | Picture::Neighbor
        | Picture::Busker
        | Picture::Schoolchildren
        | Picture::StreetChase
        | Picture::Cyclist
        | Picture::ChattingMother
        | Picture::PosterCrew
        | Picture::PosterCrewSquare
        | Picture::FoodCart
        | Picture::ImpactCrater
        | Picture::LaneCrater
        | Picture::LoudspeakerMast => Box::new(FigureLook::new(&|name| {
            vec![PartLayer {
                picture: name.to_owned(),
                picture_b: None,
                rect: Rect::new(-9.0, -20.0, 7.0, 12.0),
            }]
        })),
        Picture::Rat => Box::new(RatLook),
        Picture::Steam => Box::new(SteamLook),
        Picture::DogWalker => Box::new(DogWalkerLook),
        Picture::LooseDog => Box::new(LooseDogLook),
        Picture::ChargingDog => Box::new(ChargingDogLook),
        Picture::LeafBlower => Box::new(LeafBlowerLook),
        Picture::Robber
        | Picture::RobberGivingChase
        | Picture::MaskedPursuer
        | Picture::DoorGuard
        | Picture::VanGuardGivingChase
        | Picture::GuardsmanGivingChase
        | Picture::PolicemanGivingChase => Box::new(PursuerLook::new(|_, _| FigurePose::Running)),
        Picture::Birds | Picture::Squirrels => Box::new(FlockLook),
        Picture::Barricade | Picture::FallenTree => Box::new(SpreadLook),
        Picture::Protest | Picture::Firefight => Box::new(RankLook),
        _ => return None,
    })
}

fn is_in_slices(picture: Picture) -> bool {
    matches!(
        picture,
        Picture::Barricade | Picture::FallenTree | Picture::Protest | Picture::Firefight
    )
}

/// Every row of the module with its look, the event in a state in which all that it can show shows.
fn everybody() -> Vec<(Box<dyn Look<EventSeen>>, EventSeen)> {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let all = rows.all().iter().chain([rows.building_rat()]);
    let mine = all.filter_map(|row| {
        let look = look_of(row.look().picture())?;
        let mut one = seen(row.id());
        one.way = 1;
        one.travelled = 30.0;
        one.clock = 1.7;
        one.age = 0.05;
        one.intensity = 0.93;
        one.caret = Some(Caret {
            is_lethal: false,
            is_hollow: false,
            strength: 1.0,
        });
        one.holds = Some((Vec2::new(6.0, 4.0), Color::WHITE));
        one.flock = [-20.0, 0.0, 20.0]
            .map(|x| BirdSeen {
                place: Vec2::new(x, x * 0.5),
                heading: Vec2::RIGHT,
                ..BirdSeen::default()
            })
            .to_vec();
        one.carried.ground = 30.0;
        one.carried.held_at = Vec2::new(6.0, 4.0);
        one.carried.dog_way = 2;
        one.carried.dog_at = Vec2::new(20.0, 6.0);
        one.carried.dog_at_before = one.carried.dog_at;
        one.carried.dog_ground = 9.0;
        one.carried.charge_pose = Some(FigurePose::Running);
        one.carried.charge_way = 1;
        one.carried.charge_into = 30.0;
        Some((look, one))
    });
    let mine: Vec<_> = mine.collect();
    assert!(mine.len() > 30, "{} rows", mine.len());
    mine
}

#[test]
fn between_two_steps_all_of_an_event_lies_where_it_is_drawn() {
    for (look, mut one) in everybody() {
        one.place_before = place();
        one.place = place() + Vec2::new(8.0, 4.0);
        let at = one.place_before.lerp(one.place, 0.25);
        // A slice stands where the body does and is not drawn between two steps.
        one.body_place = at;
        let mut there = one.clone();
        (there.place, there.place_before) = (at, at);
        let moving = Shot::between(&*look, &one, 0.25).lines;
        assert!(!moving.is_empty(), "{}", one.row.id());
        assert_eq!(
            moving,
            Shot::between(&*look, &there, 1.0).lines,
            "{}",
            one.row.id()
        );
    }
}

#[test]
fn what_is_not_cut_into_slices_sorts_at_the_events_feet() {
    for (look, one) in everybody() {
        if is_in_slices(one.row.look().picture()) {
            continue;
        }
        let shot = Shot::of(&*look, &one);
        let standing = shot.lines.iter().filter(|l| l.layer == Layer::Entities);
        for line in standing {
            assert_eq!(line.feet, place().y(), "{}: {line:?}", one.row.id());
        }
    }
}

#[test]
fn a_caret_lies_over_its_events_own_picture() {
    let sorted = |look: &dyn Look<EventSeen>, one: &EventSeen| -> Vec<Drawn> {
        let (table, mut all) = (Every::default(), list());
        look.draw(one, 1.0, &table, &mut all);
        all.sort();
        all.drawn().to_vec()
    };
    for (look, mut one) in everybody() {
        let marked = sorted(&*look, &one);
        one.caret = None;
        let bare = sorted(&*look, &one);
        assert!(marked.len() > bare.len(), "{}", one.row.id());
        assert_eq!(marked[..bare.len()], bare[..], "{}", one.row.id());
    }
}
