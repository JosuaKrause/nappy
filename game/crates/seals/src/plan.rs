//! The seals of one day, street by street in the network's order, then the alleys' mouths.
//!
//! **The order of its draws is the old game's**: a number is taken only where the old code took one, so that the same
//! day's stream seals the same streets.

use crate::alleys;
use crate::ground::{SealGround, has_no_room_for, may_seal, may_seal_a_mouth, tile_along};
use crate::mouths::{Mouth, seal_a_mouth, seal_across};
use crate::pictures::{
    Candidate, Strength, is_a_fall, leaves_the_road_free, offers, pick, pictures_for,
};
use crate::place::heap_of;
use crate::sited::{SealMarks, SitedSeal};
use crate::sites::{
    Street, leave_out_streets_whose_tree_falls_on_the_main_road, others_offered,
    picture_clear_of_the_walk, quiet_ones, seal_street, what_the_next_number_draws,
};
use crate::ways::{
    Around, hang_the_chutes, in_its_place, leaves_the_ways_in_open, may_stand_moved,
};
use base::hash::hash_text;
use base::{Cell, FrontPlaces, OrderedSet, Random, StreetId, words};
use facts::map::street_network::Segment;
use facts::plan::barriers::{mouths_onto, shuts_a_way_in};
use facts::{
    CityMap, CityNow, DayWalk, EventPlan, FallPlaces, FireStreets, HeldFor, Today, TutorialRoute,
};
use rows::fixture::Kind as FixtureKind;
use rows::{DaySpec, EventCatalogue, EventDef, WallFall};

/// The share of the streets a day with a region wall seals: the wall shuts much of the city already.
pub(crate) const GATEHOUSE_DAY_SEAL_SHARE: f64 = 0.5;

/// The share of the soft seals that lose one of their two bodies, so that the walls do not read as rails.
const SEAL_THINNING_FRACTION: f64 = 0.08;

/// The day whose seals are planned, lent for one call.
#[derive(Clone, Copy)]
pub struct DayToSeal<'a> {
    pub spec: &'a DaySpec,
    /// The day's routes: everything sealed is sealed off them.
    pub walk: &'a DayWalk,
    /// The streets the region's walls and doors stand on.
    pub skip_streets: &'a OrderedSet<StreetId>,
    /// The alleys the region walls, each by its lot's first tile.
    pub skip_alleys: &'a OrderedSet<Cell>,
    pub tutorial: Option<&'a TutorialRoute>,
    pub doors: &'a [EventPlan],
    pub wall: &'a [EventPlan],
    /// The house windows a chute may hang from.
    pub windows: Option<&'a FrontPlaces>,
    pub house_doors: Option<&'a FrontPlaces>,
    pub fires: Option<&'a FireStreets>,
    /// Whether a sealed street is written down as held: not in the escape.
    pub holds_streets: bool,
}

/// The day's seals, in the order they are placed. Writes on `today` the sidewalk tiles the soft seals take, the streets
/// the hard ones hold (where [`DayToSeal::holds_streets`]) and the tree pits left empty. A front that fell is told to
/// `falls`; where none is handed, the picture of a fallen front stands as any other. `draws` is the day's own stream for
/// the seals. The old game's `SealPlanner.plan_day()`.
pub fn plan_day(
    day: DayToSeal<'_>,
    rows: &EventCatalogue,
    map: &CityMap,
    today: &mut Today,
    draws: &mut Random,
    falls: Option<&mut FallPlaces>,
) -> Vec<EventPlan> {
    today.clear_day_soft_seals();
    let ground = SealGround {
        rows,
        city: CityNow { map, today },
        walk: day.walk,
        trees: map.fixtures().refused_tiles(),
    };
    let planned = seal_the_day(day, ground, draws, falls);
    today.set_seal_tree_pits(&planned.emptied);
    planned.marks.write_on(today, day.holds_streets);
    planned.bodies
}

/// What a day's seals come to before it is written on the day.
struct Sealed {
    bodies: Vec<EventPlan>,
    marks: SealMarks,
    emptied: Vec<Cell>,
}

fn seal_the_day(
    day: DayToSeal<'_>,
    ground: SealGround<'_>,
    draws: &mut Random,
    mut falls: Option<&mut FallPlaces>,
) -> Sealed {
    let SealGround {
        rows, city, walk, ..
    } = ground;
    let map = city.map;
    let spec = day.spec;
    let number = spec.day_number();
    let region: Vec<EventPlan> = day.doors.iter().chain(day.wall).cloned().collect();
    let pictures = pictures_for(spec);
    let off_the_road: Vec<Candidate> = pictures
        .iter()
        .filter(|candidate| leaves_the_road_free(candidate))
        .copied()
        .collect();
    let keeps_the_main_road_open = !spec.seals_off_the_main_road();
    let mut lined = map.fixtures().streets_with(FixtureKind::StreetTree).clone();
    if keeps_the_main_road_open {
        leave_out_streets_whose_tree_falls_on_the_main_road(ground, &mut lined);
    }
    let mut sealed = Sealed {
        bodies: Vec::new(),
        marks: SealMarks::default(),
        emptied: Vec::new(),
    };
    let mut soft_pairs: Vec<SitedSeal> = Vec::new();
    let thinned = spec.region_wall_stands() && !spec.seals_off_every_other_street();
    let mouths = day
        .tutorial
        .map_or(&[][..], TutorialRoute::side_street_mouths);
    for segment in map.street_network().segments() {
        let key = segment.key();
        if day.skip_streets.has(&key) {
            continue;
        }
        let ends: Vec<bool> = mouths
            .iter()
            .filter(|mouth| mouth.street == key)
            .map(|mouth| mouth.opens_at_a)
            .collect();
        // A street left open that has a mouth to shut is left open but for that.
        if ends.is_empty()
            && day
                .tutorial
                .is_some_and(|tutorial| tutorial.leaves_open(segment))
        {
            continue;
        }
        if !ends.is_empty() && may_seal_a_mouth(map, spec, walk, segment) {
            for at_a in ends {
                seal_a_side_street(day, ground, segment, at_a, pictures, draws, &mut sealed);
            }
            continue;
        }
        if !may_seal(map, spec, walk, segment) {
            continue;
        }
        if thinned && draws.randf() >= GATEHOUSE_DAY_SEAL_SHARE {
            continue;
        }
        let street = Street {
            segment,
            day: number,
            has_trees: lined.has(&key),
            on_a_precinct: map.is_a_precinct(segment),
        };
        let keeps_the_road = day.fires.is_some_and(|fires| fires.keeps_open(key));
        let offered = if keeps_the_road {
            &off_the_road[..]
        } else {
            pictures
        };
        let Some(mut candidate) = pick(
            rows,
            offered,
            number,
            draws,
            street.has_trees,
            street.on_a_precinct,
        ) else {
            continue;
        };
        if let Some(falls) = falls.as_deref_mut()
            && is_a_fall(rows, &candidate)
        {
            let row = rows
                .by_id(candidate.def_ids[0])
                .expect("a picture's rows are rows");
            if let Some(fall) = a_fall_on(day, ground, segment, &row, falls, &region) {
                if !is_closed(city, key) {
                    falls.let_fall(fall);
                    let heap = SitedSeal::new(*segment, candidate, vec![heap_of(&row, &fall)]);
                    heap.hold(&mut sealed.marks);
                    sealed.bodies.extend(heap.bodies);
                }
                continue;
            }
            let Some(instead) = instead_of_a_fall(ground, pictures, street) else {
                continue;
            };
            candidate = instead;
        }
        let Some(candidate) = picture_clear_of_the_walk(
            ground,
            street,
            candidate,
            keeps_the_main_road_open,
            &region,
            keeps_the_road,
        ) else {
            continue;
        };
        if candidate.strength == Strength::Hard && is_closed(city, key) {
            continue;
        }
        let (mut sited, pit) = seal_street(
            ground,
            segment,
            &candidate,
            keeps_the_main_road_open,
            &region,
        );
        sealed.emptied.extend(pit);
        if !leaves_the_ways_in_open(ground, &mut sited, day.house_doors, &region) {
            let others = others_offered(ground, street, candidate, false);
            let mut in_turn = quiet_ones(ground, &others);
            in_turn.extend(what_the_next_number_draws(ground, pictures, street, draws));
            in_turn.retain(|other| !is_a_fall(rows, other));
            let has_room = !sited
                .bodies
                .iter()
                .any(|body| has_no_room_for(ground, body, &region));
            if !has_room {
                in_turn.extend(others);
            }
            let Some(instead) = in_its_place(
                ground,
                sited,
                has_room,
                &in_turn,
                Around {
                    keeps_the_main_road_open,
                    house_doors: day.house_doors,
                    region: &region,
                },
                &mut sealed.emptied,
            ) else {
                continue;
            };
            sited = instead;
        }
        if sited.candidate.strength == Strength::Soft {
            if let Some(windows) = day.windows {
                hang_the_chutes(ground, &mut sited, windows, &region, &[]);
            }
            soft_pairs.push(sited);
        } else {
            sited.hold(&mut sealed.marks);
            sealed.bodies.extend(sited.bodies);
        }
    }
    thin_soft_pairs(city, soft_pairs, draws, &mut sealed);
    let beside_the_mouths: Vec<EventPlan> = day
        .doors
        .iter()
        .cloned()
        .chain(
            sealed
                .bodies
                .iter()
                .filter(|body| body.stands_on_its_ground())
                .cloned(),
        )
        .collect();
    let alleys = alleys::seal(
        ground,
        spec,
        draws,
        day.skip_alleys,
        day.tutorial,
        &beside_the_mouths,
    );
    sealed.bodies.extend(alleys);
    sealed
}

/// The seal of one mouth of a side street of the first walk, clear of what has been planned so far.
fn seal_a_side_street(
    day: DayToSeal<'_>,
    ground: SealGround<'_>,
    segment: &Segment,
    at_a: bool,
    pictures: &[Candidate],
    draws: &mut Random,
    sealed: &mut Sealed,
) {
    let key = segment.key();
    let named = day
        .tutorial
        .and_then(|tutorial| {
            tutorial
                .named_mouths()
                .get(&TutorialRoute::mouth_key(segment, at_a))
        })
        .map(String::as_str);
    let number = day.spec.day_number();
    let mouth = Mouth {
        segment,
        at_a,
        named,
    };
    let across = day.tutorial.and_then(|tutorial| {
        let across = tutorial.shut_across();
        across.get(&TutorialRoute::mouth_key(segment, at_a))
    });
    if let Some(ids) = across {
        // Barriers at both its ends shut it as well.
        if !is_closed(ground.city, key)
            && let Some((sited, pit)) = seal_across(ground, mouth, ids, number, &sealed.bodies)
        {
            sited.hold(&mut sealed.marks);
            sealed.bodies.extend(sited.bodies);
            sealed.emptied.extend(pit);
        }
        return;
    }
    let at_mouth = seal_a_mouth(ground, mouth, pictures, number, draws, &sealed.bodies);
    let Some(mut at_mouth) = at_mouth else {
        return;
    };
    if is_closed(ground.city, key) {
        return;
    }
    if let Some(windows) = day.windows {
        hang_the_chutes(ground, &mut at_mouth, windows, &sealed.bodies, &[at_a]);
    }
    sealed.bodies.extend(at_mouth.bodies.iter().cloned());
    if at_mouth.candidate.strength == Strength::Soft {
        for near in [true, false] {
            at_mouth.shut_the_sidewalk(ground.city.map, &mut sealed.marks, near);
        }
    } else {
        at_mouth.hold(&mut sealed.marks);
    }
}

/// The first wall that can fall into the street, by the city's, the day's and the street's own number, whose heap may
/// stand there.
fn a_fall_on(
    day: DayToSeal<'_>,
    ground: SealGround<'_>,
    segment: &Segment,
    row: &EventDef,
    falls: &FallPlaces,
    standing: &[EventPlan],
) -> Option<WallFall> {
    let city = ground.city;
    let mouths = mouths_onto(city, segment);
    let pick = hash_text(&format!(
        "fall:{}:{}:{}",
        city.map.city_seed(),
        day.spec.day_number(),
        words::street(segment.key())
    ))
    .abs();
    falls.on(segment.key(), pick).into_iter().find(|fall| {
        let body = heap_of(row, fall);
        let along = i64::from(tile_along(city, segment, &body));
        !ground.walk.walks_the_street(segment, Some(along))
            && may_stand_moved(ground, segment, &body, standing, &[])
            && !shuts_a_way_in(city, segment, &body, day.house_doors, &mouths)
    })
}

/// What a street is sealed with whose drawn front cannot fall: a quiet hard picture, by the day's and the street's own
/// number, so that nothing is drawn for it.
fn instead_of_a_fall(
    ground: SealGround<'_>,
    pictures: &[Candidate],
    street: Street<'_>,
) -> Option<Candidate> {
    let rows = ground.rows;
    let offered: Vec<Candidate> = pictures
        .iter()
        .filter(|other| {
            !is_a_fall(rows, other)
                && offers(
                    rows,
                    other,
                    street.day,
                    street.has_trees,
                    street.on_a_precinct,
                )
        })
        .copied()
        .collect();
    let others = quiet_ones(ground, &offered);
    if others.is_empty() {
        return None;
    }
    let number = hash_text(&format!(
        "fall:{}:{}",
        street.day,
        words::street(street.segment.key())
    ));
    let at = base::whole::posmod(number, others.len() as i64);
    others.get(at as usize).copied()
}

/// Puts down the soft pairs, some of them with one body only, and takes their sidewalks. A pair on a street that was
/// closed after all is left out, its numbers drawn as for any other.
fn thin_soft_pairs(
    city: CityNow<'_>,
    pairs: Vec<SitedSeal>,
    draws: &mut Random,
    sealed: &mut Sealed,
) {
    for sited in pairs {
        let stands = !is_closed(city, sited.segment.key());
        if sited.bodies.len() == 2 && draws.randf() < SEAL_THINNING_FRACTION {
            let side = draws.randi_range(0, 1) as usize;
            if !stands {
                continue;
            }
            sealed.bodies.push(sited.bodies[side].clone());
            sited.shut_the_sidewalk(city.map, &mut sealed.marks, side == 0);
        } else if stands {
            sealed.bodies.extend(sited.bodies.iter().cloned());
            for near in [true, false] {
                sited.shut_the_sidewalk(city.map, &mut sealed.marks, near);
            }
        }
    }
}

fn is_closed(city: CityNow<'_>, key: StreetId) -> bool {
    city.today.held_streets().is_for(key, HeldFor::Closure)
}

#[cfg(test)]
mod tests;
