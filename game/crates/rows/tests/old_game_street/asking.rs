//! The other half of `game/recordings/rows/street_asking.gd`: the same questions in the same order.

use crate::answers::{Answers, Said, ends, list};
use base::{Cell, CellRect, Rect, Vec2, palette};
use rows::city_kit::{Entrance, WindowLook};
use rows::event_def::Look;
use rows::sidewalk_filling::Place;
use rows::{
    PlacePerson, barrier_kit, car_crash, crane_load, kit_fire, sidewalk_filling, site_crew,
    street_filling, street_loop, trash_kit, vehicle_kit, wall_fall,
};
use rows::{WallFall, wall_fall::Wall};

const LOOKS: [Look; 62] = [
    Look::None,
    Look::Cat,
    Look::Mouse,
    Look::Yeller,
    Look::DogWalker,
    Look::Cafe,
    Look::DeliveryVan,
    Look::Busker,
    Look::Roadworks,
    Look::FireEngine,
    Look::BurningBuilding,
    Look::BurntShell,
    Look::LooseDog,
    Look::Stall,
    Look::LeafBlower,
    Look::Birds,
    Look::Cyclist,
    Look::IceCreamVan,
    Look::Lorry,
    Look::ChargingDog,
    Look::ChattingMother,
    Look::PoliceCar,
    Look::PosterCrew,
    Look::PosterCrewSquare,
    Look::Roadblock,
    Look::UnmarkedVan,
    Look::Robber,
    Look::RiotVan,
    Look::ArmyTruck,
    Look::Barricade,
    Look::Protest,
    Look::Firefight,
    Look::FallenTree,
    Look::CarAccident,
    Look::Skip,
    Look::Scaffolding,
    Look::BurstMain,
    Look::MovingVan,
    Look::BurntOutCar,
    Look::CollapsedFrontage,
    Look::WorksFence,
    Look::CheckpointHut,
    Look::CheckpointGate,
    Look::ImpactCrater,
    Look::MaskedPursuer,
    Look::Steam,
    Look::LoudspeakerMast,
    Look::Neighbor,
    Look::DoorGuard,
    Look::RobberGivingChase,
    Look::VanGuardGivingChase,
    Look::PolicemanGivingChase,
    Look::GuardsmanGivingChase,
    Look::Explosion,
    Look::ClosingRoadblock,
    Look::LaneCrater,
    Look::Squirrels,
    Look::Schoolchildren,
    Look::StreetChase,
    Look::FoodCart,
    Look::RepairVan,
    Look::Rat,
];

const WINDOW_LOOKS: [WindowLook; 87] = [
    WindowLook::LitKitchenTable,
    WindowLook::DarkKitchenTable,
    WindowLook::LitKitchenTableMirrored,
    WindowLook::DarkKitchenTableMirrored,
    WindowLook::LitKitchenRefrigerator,
    WindowLook::DarkKitchenRefrigerator,
    WindowLook::LitKitchenRefrigeratorMirrored,
    WindowLook::DarkKitchenRefrigeratorMirrored,
    WindowLook::LitKitchenStove,
    WindowLook::DarkKitchenStove,
    WindowLook::LitKitchenStoveMirrored,
    WindowLook::DarkKitchenStoveMirrored,
    WindowLook::LitBathroomTowels,
    WindowLook::DarkBathroomTowels,
    WindowLook::LitBathroomTowelsMirrored,
    WindowLook::DarkBathroomTowelsMirrored,
    WindowLook::LitBathroomMirror,
    WindowLook::DarkBathroomMirror,
    WindowLook::LitBathroomMirrorMirrored,
    WindowLook::DarkBathroomMirrorMirrored,
    WindowLook::LitBathroomShower,
    WindowLook::DarkBathroomShower,
    WindowLook::LitBathroomShowerMirrored,
    WindowLook::DarkBathroomShowerMirrored,
    WindowLook::LitLivingShelves,
    WindowLook::DarkLivingShelves,
    WindowLook::LitLivingShelvesMirrored,
    WindowLook::DarkLivingShelvesMirrored,
    WindowLook::LitLivingDoorway,
    WindowLook::DarkLivingDoorway,
    WindowLook::LitLivingDoorwayMirrored,
    WindowLook::DarkLivingDoorwayMirrored,
    WindowLook::LitLivingLamp,
    WindowLook::DarkLivingLamp,
    WindowLook::LitLivingLampMirrored,
    WindowLook::DarkLivingLampMirrored,
    WindowLook::LitLivingBooks,
    WindowLook::DarkLivingBooks,
    WindowLook::LitLivingBooksMirrored,
    WindowLook::DarkLivingBooksMirrored,
    WindowLook::LitBedroomDrawers,
    WindowLook::DarkBedroomDrawers,
    WindowLook::LitBedroomDrawersMirrored,
    WindowLook::DarkBedroomDrawersMirrored,
    WindowLook::LitBedroomBed,
    WindowLook::DarkBedroomBed,
    WindowLook::LitBedroomBedMirrored,
    WindowLook::DarkBedroomBedMirrored,
    WindowLook::LitBlind,
    WindowLook::DarkBlind,
    WindowLook::LitCat,
    WindowLook::DarkCat,
    WindowLook::LitDrawn,
    WindowLook::DarkDrawn,
    WindowLook::LitFlowers,
    WindowLook::DarkFlowers,
    WindowLook::LitShutters,
    WindowLook::DarkShutters,
    WindowLook::LitCooler,
    WindowLook::DarkCooler,
    WindowLook::LitBathroomWashing,
    WindowLook::DarkBathroomWashing,
    WindowLook::LitBathroomWashingMirrored,
    WindowLook::DarkBathroomWashingMirrored,
    WindowLook::LitBedroomAiring,
    WindowLook::DarkBedroomAiring,
    WindowLook::LitBedroomAiringMirrored,
    WindowLook::DarkBedroomAiringMirrored,
    WindowLook::LitLivingShelvesFilm,
    WindowLook::DarkLivingShelvesFilm,
    WindowLook::LitLivingDoorwayFilm,
    WindowLook::DarkLivingDoorwayFilm,
    WindowLook::Boarded,
    WindowLook::Broken,
    WindowLook::Burnt,
    WindowLook::BurntUnderTheLedge,
    WindowLook::Sealed,
    WindowLook::TallLitLivingShelves,
    WindowLook::TallDarkLivingShelves,
    WindowLook::TallLitLivingDoorway,
    WindowLook::TallDarkLivingDoorway,
    WindowLook::TallLitBedroomDrawers,
    WindowLook::TallDarkBedroomDrawers,
    WindowLook::TallLitBedroomBed,
    WindowLook::TallDarkBedroomBed,
    WindowLook::TallBurnt,
    WindowLook::TallBurntUnderTheLedge,
];

/// The times everything is asked at, and the few of somebody asked about.
const TIMES: [f64; 16] = [
    0.0, 0.049, 0.05, 0.1, 0.37, 1.0, 1.234, 2.4, 4.19, 4.2, 7.9, 8.0, 10.8, 100.3, -0.01, -1.0,
];

const A_FEW_TIMES: [f64; 6] = [0.0, 0.05, 1.234, 7.9, 100.3, -1.0];

const PLACES: [Place; 4] = [Place::Upper, Place::Lower, Place::Left, Place::Right];

const FLAMES: [kit_fire::Flame; 4] = [
    kit_fire::Flame::Tall,
    kit_fire::Flame::TallToo,
    kit_fire::Flame::Small,
    kit_fire::Flame::Inside,
];

const OPENINGS: [kit_fire::Opening; 5] = [
    kit_fire::Opening::Plain,
    kit_fire::Opening::Tall,
    kit_fire::Opening::Barred,
    kit_fire::Opening::InStone,
    kit_fire::Opening::BarredInStone,
];

const ENTRANCES: [Entrance; 3] = [
    Entrance::WithAVase,
    Entrance::FramingTheWindow,
    Entrance::UnderAFace,
];

const FORCES: [barrier_kit::Force; 2] = [barrier_kit::Force::Police, barrier_kit::Force::Army];

const PARTS: [barrier_kit::Piece; 5] = [
    barrier_kit::Piece::Sidewalk,
    barrier_kit::Piece::SidewalkBeyond,
    barrier_kit::Piece::Road,
    barrier_kit::Piece::Alley,
    barrier_kit::Piece::RoadOpen,
];

/// The name the old script writes for a look: its variant in capitals, its words apart.
fn named(look: impl std::fmt::Debug) -> String {
    let mut name = String::new();
    for letter in format!("{look:?}").chars() {
        if letter.is_uppercase() && !name.is_empty() {
            name.push('_');
        }
        name.extend(letter.to_uppercase());
    }
    name
}

fn person(told: &mut Answers, at: &str, one: &PlacePerson) {
    told.put(format!("{at} has_shadows"), one.has_shadows());
    told.put(format!("{at} middle"), one.middle());
    told.put(format!("{at} shadow_middle"), one.middle_of_the_shadow());
    told.put(format!("{at} round_seconds"), one.round_seconds());
    told.put(format!("{at} pictures"), ends(&one.pictures()));
    for t in A_FEW_TIMES {
        told.put(format!("{at} picture {}", t.said()), one.picture(t));
        told.put(format!("{at} step {}", t.said()), one.step_at(t));
        told.put(format!("{at} shadow {}", t.said()), one.shadow(t));
    }
}

fn persons(told: &mut Answers, at: &str, people: &[PlacePerson]) {
    told.put(format!("{at} count"), people.len());
    for (n, one) in people.iter().enumerate() {
        person(told, &format!("{at} {n}"), one);
    }
}

pub fn sidewalk_filling(told: &mut Answers) {
    let names = [
        "restaurant",
        "dumpster",
        "scaffolding",
        "dug_up_sidewalk",
        "market_stall",
    ];
    let towards = [
        Vec2::LEFT,
        Vec2::RIGHT,
        Vec2::UP,
        Vec2::DOWN,
        Vec2::new(1.0, 1.0),
        Vec2::new(-1.0, -1.0),
        Vec2::new(0.5, -0.5),
    ];
    for name in names {
        let row = sidewalk_filling::SidewalkFilling::of(name);
        let at = format!("sidewalk {name}");
        for runs_up in [false, true] {
            for wide in [72.0, 80.0, 96.0, 100.5] {
                told.put(
                    format!("{at} half_extents {runs_up} {}", wide.said()),
                    row.half_extents(runs_up, wide),
                );
            }
            told.put(
                format!("{at} reach {runs_up}"),
                row.reach_along_its_street(runs_up),
            );
        }
        told.put(format!("{at} keeps"), row.keeps_to_its_house());
        told.put(format!("{at} turns"), row.turns());
        told.put(format!("{at} icon"), row.icon());
        told.put(format!("{at} pictures"), row.pictures());
        persons(told, &format!("{at} people"), &row.people());
        for (number, place) in PLACES.into_iter().enumerate() {
            told.put(format!("{at} stands_at {number}"), row.stands_at(place));
            for toward in towards {
                let picture = row.at(place, toward);
                let there = format!("{at} at {number} {}", toward.said());
                told.put(format!("{there} picture"), picture.picture());
                told.put(format!("{there} shadow"), picture.shadow());
                told.put(format!("{there} middle"), picture.middle());
                told.put(
                    format!("{there} shadow_middle"),
                    picture.middle_of_the_shadow(),
                );
                told.put(format!("{there} leans"), picture.leans_on_a_front());
                told.put(format!("{there} hangs"), picture.hangs_from_a_window());
                told.put(
                    format!("{there} left_alone"),
                    picture.is_left_alone_at_times(),
                );
                let people: Vec<String> = picture
                    .people()
                    .iter()
                    .map(|one| list(&[&one.picture(0.0), &one.middle(), &one.has_shadows()]))
                    .collect();
                told.put(format!("{there} people"), people);
            }
        }
    }
    for look in LOOKS {
        if let Some(found) = sidewalk_filling::SidewalkFilling::drawn_as(look) {
            for name in names {
                if sidewalk_filling::SidewalkFilling::of(name).icon() == found.icon() {
                    told.put(format!("sidewalk drawn_as {}", named(look)), name);
                }
            }
        }
    }
}

fn filling_picture(told: &mut Answers, at: &str, picture: &street_filling::Picture) {
    told.put(format!("{at} picture"), picture.picture());
    told.put(format!("{at} shadow"), picture.shadow());
    told.put(format!("{at} page"), picture.page());
    told.put(format!("{at} middle"), picture.middle());
    told.put(
        format!("{at} shadow_middle"),
        picture.middle_of_the_shadow(),
    );
    pieces(told, at, picture.pieces());
    told.put(format!("{at} ground"), picture.ground());
    told.put(
        format!("{at} ground_at"),
        picture.ground_at(Vec2::new(100.25, -3.5)),
    );
}

fn pieces(told: &mut Answers, at: &str, of_them: &[street_filling::Piece]) {
    told.put(format!("{at} pieces"), of_them.len());
    for (n, piece) in of_them.iter().enumerate() {
        told.put(format!("{at} piece {n} parts"), piece.parts());
        told.put(format!("{at} piece {n} foot"), piece.foot());
    }
}

pub fn street_filling(told: &mut Answers) {
    for runs_up in [false, true] {
        for at_a in [false, true] {
            filling_picture(
                told,
                &format!("street barrier {runs_up} {at_a}"),
                &street_filling::barrier(runs_up, at_a),
            );
        }
        filling_picture(
            told,
            &format!("street roadworks {runs_up}"),
            &street_filling::roadworks(runs_up),
        );
    }
    filling_picture(told, "street crane", &street_filling::crane());
    pieces(
        told,
        "street one_under",
        &street_filling::one_under_the_other(Vec2::new(2.0, 9.5), &[5.0, 11.0, 12.5, 40.0], 7.0),
    );
    told.put(
        "street without".to_owned(),
        street_filling::without(
            &[
                Rect::new(0.0, 0.0, 10.0, 10.0),
                Rect::new(20.0, 0.0, 5.0, 5.0),
                Rect::new(0.0, 30.0, 50.0, 2.0),
            ],
            &[
                Rect::new(2.0, 2.0, 3.0, 3.0),
                Rect::new(0.0, 8.0, 50.0, 4.0),
                Rect::new(22.0, -1.0, 1.0, 50.0),
                Rect::new(100.0, 100.0, 1.0, 1.0),
                Rect::default(),
            ],
        ),
    );
}

pub fn street_loop(told: &mut Answers) {
    let mut names = vec!["works_fence", "burst_water_main"];
    names.extend(Wall::ALL.map(|wall| wall_fall::heap_of(wall, 0)));
    for &name in &names {
        let row = street_loop::StreetLoop::of(name);
        let at = format!("loop {name}");
        told.put(format!("{at} icon"), row.icon());
        for runs_up in [false, true] {
            for wide in [240.0, 288.0, 100.5] {
                told.put(
                    format!("{at} half_extents {runs_up} {}", wide.said()),
                    row.half_extents(runs_up, wide),
                );
            }
            for paved in [false, true] {
                let a_loop = row.on_a_street(runs_up, paved);
                let there = format!("{at} on {runs_up} {paved}");
                told.put(format!("{there} shadow"), a_loop.shadow());
                told.put(
                    format!("{there} shadow_middle"),
                    a_loop.middle_of_the_shadow(),
                );
                told.put(format!("{there} lasts"), a_loop.lasts());
                told.put(format!("{there} pictures"), ends(&a_loop.pictures()));
                told.put(format!("{there} parts"), a_loop.parts().len());
                for (n, part) in a_loop.parts().iter().enumerate() {
                    let here = format!("{there} part {n}");
                    told.put(format!("{here} pictures"), ends(part.pictures()));
                    told.put(format!("{here} moves"), part.moves());
                    told.put(format!("{here} middle"), part.middle());
                    told.put(format!("{here} piece parts"), part.piece().parts());
                    told.put(format!("{here} piece foot"), part.piece().foot());
                    told.put(format!("{here} color"), part.color());
                    let times: &[f64] = if part.moves() { &TIMES } else { &A_FEW_TIMES };
                    for &t in times {
                        told.put(format!("{here} at {}", t.said()), part.picture_at(t));
                    }
                }
            }
        }
    }
    for look in LOOKS {
        told.put(
            format!("loop pictures_of {}", named(look)),
            ends(&street_loop::StreetLoop::pictures_of(look)),
        );
        if let Some(found) = street_loop::StreetLoop::drawn_as(look) {
            for &name in &names {
                if std::ptr::eq(street_loop::StreetLoop::of(name), found) {
                    told.put(format!("loop drawn_as {}", named(look)), name);
                }
            }
        }
    }
}

pub fn wall_fall(told: &mut Answers) {
    told.put(
        "fall constants".to_owned(),
        list(&[&wall_fall::HALF_A_GAP, &street_loop::FALLS_PAGE]),
    );
    for (number, wall) in Wall::ALL.into_iter().enumerate() {
        told.put(format!("fall word {number}"), wall.word());
        for bricks in 0..palette::colors_of_brick() {
            let lot = CellRect::at(Cell::new(3, 4), Cell::new(8, 9));
            let fall = WallFall::new(lot, wall, Vec2::new(812.3, 96.7), 2, bricks);
            let at = format!("fall {number} {bricks}");
            told.put(format!("{at} heap"), fall.heap());
            told.put(
                format!("{at} says"),
                list(&[
                    &i64::from(fall.lot_of_the_house().position.x),
                    &i64::from(fall.lot_of_the_house().size.y),
                    &(fall.side() as i64),
                    &fall.floors(),
                    &fall.bricks(),
                ]),
            );
            told.put(format!("{at} middle"), fall.middle());
            let row = street_loop::StreetLoop::of(fall.heap());
            for runs_up in [false, true] {
                for paved in [false, true] {
                    for part in row.on_a_street(runs_up, paved).parts() {
                        told.put(
                            format!("{at} on {runs_up} {paved} {}", part.pictures()[0]),
                            part.color(),
                        );
                    }
                }
            }
        }
    }
    for street in [
        Rect::new(100.0, 40.0, 400.0, 240.0),
        Rect::new(0.1, 0.7, 150.3, 288.2),
        Rect::new(-31.3, 7.9, 1024.6, 1024.6),
    ] {
        for runs_up in [false, true] {
            told.put(
                format!("fall ground {} {runs_up}", street.said()),
                wall_fall::ground_for_a_heap(street, runs_up),
            );
        }
    }
}

fn barrier_picture(told: &mut Answers, at: &str, picture: &barrier_kit::Picture) {
    told.put(format!("{at} picture"), picture.picture());
    told.put(format!("{at} shadow"), picture.shadow());
    told.put(format!("{at} middle"), picture.middle());
    told.put(
        format!("{at} shadow_middle"),
        picture.middle_of_the_shadow(),
    );
}

pub fn barrier_kit(told: &mut Answers) {
    told.put(
        "barrier constants".to_owned(),
        list(&[
            &barrier_kit::ARMY_FROM_DAY,
            &barrier_kit::BOOM_STEP_SECONDS,
            &barrier_kit::BOOM_CUTS,
            &barrier_kit::BOOM_FOOT,
            &barrier_kit::BOOM_FOOT_STANDS,
            &barrier_kit::BOOM_ARM_STANDS,
            &barrier_kit::DOOR_OPEN_SECONDS,
            &barrier_kit::PAGE,
        ]),
    );
    for day in 0..17 {
        told.put(
            format!("barrier force_on {day}"),
            FORCES
                .iter()
                .position(|&force| force == barrier_kit::force_on(day))
                .unwrap_or(usize::MAX),
        );
    }
    for (number, force) in FORCES.into_iter().enumerate() {
        for (part, of_it) in PARTS.into_iter().enumerate() {
            for runs_up in [false, true] {
                barrier_picture(
                    told,
                    &format!("barrier piece {number} {part} {runs_up}"),
                    &barrier_kit::piece(force, of_it, runs_up),
                );
            }
        }
    }
    for (number, place) in PLACES.into_iter().enumerate() {
        for open in [false, true] {
            for powered in [false, true] {
                barrier_picture(
                    told,
                    &format!("barrier booth {number} {open} {powered}"),
                    &barrier_kit::booth(place, open, powered),
                );
            }
        }
    }
    told.put("barrier boom_steps".to_owned(), barrier_kit::boom_steps());
    for runs_up in [false, true] {
        for step in -1..6 {
            for powered in [false, true] {
                barrier_picture(
                    told,
                    &format!("barrier boom {runs_up} {step} {powered}"),
                    &barrier_kit::boom(runs_up, step, powered),
                );
            }
        }
    }
    for look in LOOKS {
        let name = named(look);
        let pictures = barrier_kit::drawn_as(look);
        if !pictures.is_empty() {
            told.put(format!("barrier drawn_as {name} count"), pictures.len());
            for (n, picture) in pictures.iter().enumerate() {
                barrier_picture(told, &format!("barrier drawn_as {name} {n}"), picture);
            }
        }
        for (number, force) in FORCES.into_iter().enumerate() {
            let icon = barrier_kit::icon(look, force);
            if !icon.is_empty() {
                told.put(format!("barrier icon {name} {number}"), icon);
            }
        }
    }
}

fn overlays(told: &mut Answers, at: &str, held: &[vehicle_kit::Overlay]) {
    told.put(format!("{at} count"), held.len());
    for (n, overlay) in held.iter().enumerate() {
        told.put(
            format!("{at} {n}"),
            list(&[&overlay.picture(), &overlay.at()]),
        );
    }
}

pub fn vehicle_kit(told: &mut Answers) {
    use vehicle_kit::VehicleKit;
    told.put("vehicle ways".to_owned(), vehicle_kit::EIGHT_WAYS);
    told.put("vehicle street_ways".to_owned(), vehicle_kit::STREET_WAYS);
    let all = VehicleKit::all();
    let names: Vec<&str> = all.iter().map(VehicleKit::name).collect();
    told.put("vehicle all".to_owned(), names);
    for kit in all {
        let at = format!("vehicle {}", kit.name());
        told.put(
            format!("{at} of"),
            VehicleKit::of(kit.name()).is_some_and(|found| found.name() == kit.name()),
        );
        told.put(format!("{at} look"), named(kit.look()));
        told.put(format!("{at} page"), kit.page());
        told.put(format!("{at} drives"), kit.drives());
        told.put(format!("{at} headings"), kit.headings());
        told.put(format!("{at} icon"), kit.icon());
        told.put(format!("{at} standing_pictures"), kit.standing_pictures());
        let margins: Vec<String> = kit
            .canvas_margins()
            .iter()
            .map(|(&view, &rows_under)| list(&[&view, &rows_under]))
            .collect();
        told.put(format!("{at} margins"), margins);
        told.put(
            format!("{at} ground_point"),
            kit.ground_point_on_the_shadow(),
        );
        let round: Vec<String> = kit
            .worker_round()
            .iter()
            .map(|beat| list(&[&beat.step(), &beat.held()]))
            .collect();
        told.put(format!("{at} round"), round);
        told.put(format!("{at} lamps"), kit.lamps());
        for way in vehicle_kit::EIGHT_WAYS {
            let there = format!("{at} {way}");
            told.put(format!("{there} body"), kit.body(way));
            told.put(format!("{there} shadow"), kit.shadow(way));
            overlays(told, &format!("{there} doors"), kit.doors(way));
            overlays(told, &format!("{there} people"), kit.people(way));
            let mut lamps = kit.lamps();
            lamps.push("nothing");
            for lamp in lamps {
                told.put(format!("{there} shows {lamp}"), kit.shows_lamp(way, lamp));
                told.put(format!("{there} lamp {lamp}"), kit.lamp(way, lamp));
            }
        }
    }
    told.put(
        "vehicle of nothing".to_owned(),
        VehicleKit::of("nothing").is_none(),
    );
    for look in LOOKS {
        if let Some(driving) = VehicleKit::driving_as(look) {
            told.put(
                format!("vehicle driving_as {}", named(look)),
                driving.name(),
            );
        }
        let standing: Vec<_> = VehicleKit::standing_as(look).collect();
        if !standing.is_empty() {
            let names: Vec<&str> = standing.iter().map(|kit| kit.name()).collect();
            told.put(format!("vehicle standing_as {}", named(look)), names);
        }
    }
}

pub fn vehicle_wheels(told: &mut Answers) {
    use vehicle_kit::VehicleKit;
    for kit in VehicleKit::all() {
        for way in vehicle_kit::EIGHT_WAYS {
            for travelled in [0.0, 13.5, 500.25] {
                told.put(
                    format!("vehicle {} {way} wheels {}", kit.name(), travelled.said()),
                    kit.wheels(way, travelled),
                );
            }
        }
    }
    for vehicle in ["police_car", "army_truck"] {
        for sector in 0..8 {
            for travelled in [0.0, 13.5, 500.25] {
                told.put(
                    format!(
                        "vehicle wheels_picture {vehicle} {sector} {}",
                        travelled.said()
                    ),
                    VehicleKit::wheels_picture(vehicle, sector, travelled),
                );
            }
        }
    }
}

pub fn car_crash(told: &mut Answers) {
    told.put(
        "crash constants".to_owned(),
        list(&[&car_crash::PAGE, &car_crash::STEP]),
    );
    for runs_up in [false, true] {
        let scene = car_crash::on(runs_up);
        let at = format!("crash {runs_up}");
        told.put(format!("{at} picture"), scene.picture());
        told.put(format!("{at} middle"), scene.middle());
        told.put(format!("{at} shadow"), scene.shadow());
        told.put(format!("{at} shadow_middle"), scene.middle_of_the_shadow());
        told.put(format!("{at} road"), scene.on_the_road());
        told.put(format!("{at} road_middle"), scene.middle_of_the_road());
        told.put(format!("{at} front"), scene.front());
        told.put(format!("{at} mark"), scene.mark_foot());
        told.put(format!("{at} feet"), scene.feet());
        told.put(format!("{at} pictures"), scene.pictures());
        person(told, &format!("{at} steam"), scene.steam());
        persons(told, &format!("{at} people"), scene.people());
    }
}

pub fn car_crash_pieces(told: &mut Answers) {
    for (which, held) in [("cars", car_crash::cars()), ("people", car_crash::people())] {
        told.put(format!("crash {which} count"), held.len());
        for (n, piece) in held.iter().enumerate() {
            let at = format!("crash {which} {n}");
            told.put(format!("{at} lies"), piece.lies_as_its_street());
            told.put(format!("{at} reach"), piece.reach());
            for runs_up in [false, true] {
                let shape = piece.shape_on(runs_up);
                told.put(format!("{at} middle {runs_up}"), piece.middle_on(runs_up));
                told.put(format!("{at} is_rect {runs_up}"), shape.is_rect());
                told.put(format!("{at} shape_reach {runs_up}"), shape.reach());
                if shape.is_rect() {
                    told.put(format!("{at} half {runs_up}"), shape.rect_half_extents());
                }
            }
        }
    }
}

pub fn crane_load(told: &mut Answers) {
    for (which, a_loop) in [
        ("tank", crane_load::tank()),
        ("shadow", crane_load::shadow()),
    ] {
        for t in TIMES {
            told.put(
                format!("crane {which} number {}", t.said()),
                a_loop.number_at(t),
            );
        }
        for n in [0, 5, 10, 83] {
            told.put(format!("crane {which} picture {n}"), a_loop.picture(n));
        }
        told.put(format!("crane {which} page"), a_loop.page());
        told.put(format!("crane {which} middle"), a_loop.middle());
    }
    told.put("crane lasts".to_owned(), crane_load::lasts());
}

fn fire_loop(told: &mut Answers, at: &str, a_loop: &kit_fire::Loop) {
    for frame in -1..10 {
        told.put(format!("{at} picture {frame}"), a_loop.picture(frame));
    }
    told.put(format!("{at} ground_point"), a_loop.ground_point());
}

pub fn kit_fire(told: &mut Answers) {
    told.put(
        "fire constants".to_owned(),
        list(&[
            &kit_fire::ATLAS_GROUP,
            &kit_fire::FRAMES,
            &kit_fire::HOLE_OVER_THE_HEAD,
        ]),
    );
    for (number, opening) in OPENINGS.into_iter().enumerate() {
        for (which, flame) in FLAMES.into_iter().enumerate() {
            fire_loop(
                told,
                &format!("fire window {number} {which}"),
                &kit_fire::window(opening, flame),
            );
        }
    }
    for look in WINDOW_LOOKS {
        for ground in [false, true] {
            told.put(
                format!("fire leaves_out {} {ground}", named(look)),
                kit_fire::leaves_out(look, ground),
            );
        }
    }
    for (number, flame) in FLAMES.into_iter().enumerate() {
        for hole in [-5.0, 7.9, 8.0, 50.0, 96.0, 96.1] {
            let beside = kit_fire::beside_the_hole(flame, hole);
            told.put(
                format!("fire beside {number} {}", hole.said()),
                FLAMES
                    .iter()
                    .position(|&one| one == beside)
                    .unwrap_or(usize::MAX),
            );
        }
    }
    fire_loop(told, "fire door", &kit_fire::door());
    fire_loop(told, "fire shop", &kit_fire::shop());
    fire_loop(told, "fire porch", &kit_fire::porch());
    for (number, which) in ENTRANCES.into_iter().enumerate() {
        fire_loop(
            told,
            &format!("fire entrance {number}"),
            &kit_fire::entrance(which),
        );
    }
    fire_loop(told, "fire roof", &kit_fire::roof());
}

pub fn trash_kit(told: &mut Answers) {
    told.put("trash page".to_owned(), trash_kit::ATLAS_GROUP);
    let things = [
        "sack_a",
        "sack_b",
        "sack_torn",
        "sacks_two",
        "heap_small_across",
        "heap_small_up",
        "heap_boards_across",
        "heap_boards_up",
        "heap_large_across",
        "heap_large_up",
    ];
    for thing in things {
        let at = format!("trash {thing}");
        told.put(format!("{at} picture"), trash_kit::picture(thing));
        told.put(format!("{at} shadow"), trash_kit::shadow(thing));
        told.put(format!("{at} ground_point"), trash_kit::ground_point(thing));
        told.put(
            format!("{at} shadow_ground_point"),
            trash_kit::shadow_ground_point(thing),
        );
        told.put(format!("{at} covers"), trash_kit::covers(thing));
    }
    told.put(
        "trash litter picture".to_owned(),
        trash_kit::picture("litter_can"),
    );
}

pub fn trash_by_day(told: &mut Answers) {
    for day in 0..17 {
        told.put(format!("trash is_out_on {day}"), trash_kit::is_out_on(day));
    }
}

pub fn site_crew(told: &mut Answers) {
    told.put(
        "crew constants".to_owned(),
        list(&[&site_crew::PAGE, &site_crew::STEP]),
    );
    for runs_up in [false, true] {
        persons(told, &format!("crew {runs_up}"), &site_crew::at(runs_up));
    }
}
