//! Replaces `src/events/data/vehicle_kit.gd`.

use crate::body_spec::{BodySpec, Lie};
use crate::event_def;
use base::{OrderedMap, Rect, Vec2, VehicleFootprint, rolling_wheels};
use std::sync::LazyLock;

/// The pictures of a sliding door on its way open, one after another. `VehicleDoor` says when each shows.
pub const SLIDE_PICTURES: i64 = 3;

/// The eight ways a vehicle can head, in the order of `EightDirection`'s sectors, and the four of them a street
/// takes one that only parks.
pub const EIGHT_WAYS: &[&str] = &[
    "east",
    "south-east",
    "south",
    "south-west",
    "west",
    "north-west",
    "north",
    "north-east",
];

pub const STREET_WAYS: &[&str] = &["east", "south", "west", "north"];

const FOLDER: &str = "illustrated/event-vehicles/";

const SHADOWS: &str = "illustrated/long-shadows/";

/// The empty rows under what is drawn, by the view a heading is seen in: a van or truck seen from the side
/// stands on its canvas's bottom row and from every other view two above it. The repair van and its cones stand
/// on the bottom row whichever way they head.
const MARGINS: &[(&str, f64)] = &[("side", 0.0), ("front", 2.0), ("back", 2.0)];

const EIGHT_MARGINS: &[(&str, f64)] = &[
    ("side", 0.0),
    ("front", 2.0),
    ("back", 2.0),
    ("front_diagonal", 2.0),
    ("back_diagonal", 2.0),
];

const BOTTOM_ROW: &[(&str, f64)] = &[("side", 0.0), ("front", 0.0), ("back", 0.0)];

/// The pictures of the ice cream truck's seller seen beside the window, and those of the arm that comes out on
/// either side of the truck seen from an end.
const SELLING: &[&str] = &[
    "still",
    "blink",
    "looks",
    "holds_out",
    "puts_away",
    "digs_near",
    "digs_far",
    "lifts",
    "fills",
];

const SELLING_END_ON: &[&str] = &["still", "holds_out"];

/// The pictures of the man in the sewer crew's manhole, from the first rung up to a look round.
const WORKING: &[&str] = &[
    "up_00",
    "up_01",
    "up_02",
    "up_03",
    "up_04",
    "up_05",
    "up_06",
    "up_07",
    "up_08",
    "up_09",
    "up_10",
    "up_11",
    "up_12",
    "still",
    "brings",
    "over",
    "lays",
    "lets_go",
    "grips",
    "pushes",
    "rises",
    "top",
    "looks_left",
    "looks_right",
];

/// Where the pictures of the cable worker and of the power worker lie on their vans', in the order of
/// `STREET_WAYS`.
const CABLE_CORNERS: &[Vec2] = &[
    Vec2::new(17.0, 52.0),
    Vec2::new(15.0, 133.0),
    Vec2::new(144.0, 59.0),
    Vec2::new(15.0, 143.0),
];

const POWER_CORNERS: &[Vec2] = &[
    Vec2::new(22.0, 47.0),
    Vec2::new(14.0, 133.0),
    Vec2::new(160.0, 50.0),
    Vec2::new(15.0, 138.0),
];

/// The way of `sector` among the eight; a sector below zero counts from the end, as an index of the old list
/// does.
fn way_of(sector: i64) -> &'static str {
    let at = if sector < 0 {
        EIGHT_WAYS.len() as i64 + sector
    } else {
        sector
    };
    usize::try_from(at)
        .ok()
        .and_then(|at| EIGHT_WAYS.get(at))
        .expect("a sector is one of the eight")
}

/// What `map` holds for `way`, and nothing where it holds none.
fn held<'a>(map: &'a OrderedMap<&'static str, Vec<Overlay>>, way: &str) -> &'a [Overlay] {
    map.iter()
        .find(|&(&one, _)| one == way)
        .map_or(&[], |(_, overlays)| overlays)
}

fn margins_of(rows: &[(&'static str, f64)]) -> OrderedMap<&'static str, f64> {
    let mut margins = OrderedMap::new();
    for &(view, rows_under) in rows {
        margins.insert(view, rows_under);
    }
    margins
}

/// The table, made at its first ask and lent from then on: a figure's picture is asked of it as the figure is
/// drawn.
static EVERY: LazyLock<Vec<VehicleKit>> = LazyLock::new(every);

/// Every vehicle, in the order the old table holds them.
fn every() -> Vec<VehicleKit> {
    let delivery = event_def::Look::DeliveryVan;
    let wreck = event_def::Look::BurntOutCar;
    let unmarked = event_def::Look::UnmarkedVan;
    let riot = event_def::Look::RiotVan;
    let repair = event_def::Look::RepairVan;
    let wrecks = "vehicle_burnt_out_cars";
    let kit = |name, look, page, ways: &[&'static str], margins: &[(&'static str, f64)], x, y| {
        VehicleKit::new(
            name,
            look,
            page,
            ways,
            &margins_of(margins),
            Vec2::new(x, y),
        )
    };
    let delivery_page = "vehicle_delivery_and_moving";
    let repair_page = "vehicle_repair_van";
    vec![
        // Its side's wheels touch the bottom row of its canvas and every other view ends two rows above its
        // own, as the crowd's car's do (`CarLook.CANVAS_BOTTOM_MARGIN`).
        kit(
            "police_car",
            event_def::Look::PoliceCar,
            "vehicle_police_car",
            EIGHT_WAYS,
            EIGHT_MARGINS,
            50.0,
            45.0,
        )
        .driving()
        .in_the_game()
        .with_a_police_cars_lamps()
        .with_front_doors(),
        kit(
            "fire_truck",
            event_def::Look::FireEngine,
            "vehicle_fire_truck",
            EIGHT_WAYS,
            EIGHT_MARGINS,
            130.0,
            109.0,
        )
        .driving()
        .in_the_game()
        .with_a_fire_trucks_lamps()
        .with_men_in_front()
        .with_a_fire_trucks_doors(),
        kit(
            "unmarked_van",
            unmarked,
            "vehicle_unmarked_van",
            EIGHT_WAYS,
            EIGHT_MARGINS,
            95.0,
            79.0,
        )
        .driving()
        .with_sliding_doors(
            Vec2::new(27.0, 42.0),
            Vec2::new(61.0, 42.0),
            Vec2::new(4.0, 106.0),
        ),
        kit(
            "army_truck",
            event_def::Look::ArmyTruck,
            "vehicle_army_truck",
            EIGHT_WAYS,
            EIGHT_MARGINS,
            120.0,
            92.0,
        )
        .driving(),
        kit(
            "riot_van",
            riot,
            "vehicle_riot_van",
            STREET_WAYS,
            MARGINS,
            104.0,
            85.0,
        )
        .with_sliding_doors(
            Vec2::new(38.0, 42.0),
            Vec2::new(62.0, 42.0),
            Vec2::new(0.0, 110.0),
        ),
        kit(
            "delivery_van",
            delivery,
            delivery_page,
            STREET_WAYS,
            MARGINS,
            100.0,
            85.0,
        ),
        kit(
            "boxy_truck",
            delivery,
            delivery_page,
            STREET_WAYS,
            MARGINS,
            112.0,
            85.0,
        ),
        kit(
            "mail_truck",
            delivery,
            delivery_page,
            STREET_WAYS,
            MARGINS,
            112.0,
            91.0,
        ),
        // The moving van's ground is the van's with its ramp down.
        kit(
            "moving_van",
            event_def::Look::MovingVan,
            delivery_page,
            STREET_WAYS,
            MARGINS,
            125.0,
            138.0,
        ),
        kit(
            "ice_cream_truck",
            event_def::Look::IceCreamVan,
            "vehicle_ice_cream_truck",
            STREET_WAYS,
            MARGINS,
            106.0,
            83.0,
        )
        .with_seller(),
        // The van and its work site in one picture.
        kit(
            "repair_van",
            repair,
            repair_page,
            STREET_WAYS,
            BOTTOM_ROW,
            111.0,
            123.0,
        )
        .with_worker(),
        // The cable crew's and the power crew's vans stand on the sewer crew's ground, each with a worker who
        // goes through a round of his own.
        kit(
            "repair_van_cable",
            repair,
            repair_page,
            STREET_WAYS,
            BOTTOM_ROW,
            111.0,
            123.0,
        )
        .with_a_round(CABLE_CORNERS, the_cable_round()),
        kit(
            "repair_van_power",
            repair,
            repair_page,
            STREET_WAYS,
            BOTTOM_ROW,
            111.0,
            123.0,
        )
        .with_a_round(POWER_CORNERS, the_power_round()),
        // The row of cones on the road beside the repair van has pictures of its own.
        kit(
            "repair_van_cones",
            repair,
            repair_page,
            STREET_WAYS,
            BOTTOM_ROW,
            102.0,
            124.0,
        ),
        // It backs across a sidewalk east or west into the building that takes its tail.
        kit(
            "backing_truck",
            event_def::Look::Lorry,
            "vehicle_backing_truck",
            &["east", "west"],
            MARGINS,
            129.0,
            100.0,
        ),
        // Each wreck has its side and one of its ends.
        kit(
            "burnt_out_car_shut",
            wreck,
            wrecks,
            &["east", "north"],
            &[("side", 1.0), ("back", 9.0)],
            52.0,
            61.0,
        ),
        kit(
            "burnt_out_car_hood",
            wreck,
            wrecks,
            &["east", "south"],
            &[("side", 0.0), ("front", 8.0)],
            52.0,
            61.0,
        ),
        kit(
            "burnt_out_car_trunk",
            wreck,
            wrecks,
            &["west", "north"],
            &[("side", 1.0), ("back", 10.0)],
            52.0,
            61.0,
        ),
        kit(
            "burnt_out_car_rusted",
            wreck,
            wrecks,
            &["west", "south"],
            &[("side", 4.0), ("front", 7.0)],
            52.0,
            61.0,
        ),
    ]
}

/// The cable worker brings the cable down hand over hand, four pulls, each of which turns the drum: the two
/// pulls of a pair close its round, so the pictures of one follow those of the other. Then he looks round at the
/// drum, and down the hole.
fn the_cable_round() -> Vec<Beat> {
    let mut found = Vec::new();
    for _pair in 0..2 {
        for (first, rests_in) in [(1, "feeds_08"), (9, "still")] {
            for n in first..first + 7 {
                found.push(beat(&format!("feeds_{n:02}"), 0.1, 0.1));
            }
            found.push(beat(rests_in, 0.25, 0.4));
        }
    }
    found.extend(beats(&[
        ("still", 0.25, 0.4),
        ("turns_1", 0.1, 0.1),
        ("turns_2", 0.1, 0.1),
        ("looks_at_drum", 1.0, 1.4),
        ("turns_2", 0.1, 0.1),
        ("turns_1", 0.1, 0.1),
        ("still", 0.3, 0.5),
        ("bends", 0.15, 0.15),
        ("looks_down", 0.9, 1.3),
        ("bends", 0.15, 0.15),
        ("still", 0.4, 0.6),
    ]));
    found
}

/// The power worker turns a wrench through its swing and back, twice, bends closer, turns it once more and
/// looks over his shoulder.
fn the_power_round() -> Vec<Beat> {
    let mut turn = Vec::new();
    for n in 1..7 {
        turn.push(beat(&format!("turns_{n:02}"), 0.1, 0.1));
    }
    turn.push(beat("turns_07", 0.25, 0.4));
    for n in (1..=6).rev() {
        turn.push(beat(&format!("turns_{n:02}"), 0.1, 0.1));
    }
    turn.push(beat("still", 0.25, 0.4));
    let mut found = turn.clone();
    found.extend(turn.iter().cloned());
    found.extend(beats(&[
        ("leans_1", 0.15, 0.15),
        ("leans_2", 0.9, 1.3),
        ("leans_1", 0.15, 0.15),
        ("still", 0.3, 0.5),
    ]));
    found.extend(turn.iter().cloned());
    found.extend(beats(&[
        ("looks_right_1", 0.1, 0.1),
        ("looks_right_2", 0.7, 1.1),
        ("looks_right_1", 0.1, 0.1),
        ("still", 0.15, 0.15),
    ]));
    found
}

fn beat(word: &str, least: f64, most: f64) -> Beat {
    Beat::new(word.to_owned(), least, most)
}

fn beats(rows: &[(&str, f64, f64)]) -> Vec<Beat> {
    rows.iter()
        .map(|&(word, least, most)| beat(word, least, most))
        .collect()
}

/// **The vehicles of the events at their real size, one row a vehicle** (`all()`): its pictures, the page that
/// holds them, the point its shadow is laid by, and where its doors and the person who moves in it lie on it.
/// The pictures are modelled, 25 px to a metre beside her (`art/illustrated/event-vehicles/`, their long
/// shadows in `art/illustrated/long-shadows/`; `docs/GRAPHICS.md`, "The vehicles at real size").
///
/// **Data, with no scene and no choice**: the pictures are named and never loaded. A vehicle that stands is
/// drawn from its row where its event's body names it (`BodySpec::vehicles()`), its picture in a badge or a
/// thought too (`icon()`), and one that drives where its row says that the game draws it (`driving_as()`). The
/// others wait for the step of golden-pelican's plan that brings them to real size
/// (`docs/todo/2026-12-14-golden-pelican/plan.md`, section 8: J and K); until then their pages are loaded by
/// nothing and the game draws what their event's look draws.
///
/// **No size of the ground is written here**: `VehicleFootprint` is the one table of the vehicles' sizes.
///
/// **Where a door is in a wall, when it opens and where whoever gets out stands is `VehicleDoor`'s**
/// (`VehicleDoor::of()`), and the ground every vehicle covers is `VehicleFootprint`'s: a row only names the
/// pictures of its door and where each lies on the vehicle's.
///
/// The pictures' own numbers lie beside them (`<name>_places.json`, and `long-shadows/shadows.json`), and the
/// suite holds this table to them.
#[derive(Clone, Debug)]
pub struct VehicleKit {
    /// Starts as `""`.
    name: &'static str,
    /// Starts as `event_def::Look::None`.
    look: event_def::Look,
    /// Starts as `""`.
    page: &'static str,
    ways: Vec<&'static str>,
    /// Starts as `false`.
    drives: bool,
    /// Starts as `false`.
    is_drawn_driving: bool,
    /// Starts as `Vec2::ZERO`.
    ground_point_on_the_shadow: Vec2,
    canvas_margins: OrderedMap<&'static str, f64>,
    doors: OrderedMap<&'static str, Vec<Overlay>>,
    people: OrderedMap<&'static str, Vec<Overlay>>,
    /// The round of the person who works at it, where it is a set one (`worker_round()`).
    round: Vec<Beat>,
    /// Each lamp of `VehicleLamps` it has a picture of, with the ways that show it.
    lamps: OrderedMap<&'static str, Vec<&'static str>>,
}

impl VehicleKit {
    pub fn new(
        vehicle: &'static str,
        look_of_it: event_def::Look,
        page_of_it: &'static str,
        headed: &[&'static str],
        margins: &OrderedMap<&'static str, f64>,
        on_the_shadow: Vec2,
    ) -> Self {
        Self {
            name: vehicle,
            look: look_of_it,
            page: page_of_it,
            ways: headed.to_vec(),
            drives: false,
            is_drawn_driving: false,
            ground_point_on_the_shadow: on_the_shadow,
            canvas_margins: margins.clone(),
            doors: OrderedMap::new(),
            people: OrderedMap::new(),
            round: Vec::new(),
            lamps: OrderedMap::new(),
        }
    }

    /// The row named `vehicle`, or `None` where the table has none.
    pub fn of(vehicle: &str) -> Option<&'static Self> {
        Self::all().iter().find(|kit| kit.name == vehicle)
    }

    /// The vehicle the game draws a car that drives and looks like `look` from, or `None` for a look that is
    /// drawn another way.
    pub fn driving_as(look_of_it: event_def::Look) -> Option<&'static Self> {
        // The old table by look keeps the last row of a look.
        Self::all()
            .iter()
            .rfind(|kit| kit.is_drawn_driving && kit.look == look_of_it)
    }

    /// The vehicles the game draws as they stand from a look of theirs, the one that stands for it first; none
    /// for a look that drives or is drawn another way. What stands beside a vehicle in pictures of its own is
    /// one of them.
    pub fn standing_as(look_of_it: event_def::Look) -> impl Iterator<Item = &'static VehicleKit> {
        Self::all()
            .iter()
            .filter(move |kit| kit.look == look_of_it && !kit.drives)
    }

    /// Every vehicle rendered from a model. The delivery row has three bodies, one of which the game picks by
    /// where it parks, and the burnt-out cars are four wrecks of one row.
    pub fn all() -> &'static [VehicleKit] {
        &EVERY
    }

    /// The vehicle's name, which its pictures are named by, and its ground in `VehicleFootprint::of()`.
    pub fn name(&self) -> &'static str {
        self.name
    }

    /// The look of the row that is drawn with it.
    pub fn look(&self) -> event_def::Look {
        self.look
    }

    /// The atlas group that holds its pictures and its shadows.
    pub fn page(&self) -> &'static str {
        self.page
    }

    /// Whether it drives, its body and its wheels apart, or only stands, in one picture.
    pub fn drives(&self) -> bool {
        self.drives
    }

    /// The ways it has pictures for, as words of `EIGHT_WAYS`.
    pub fn headings(&self) -> Vec<&'static str> {
        self.ways.clone()
    }

    /// The picture that stands for it at any size, in a badge or a thought: its side.
    pub fn icon(&self) -> String {
        let way = if self.ways.contains(&"east") {
            "east"
        } else {
            "west"
        };
        self.body(way)
    }

    /// Every picture it is drawn from while it stands, whoever works at it included.
    pub fn standing_pictures(&self) -> Vec<String> {
        let mut found = Vec::new();
        for &way in &self.ways {
            found.push(self.body(way));
            found.extend(self.people(way).iter().map(|person| person.picture.clone()));
        }
        found
    }

    /// The body of the vehicle named `vehicle` heading `way`, or the whole of one that only stands.
    pub fn body_picture(vehicle: &str, way: &str) -> String {
        format!("{FOLDER}{vehicle}_{way}")
    }

    /// The wheels of a vehicle that drives, on the body's canvas, heading along `sector` (`EightDirection`)
    /// once it has covered `travelled` px of road (`RollingWheels::picture()`).
    pub fn wheels_picture(vehicle: &str, sector: i64, travelled: f64) -> String {
        rolling_wheels::picture(
            &format!("{}_wheels", Self::body_picture(vehicle, way_of(sector))),
            sector,
            travelled,
        )
    }

    /// The long shadow of the vehicle named `vehicle` heading `way`.
    pub fn shadow_picture(vehicle: &str, way: &str) -> String {
        format!("{SHADOWS}{vehicle}_{way}")
    }

    /// Its picture heading `way`: the body of one that drives, the whole of one that stands.
    pub fn body(&self, way: &str) -> String {
        Self::body_picture(self.name, way)
    }

    /// The wheels under `body()` of one that drives, once it has covered `travelled` px of road
    /// (`RollingWheels::picture()`); nothing for one that stands, whose wheels are in its picture.
    pub fn wheels(&self, way: &str, travelled: f64) -> String {
        if !self.drives {
            return String::new();
        }
        let sector = EIGHT_WAYS
            .iter()
            .position(|&one| one == way)
            .map_or(-1, |at| at as i64);
        Self::wheels_picture(self.name, sector, travelled)
    }

    /// The long shadow it casts heading `way`.
    pub fn shadow(&self, way: &str) -> String {
        Self::shadow_picture(self.name, way)
    }

    /// The point of `shadow()`'s canvas that lies on the middle of the vehicle's ground line.
    pub fn ground_point_on_the_shadow(&self) -> Vec2 {
        self.ground_point_on_the_shadow
    }

    /// The way a vehicle that stands is pictured: the way it is parked, `sector` (`EightDirection`), and for one that
    /// lies across its street, which is up and down the screen on every street, the one of its ends it has a picture of.
    /// Replaces `EventVehicleLook._way_of()`.
    pub fn standing_way(&self, body: &BodySpec, sector: i64) -> &'static str {
        if body.lies() != Lie::Across {
            way_of(sector)
        } else if self.ways.contains(&"north") {
            "north"
        } else {
            "south"
        }
    }

    /// How far along the screen from its place the middle of a vehicle lies that stands across `house`
    /// (`BodyStance.backs_in_over()`) with its nose at the curb, heading `way`; 0 for one with no such ground. Replaces
    /// `EventVehicleLook._middle_of_a_backed_in_one()`.
    pub fn middle_of_a_backed_in_one(&self, house: Rect, way: &str) -> f64 {
        if !house.has_area() {
            return 0.0;
        }
        let half = VehicleFootprint::of(self.name).half_length(false);
        if way == "west" {
            house.position.x() + half
        } else {
            house.end().x() - half
        }
    }

    /// The empty rows below what each view draws, by view, as `ModelledVehicle` takes them.
    pub fn canvas_margins(&self) -> &OrderedMap<&'static str, f64> {
        &self.canvas_margins
    }

    /// The round of the person who works at it, one step after another and then over again, where it is a set
    /// one: the cable crew's and the power crew's. Empty for every other vehicle, the seller's and the sewer
    /// crew's included, whose rounds are drawn anew each time (`VanCrewClock`).
    pub fn worker_round(&self) -> Vec<Beat> {
        self.round.clone()
    }

    /// The pictures of its doors heading `way`, each door's in the order it opens, the open one last; none
    /// where it has no door or its door is turned away.
    pub fn doors(&self, way: &str) -> &[Overlay] {
        held(&self.doors, way)
    }

    /// The pictures of the person who moves in it, heading `way`: the ice cream truck's seller, whoever works
    /// at the repair van's site, or the two in the fire truck's front seats.
    pub fn people(&self, way: &str) -> &[Overlay] {
        held(&self.people, way)
    }

    /// The lamps it has pictures of, by their names in `VehicleLamps`.
    pub fn lamps(&self) -> Vec<&'static str> {
        self.lamps.keys().copied().collect()
    }

    /// Whether the lamp `named` is seen on it heading `way`.
    pub fn shows_lamp(&self, way: &str, named: &str) -> bool {
        self.lamps
            .iter()
            .any(|(&lamp, ways)| lamp == named && ways.contains(&way))
    }

    /// The lamp `named` while it shines, with the light round it, to be laid over `body()` on the same foot:
    /// its canvas is higher and wider than the body's, by the same on both sides.
    pub fn lamp(&self, way: &str, named: &str) -> String {
        format!("{}_{named}", self.body(way))
    }

    /// The bar on its roof is seen from everywhere, the two lamps in its grille from in front.
    fn with_a_police_cars_lamps(mut self) -> Self {
        for named in [
            "bar_1_blue",
            "bar_1_white",
            "bar_2_red",
            "bar_2_white",
            "bar_3_red",
            "bar_4_red",
            "bar_4_white",
            "bar_5_blue",
            "bar_5_white",
        ] {
            self.lamps.insert(named, EIGHT_WAYS.to_vec());
        }
        for named in ["grille_left", "grille_right"] {
            self.lamps
                .insert(named, vec!["south-east", "south", "south-west"]);
        }
        self
    }

    /// The lamps on its roof and at its back are seen from everywhere, the two over its headlights from in front
    /// and from the side.
    fn with_a_fire_trucks_lamps(mut self) -> Self {
        for named in [
            "lamp_1",
            "lamp_2",
            "lamp_3",
            "lamp_4",
            "lamp_5",
            "lamp_6",
            "lamp_7",
            "lamp_8",
            "lamp_m_left",
            "lamp_m_right",
            "lamp_rear_red",
            "lamp_rear_blue",
        ] {
            self.lamps.insert(named, EIGHT_WAYS.to_vec());
        }
        for named in ["lamp_front_left", "lamp_front_right"] {
            self.lamps.insert(
                named,
                vec!["east", "south-east", "south", "south-west", "west"],
            );
        }
        self
    }

    fn driving(mut self) -> Self {
        self.drives = true;
        self
    }

    /// The game draws it driving (`driving_as()`): a car that drives and has not this is drawn from its look's
    /// old pictures.
    fn in_the_game(mut self) -> Self {
        self.is_drawn_driving = true;
        self
    }

    /// A van's doors: the sliding one in the side in view heading east or west, and the two at its back heading
    /// up the screen, one picture of both. Heading down the van hides them.
    fn with_sliding_doors(mut self, east_at: Vec2, west_at: Vec2, back_at: Vec2) -> Self {
        self.add_door("east", "right_side", SLIDE_PICTURES, east_at);
        self.add_door("west", "left_side", SLIDE_PICTURES, west_at);
        self.add_door("north", "both_back", 1, back_at);
        self
    }

    /// The police car's front doors, shut or open: the one in the side in view heading east or west, and either
    /// side's heading up or down the screen.
    fn with_front_doors(mut self) -> Self {
        self.add_door("east", "right_front", 1, Vec2::new(34.0, 27.0));
        self.add_door("west", "left_front", 1, Vec2::new(27.0, 26.0));
        self.add_door("south", "left_front", 1, Vec2::new(45.0, 37.0));
        self.add_door("south", "right_front", 1, Vec2::new(-6.0, 28.0));
        self.add_door("north", "left_front", 1, Vec2::new(-6.0, 28.0));
        self.add_door("north", "right_front", 1, Vec2::new(45.0, 28.0));
        self
    }

    /// The fire truck's front doors, shut or open: the one in the side in view heading east or west, and either
    /// side's heading up or down the screen.
    fn with_a_fire_trucks_doors(mut self) -> Self {
        self.add_door("east", "right_front", 1, Vec2::new(158.0, 42.0));
        self.add_door("west", "left_front", 1, Vec2::new(8.0, 42.0));
        self.add_door("south", "left_front", 1, Vec2::new(58.0, 120.0));
        self.add_door("south", "right_front", 1, Vec2::new(-13.0, 120.0));
        self.add_door("north", "left_front", 1, Vec2::new(-13.0, 19.0));
        self.add_door("north", "right_front", 1, Vec2::new(60.0, 19.0));
        self
    }

    fn add_door(&mut self, way: &'static str, door: &str, pictures: i64, corner: Vec2) {
        let mut made = self.doors(way).to_vec();
        for n in 0..pictures {
            made.push(Overlay::new(
                format!("{}_door_{door}_{}", self.body(way), n + 1),
                corner,
            ));
        }
        self.doors.insert(way, made);
    }

    fn with_seller(mut self) -> Self {
        self.add_person("east", "seller", Vec2::new(39.0, 49.0), SELLING);
        self.add_person("west", "seller", Vec2::new(86.0, 49.0), SELLING);
        self.add_person(
            "south",
            "seller_left",
            Vec2::new(-5.0, 54.0),
            SELLING_END_ON,
        );
        self.add_person(
            "south",
            "seller_right",
            Vec2::new(60.0, 54.0),
            SELLING_END_ON,
        );
        self.add_person(
            "north",
            "seller_left",
            Vec2::new(-5.0, 82.0),
            SELLING_END_ON,
        );
        self.add_person(
            "north",
            "seller_right",
            Vec2::new(60.0, 82.0),
            SELLING_END_ON,
        );
        self
    }

    /// The two firefighters in the fire truck's front seats, seen from everywhere but right behind it.
    fn with_men_in_front(mut self) -> Self {
        for (way, corner) in [
            ("east", Vec2::new(161.0, 46.0)),
            ("south-east", Vec2::new(90.0, 66.0)),
            ("south", Vec2::new(8.0, 128.0)),
            ("south-west", Vec2::new(17.0, 79.0)),
            ("west", Vec2::new(17.0, 46.0)),
            ("north-west", Vec2::new(16.0, 37.0)),
            ("north-east", Vec2::new(106.0, 27.0)),
        ] {
            self.add_person(way, "men", corner, &["seated"]);
        }
        self
    }

    fn with_worker(mut self) -> Self {
        self.add_person("east", "worker", Vec2::new(16.0, 57.0), WORKING);
        self.add_person("west", "worker", Vec2::new(160.0, 70.0), WORKING);
        self.add_person("north", "worker", Vec2::new(13.0, 150.0), WORKING);
        self.add_person("south", "worker", Vec2::new(13.0, 150.0), WORKING);
        self
    }

    /// A worker who goes through `a_round`, with a picture of every step of it, laid at `corners` (in the order
    /// of `STREET_WAYS`).
    fn with_a_round(mut self, corners: &[Vec2], a_round: Vec<Beat>) -> Self {
        let mut steps: Vec<&str> = Vec::new();
        for beat in &a_round {
            if !steps.contains(&beat.step()) {
                steps.push(beat.step());
            }
        }
        for (&way, &corner) in STREET_WAYS.iter().zip(corners) {
            self.add_person(way, "worker", corner, &steps);
        }
        self.round = a_round;
        self
    }

    fn add_person(&mut self, way: &'static str, who: &str, corner: Vec2, steps: &[&str]) {
        let mut made = self.people(way).to_vec();
        for step in steps {
            made.push(Overlay::new(
                format!("{}_{who}_{step}", self.body(way)),
                corner,
            ));
        }
        self.people.insert(way, made);
    }
}

/// **One step of the round somebody at a vehicle goes through** (`worker_round()`): the word of its picture,
/// and the least and the most seconds it is held.
#[derive(Clone, Debug, PartialEq)]
pub struct Beat {
    /// Starts as `""`.
    step: String,
    /// Starts as `Vec2::ZERO`.
    held: Vec2,
}

impl Beat {
    pub fn new(word: String, least: f64, most: f64) -> Self {
        Self {
            step: word,
            held: Vec2::new(least, most),
        }
    }

    pub fn step(&self) -> &str {
        &self.step
    }

    /// The least and the most seconds it is held.
    pub fn held(&self) -> Vec2 {
        self.held
    }
}

/// **A small picture laid on a vehicle's**: a door open or on its way, or the person who moves in it at one
/// step.
#[derive(Clone, Debug)]
pub struct Overlay {
    /// Starts as `""`.
    picture: String,
    /// Starts as `Vec2::ZERO`.
    at: Vec2,
}

impl Overlay {
    pub fn new(named: String, corner: Vec2) -> Self {
        Self {
            picture: named,
            at: corner,
        }
    }

    pub fn picture(&self) -> &str {
        &self.picture
    }

    /// Where its top left corner lies, counted from the top left corner of the vehicle's picture of the same
    /// way.
    pub fn at(&self) -> Vec2 {
        self.at
    }
}

#[cfg(test)]
mod tests;
