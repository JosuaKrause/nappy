//! **Which sheets a day asks for**: all that can show up on it and no other, so that every picture is here before the day
//! begins and none is fetched for nothing. What can show up is what the day has placed and what its rows and its plan may
//! still bring. A sheet that nothing here names is every day's: one that is new in the bake is asked for, which costs a
//! moment of waiting and leaves no hole.

use super::*;
use crate::comers;
use crate::made::page_of;
use facts::EventPlan;
use rows::DaySpec;
use rows::event_def::Look as EventLook;

/// The pages only some days draw, by their names in the bake's list, beside the events' ([`OF_THE_EVENTS`]): who walks; her on her
/// feet with the baby on her arm and the rooms of the building, both the escape's; the men and dogs a day can bring
/// (`comers.rs`); and the crane that shuts a street, where one stands.
const ONLY_SOME_DAYS: [&str; 15] = [
    "mother",
    "father",
    "mother_carrying",
    "father_carrying",
    "interior",
    "escape_rooms",
    "men_police",
    "men_guards",
    "men_robbers",
    "cordon_men",
    "dogs",
    "dogs_charging",
    "crane",
    "crane_load",
    "crane_load_shadow",
];

/// The events each of these pages is drawn for: it is asked for on the days one of them can come. What is drawn from other
/// sheets alone, those of every day, is not here, nor is who is drawn from a model.
const OF_THE_EVENTS: [(&str, &[EventLook]); 23] = [
    (
        "barrier_kit",
        &[
            EventLook::Roadblock,
            EventLook::ClosingRoadblock,
            EventLook::CheckpointHut,
            EventLook::CheckpointGate,
        ],
    ),
    ("burst_water_main_across", &[EventLook::BurstMain]),
    ("burst_water_main_paved_across", &[EventLook::BurstMain]),
    ("burst_water_main_paved_up", &[EventLook::BurstMain]),
    ("burst_water_main_still", &[EventLook::BurstMain]),
    ("burst_water_main_up", &[EventLook::BurstMain]),
    ("car_crash", &[EventLook::CarAccident]),
    ("dug_up_crew", &[EventLook::Roadworks]),
    ("events_fire", &[EventLook::BurningBuilding]),
    ("front_fire", &[EventLook::BurningBuilding]),
    ("house_falls", &[EventLook::CollapsedFrontage]),
    (
        "sidewalk_fillings",
        &[
            EventLook::Cafe,
            EventLook::Stall,
            EventLook::Skip,
            EventLook::Scaffolding,
            EventLook::Roadworks,
        ],
    ),
    ("sidewalk_people", &[EventLook::Cafe, EventLook::Stall]),
    ("vehicle_army_truck", &[EventLook::ArmyTruck]),
    ("vehicle_backing_truck", &[EventLook::Lorry]),
    ("vehicle_burnt_out_cars", &[EventLook::BurntOutCar]),
    (
        "vehicle_delivery_and_moving",
        &[EventLook::DeliveryVan, EventLook::MovingVan],
    ),
    // A fire has its engine come.
    (
        "vehicle_fire_truck",
        &[EventLook::FireEngine, EventLook::BurningBuilding],
    ),
    ("vehicle_ice_cream_truck", &[EventLook::IceCreamVan]),
    ("vehicle_police_car", &[EventLook::PoliceCar]),
    ("vehicle_repair_van", &[EventLook::RepairVan]),
    ("vehicle_riot_van", &[EventLook::RiotVan]),
    ("vehicle_unmarked_van", &[EventLook::UnmarkedVan]),
];

/// How far the picture of an event of day 1 reaches from the place the day gave it, in px, its long shadow with it: a restaurant's
/// tables under their awning reach farthest.
const AN_EVENT_REACHES: f64 = 140.0;

impl Play {
    /// The day whose walk comes next, and what happens on it: behind a day's screen the one that has dawned there, once it
    /// has.
    fn next_walk(&self) -> (&DaySpec, &Events) {
        match &self.dawning {
            Some(Dawning::Done(day)) => (&day.0.spec, &day.1),
            _ => (&self.day.spec, &self.events),
        }
    }

    /// Which walk comes next in this city: how many days began before it, and its section. A day that is lost dawns again
    /// with other things in its streets, and is another one.
    pub(crate) fn which_walk(&self) -> (u32, Section) {
        let has_dawned = matches!(self.dawning, Some(Dawning::Done(_)));
        let spec = self.next_walk().0;
        (self.days_begun + u32::from(has_dawned), spec.section_kind())
    }

    #[cfg(test)]
    pub(crate) fn day_to_walk(&self) -> &DaySpec {
        self.next_walk().0
    }

    /// What `is_asked` for of the sheets there are, by the name of their page.
    fn sheets_named(&self, is_asked: impl Fn(&str) -> bool) -> impl Iterator<Item = SheetId> {
        let page = |line| Some((SheetId(line), page_of(self.made.sheet(SheetId(line))?)));
        let all = (0..).map_while(page);
        all.filter(move |(_, name)| is_asked(name))
            .map(|(sheet, _)| sheet)
    }

    /// What the picture is drawn from that day 1's opening shot begins on: the park, and what the day has there or so near that
    /// an edge of it reaches in.
    pub(crate) fn sheets_at_the_park(&mut self) -> Vec<SheetId> {
        let Some(route) = self.day.streets.tutorial() else {
            return Vec::new();
        };
        let line = OpeningShot::line_for(route, self.city.map.lattice());
        let seen = seen_from(*line.first().expect("a way begins somewhere"));
        let mut list = std::mem::take(&mut self.ahead);
        list.begin(PictureNow {
            view: seen.drawn,
            ..self.list.now()
        });
        self.write_the_city(1.0, &mut list);
        let mut sheets = list.sheets(&self.made.pictures);
        self.ahead = list;
        let plans = self.events.plans().plans().iter();
        let near = seen.shown.grow(AN_EVENT_REACHES);
        let there = plans.filter(|plan| near.has_point(plan.placed_at()));
        let looks: Vec<EventLook> = there.map(|plan| plan.row().look().picture()).collect();
        let of_the_plans = self.sheets_named(|name| is_drawn_for(name, &looks));
        let others: Vec<SheetId> = of_the_plans.filter(|it| !sheets.contains(it)).collect();
        sheets.extend(others);
        sheets
    }

    /// All that the day whose walk comes next can show with `parent` walking it, each once. She comes first: she is the one a
    /// title or a brief does without.
    pub(crate) fn sheets_of_the_day(&mut self, parent: &str) -> Vec<SheetId> {
        let half = f64::from(u16::MAX);
        self.ahead.begin(PictureNow {
            view: Rect::new(-half, -half, half * 2.0, half * 2.0),
            ..self.list.now()
        });
        let pictures = &self.made.pictures;
        self.city
            .things
            .draw(&self.city.signals, 1.0, pictures, &mut self.ahead);
        let of_the_things = self.ahead.sheets(pictures);
        let mut of_the_day = self.sheets_named(|name| name == parent).collect::<Vec<_>>();
        let (spec, events) = self.next_walk();
        let rows = &self.city.rows;
        let mut others = of_the_things;
        others.extend(comers::sheets_of(rows, spec, pictures.pictures()));
        let may_come = comers::met(rows, spec);
        let placed = events.plans().plans().iter().map(EventPlan::row);
        let looks = may_come.iter().chain(placed);
        let looks: Vec<EventLook> = looks.map(|row| row.look().picture()).collect();
        let is_the_escape = spec.section_kind() != Section::None;
        let carrying = format!("{parent}_carrying");
        let is_asked = |name: &str| {
            name == parent
                || is_the_escape && [&carrying, "interior", "escape_rooms"].contains(&name)
                || is_drawn_for(name, &looks)
                || !ONLY_SOME_DAYS.contains(&name)
                    && !OF_THE_EVENTS.iter().any(|(of, _)| *of == name)
        };
        others.extend(self.sheets_named(is_asked));
        for sheet in others {
            if !of_the_day.contains(&sheet) {
                of_the_day.push(sheet);
            }
        }
        of_the_day
    }
}

/// Whether the page is drawn for one of these events.
fn is_drawn_for(sheet: &str, looks: &[EventLook]) -> bool {
    let drawn_for = OF_THE_EVENTS.iter().filter(|(name, _)| *name == sheet);
    let mut drawn_for = drawn_for.flat_map(|(_, of)| *of);
    drawn_for.any(|look| looks.contains(look))
}

#[cfg(test)]
mod tests;
