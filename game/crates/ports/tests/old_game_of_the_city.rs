//! The rules of `ports` along a street, over a city and over what is live, against the old game's answers, to the bit.
//! `game/recordings/ports/ask.sh` writes them. Each line is worked out here from its own inputs and compared as it is
//! written. The cities are the three the old game wrote for `facts`' tests.

use base::{
    Cell, CitySizes, HerGround, Json, OrderedMap, Rect, StreetLattice, Vec2, VehicleFootprint,
};
use facts::{CityMap, CityNow, EventPlan, LaneRun, OpenGround, Today, WorldMap};
use ports::{
    Alert, BabyNow, EventNow, EventPhase, ExcitementSources, FakeEvents, FrontStop, Gives,
    HerCrossing, HerNow, Landed, LaneKey, SourceId, StopOnAWay, Told, TurnAsk, TurnNow, Turns,
    add_what_it_will_give, all_that_lands, is_short_of_road, junction_boxes, level_with_her,
    mark_over_her, place_back, plans_near, roads_to_a_stop, stands_in_a_pit, stands_over_a_foot,
    way_down_a_road,
};
use rows::{EventCatalogue, EventDef};
use std::rc::Rc;

fn bytes<const N: usize>(word: &str) -> [u8; N] {
    assert_eq!(word.len(), N * 2, "{word}");
    std::array::from_fn(|i| u8::from_str_radix(&word[2 * i..2 * i + 2], 16).expect("hex"))
}

fn float(word: &str) -> f64 {
    f64::from_bits(u64::from_le_bytes(bytes(word)))
}

fn place(word: &str) -> Vec2 {
    let all: [u8; 8] = bytes(word);
    let part = |from: usize| {
        let four = std::array::from_fn(|i| all[from + i]);
        f64::from(f32::from_bits(u32::from_le_bytes(four)))
    };
    Vec2::new(part(0), part(4))
}

fn hex(all: &[u8]) -> String {
    all.iter().map(|one| format!("{one:02x}")).collect()
}

fn of(value: f64) -> String {
    hex(&value.to_bits().to_le_bytes())
}

fn at(value: Vec2) -> String {
    format!(
        "{}{}",
        hex(&value.x.to_bits().to_le_bytes()),
        hex(&value.y.to_bits().to_le_bytes())
    )
}

fn rect(value: Rect) -> String {
    format!("{} {}", at(value.position), at(value.size))
}

fn places(word: &str) -> Vec<Vec2> {
    word.split(',').map(place).collect()
}

fn written(all: &[Vec2]) -> String {
    all.iter().map(|one| at(*one)).collect::<Vec<_>>().join(",")
}

/// The sizes `city_file.gd` calls uneven, whose streets have tiles of another size than its blocks.
fn lattice(uneven: bool) -> Rc<StreetLattice> {
    let asked: OrderedMap<String, String> = [
        ("block", "10x10"),
        ("streets-up", "80,128"),
        ("streets-across", "72,96"),
    ]
    .iter()
    .filter(|_| uneven)
    .map(|(name, said)| (name.to_string(), said.to_string()))
    .collect();
    Rc::new(StreetLattice::new(&CitySizes::read(&asked), None))
}

fn city(seed: i64) -> (Rc<StreetLattice>, CityMap) {
    let lattice = lattice(seed % 3 == 2);
    let path = format!(
        "{}/../facts/tests/old_game/answers/city-{seed}.json",
        env!("CARGO_MANIFEST_DIR")
    );
    let file = std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{path}: {why}"));
    let file = Json::parse(&file).unwrap_or_else(|why| panic!("{seed}: {why:?}"));
    let value = file.get("value").expect("a file holds a value");
    let map = CityMap::of_a_file(value, &lattice, &lattice.ground_rule())
        .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
    (lattice, map)
}

#[test]
fn the_rules_along_a_street_and_a_road_come_to_what_the_old_game_says() {
    let mut compared = 0;
    for line in include_str!("old_game/answers/lines.txt").lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let got = match words[0] {
            "box" => box_line(&words),
            "crossing" => crossing_line(&words),
            "road" => {
                let road = places(words[1]);
                let level = level_with_her(&road, place(words[2]));
                let way = way_down_a_road(&road, float(words[4]));
                format!(
                    "road {} {} {} {} {}",
                    words[1],
                    words[2],
                    of(level),
                    words[4],
                    written(&way)
                )
            }
            "back" => {
                let back = place_back(&places(words[1]), float(words[2]));
                format!("back {} {} {}", words[1], words[2], at(back))
            }
            other => panic!("an answer of a kind unknown here: {other}"),
        };
        assert_eq!(got, line);
        compared += 1;
    }
    assert!(compared > 500, "{compared}");
}

fn box_line(words: &[&str]) -> String {
    let lattice = lattice(words[1] == "1");
    let crossing = lattice.cross_streets(words[2] == "1");
    let index: i32 = words[3].parse().expect("an index");
    let (along, forward) = (float(words[4]), words[5] == "1");
    format!(
        "box {} {} {index} {} {} {} {} {} {} {} {} {} {}",
        words[1],
        words[2],
        words[4],
        words[5],
        of(junction_boxes::center(crossing, index)),
        junction_boxes::holding(crossing, along).unwrap_or(-1),
        junction_boxes::ahead(crossing, along, forward),
        junction_boxes::past(crossing, along, forward),
        junction_boxes::behind(crossing, along, forward),
        of(junction_boxes::entry(crossing, index, forward)),
        of(junction_boxes::exit(crossing, index, forward)),
        of(junction_boxes::short_of(crossing, index, forward)),
    )
}

/// `crossing <her> <stroller> <ground> <runs up> <steps out> <from> <ground with her> <nearest> `
fn crossing_line(words: &[&str]) -> String {
    let (middle, pram) = (place(words[1]), place(words[2]));
    let her = if pram == Vec2::INF {
        HerGround::new(middle)
    } else {
        HerGround::with_stroller(middle, pram, 8.0)
    };
    let crossing = HerCrossing {
        ground: Rect::at(place(words[3]), place(words[4])),
        road_runs_up: words[5] == "1",
        hers_in: 0.0,
        wants_to_cross: false,
        steps_out: words[6] == "1",
    };
    format!(
        "{} {} {} ",
        words[..8].join(" "),
        rect(crossing.ground_with(&her)),
        at(crossing.nearest_to(place(words[7]))),
    )
}

/// One corner as the old game turned it.
#[derive(Clone)]
struct Corner {
    vehicle: &'static str,
    junction: Cell,
    way: Vec2,
    out: Cell,
    at: Vec2,
    behind: bool,
    /// Where along its street the arc begins and how long it is; for a long vehicle neither.
    begins: f64,
    length: f64,
    places: Vec<Vec2>,
}

/// The turns of one vehicle as the old game laid them: what `crowd` hands `ports`.
#[derive(Default)]
struct Recorded {
    corners: Vec<Corner>,
}

impl Recorded {
    fn written(&mut self, words: &[&str]) {
        let is_long = words[0] == "long";
        let cell = |x: &str, y: &str| Cell::new(x.parse().expect("x"), y.parse().expect("y"));
        let out = place(words[5]);
        self.corners.push(Corner {
            vehicle: ["fire_truck", "crowd_car"]
                .into_iter()
                .find(|name| *name == words[1])
                .expect("a vehicle of the script"),
            junction: cell(words[2], words[3]),
            way: place(words[4]),
            out: Cell::new(out.x as i32, out.y as i32),
            at: place(words[6]),
            behind: words[7] == "1",
            begins: if is_long { 0.0 } else { float(words[8]) },
            length: if is_long { 0.0 } else { float(words[9]) },
            places: places(words[if is_long { 8 } else { 10 }]),
        });
    }

    fn corner(&self, junction: Cell, way: Vec2, out: Cell) -> &Corner {
        self.corners
            .iter()
            .find(|one| (one.junction, one.way, one.out) == (junction, way, out))
            .unwrap_or_else(|| panic!("no corner {junction:?} {way:?} {out:?} was written"))
    }

    fn of_the_turn(&self, turn: &TurnNow) -> &Corner {
        let out = Cell::new(turn.exit_heading.x as i32, turn.exit_heading.y as i32);
        self.corner(turn.junction, turn.entry_heading, out)
    }
}

impl Turns for Recorded {
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        let corner = self.corner(asked.junction, asked.heading, asked.out);
        assert_eq!(at(asked.at), at(corner.at), "where the car is");
        assert_eq!(asked.vehicle, VehicleFootprint::of(corner.vehicle));
        let begins = if asked.heading.y == 0.0 {
            Vec2::new(corner.begins, asked.at.y())
        } else {
            Vec2::new(asked.at.x(), corner.begins)
        };
        let lane = LaneRun {
            vertical: asked.out.y != 0,
            corridor: 0,
            offset: 0,
            direction: 1.0,
        };
        (!corner.behind).then(|| TurnNow {
            junction: asked.junction,
            entry: begins,
            entry_heading: asked.heading,
            exit: Vec2::ZERO,
            exit_heading: Vec2::new(f64::from(asked.out.x), f64::from(asked.out.y)),
            exit_lane: LaneKey::of(lane),
            exit_corridor: 0,
            length: corner.length,
            covered: 0.0,
            radius: 0.0,
            room_behind: 0.0,
        })
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        let corner = self.of_the_turn(turn);
        let i = (1..=4_u32)
            .find(|i| of(corner.length * f64::from(*i) / 4.0) == of(covered))
            .expect("one of the four places of an arc");
        (corner.places[i as usize - 1], Vec2::ZERO)
    }
    fn places_of_a_long_turn(&self, turn: &TurnNow) -> Vec<Vec2> {
        self.of_the_turn(turn).places.clone()
    }
}

/// `roads <vehicle> <the other way> <ways: out:at:furthest,...> <road> <road> ...`
fn roads_line(city: CityNow<'_>, turns: &Recorded, words: &[&str]) -> String {
    let ways = words[3].split(',').map(|way| {
        let parts: Vec<&str> = way.split(':').collect();
        StopOnAWay {
            out: place(parts[0]),
            at: place(parts[1]),
            furthest: place(parts[2]),
        }
    });
    let stop = FrontStop(ways.collect());
    let vehicle = VehicleFootprint::of(words[1]);
    let its_own = turns.corners.iter().filter(|one| one.vehicle == words[1]);
    let turns = Recorded {
        corners: its_own.cloned().collect(),
    };
    let roads = roads_to_a_stop(city, &stop, words[2] == "1", &vehicle, &turns);
    let roads: Vec<String> = roads.iter().map(|road| written(road)).collect();
    format!("{} {}", words[..4].join(" "), roads.join(" "))
}

fn near_line(rows: &EventCatalogue, words: &[&str]) -> String {
    let ground = Rect::at(place(words[1]), place(words[2]));
    let plans: Vec<EventPlan> = words[4]
        .split(',')
        .map(|one| {
            let (id, spot) = one.split_once(':').expect("a row and its place");
            EventPlan::new(&rows.by_id(id).expect("a row"), place(spot), &[])
        })
        .collect();
    let among: Vec<&EventPlan> = plans.iter().collect();
    let found: Vec<String> = plans_near(ground, float(words[3]), &among)
        .iter()
        .map(usize::to_string)
        .collect();
    format!("{} {}", words[..5].join(" "), found.join(","))
}

#[test]
fn what_is_worked_out_over_a_city_is_the_old_games() {
    let mut town = None;
    let mut turns = Recorded::default();
    let mut compared = OrderedMap::<String, usize>::new();
    for line in include_str!("old_game/answers/city.txt").lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if words[0] == "city" {
            let (lattice, map) = city(words[1].parse().expect("a seed"));
            let today = Today::new(&map);
            let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
            town = Some((map, today, rows));
            turns = Recorded::default();
            continue;
        }
        *compared.get_or_insert_with(words[0].to_owned(), || 0) += 1;
        let (map, today, rows) = town.as_ref().expect("a city comes first");
        let now = CityNow { map, today };
        let row = |id: &str| -> Rc<EventDef> { rows.by_id(id).expect("a row of the catalogue") };
        let got = match words[0] {
            "turn" | "long" => {
                turns.written(&words);
                continue;
            }
            "near" => near_line(rows, &words),
            "stands" => {
                let (def, spot, facing) = (row(words[1]), place(words[2]), place(words[3]));
                let over = u8::from(stands_over_a_foot(now, &def, spot, facing));
                let pit = u8::from(stands_in_a_pit(now, &def, spot, facing));
                format!("{} {over} {pit}", words[..4].join(" "))
            }
            "short" => {
                let y: i32 = words[1].parse().expect("a row");
                let said: String = (0..map.size_in_tiles().x)
                    .map(|x| char::from(b'0' + u8::from(is_short_of_road(now, Cell::new(x, y)))))
                    .collect();
                let said = if said.contains('1') { said } else { "-".into() };
                format!("short {y} {said}")
            }
            "roads" => roads_line(now, &turns, &words),
            other => panic!("an answer of a kind unknown here: {other}"),
        };
        assert_eq!(got, line);
    }
    for kind in ["near", "stands", "short", "roads"] {
        let many = compared.get(&kind.to_owned()).is_some_and(|n| *n > 30);
        assert!(many, "{kind}");
    }
}

/// The source of `impact.gd`: its field falls off in a straight line to nothing at its reach.
struct Falls {
    from: Vec2,
    peak: f64,
    reach: f64,
    goes: Vec2,
    reckoned: bool,
}

impl Gives for Falls {
    fn gives_at(&self, _world: &dyn WorldMap, at: Vec2, after: f64) -> f64 {
        let from = self.from + self.goes * after;
        base::floats::maxf(0.0, self.peak * (1.0 - from.distance_to(at) / self.reach))
    }
    fn horizon(&self) -> f64 {
        f64::INFINITY
    }
    fn strikes(&self, _world: &dyn WorldMap, _her: &HerGround) -> bool {
        false
    }
    fn goes_at(&self) -> Vec2 {
        self.goes
    }
    fn is_reckoned_ahead(&self) -> bool {
        self.reckoned
    }
}

/// One of the halo's two sets.
struct Set(Vec<Falls>);

impl ExcitementSources for Set {
    fn sources(&self) -> Vec<SourceId> {
        (0..self.0.len() as u32).map(SourceId::Bump).collect()
    }
    fn sources_at(&self, _world: &dyn WorldMap, _at: Vec2) -> Vec<(SourceId, f64)> {
        Vec::new()
    }
    fn take_what_landed(&mut self, _source: SourceId, _points: f64, _told: &mut Vec<Told>) {}
    fn expected_impact(
        &self,
        _source: SourceId,
        _world: &dyn WorldMap,
        _at: Vec2,
        _lands: Option<&ports::AllThatLands>,
    ) -> f64 {
        0.0
    }
    fn landed(&self, _source: SourceId) -> Landed {
        Landed::default()
    }
    fn add_what_it_will_give(
        &self,
        source: SourceId,
        world: &dyn WorldMap,
        her: &HerNow,
        series: &mut [f64],
    ) {
        let SourceId::Bump(line) = source else {
            panic!("a source of this set");
        };
        add_what_it_will_give(&self.0[line as usize], her, world, series);
    }
    fn will_be_lethal(&self, _source: SourceId, _world: &dyn WorldMap, _her: &HerNow) -> bool {
        false
    }
    fn row_of(&self, _source: SourceId) -> Option<Rc<EventDef>> {
        None
    }
}

/// `lands <her> <walks> <rate> <sensitivity> <bar> <of herself> <sources> <series> <total> <taken>`
#[test]
fn all_that_lands_is_what_the_old_halo_finds() {
    let open = OpenGround::new(base::GroundRule::shipped());
    let mut compared = 0;
    for line in include_str!("old_game/answers/lands.txt").lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let mut her = HerNow::standing(place(words[1]), Vec2::RIGHT);
        her.velocity = place(words[2]);
        let mut baby = BabyNow::awake();
        (baby.decay_rate, baby.sensitivity) = (float(words[3]), float(words[4]));
        (baby.excitement, baby.incoming_from_herself) = (float(words[5]), float(words[6]));
        let mut sets = [Set(Vec::new()), Set(Vec::new())];
        for one in words[7].split(',').filter(|one| *one != "-") {
            let parts: Vec<&str> = one.split(':').collect();
            sets[usize::from(parts[0] == "1")].0.push(Falls {
                from: place(parts[1]),
                peak: float(parts[2]),
                reach: float(parts[3]),
                goes: place(parts[4]),
                reckoned: parts[5] == "1",
            });
        }
        let owners: [&dyn ExcitementSources; 2] = [&sets[0], &sets[1]];
        let mut series = vec![0.0; 20];
        for owner in owners {
            for source in owner.sources() {
                owner.add_what_it_will_give(source, &open, &her, &mut series);
            }
        }
        let series: Vec<String> = series
            .iter()
            .map(|rate| of(rate * baby.sensitivity))
            .collect();
        assert_eq!(series.join(","), words[8], "{line}");
        let lands = all_that_lands(&owners, &open, &her, &baby);
        assert_eq!(lands.her_velocity, her.velocity);
        assert_eq!(lands.decay_rate, baby.decay_rate);
        assert_eq!(lands.sensitivity, baby.sensitivity);
        // With no source the old halo tells nobody, so there is nothing to compare the two sums with.
        if words[9] != "-" {
            assert_eq!(
                format!("{} {}", of(lands.total), of(lands.decay_taken)),
                format!("{} {}", words[9], words[10]),
                "{line}"
            );
        }
        compared += 1;
    }
    assert!(compared > 80, "{compared}");
}

/// `mark <her> <walks> <row:place:going:flags,...> <level>`, the flags being closes, gone, hand, lost, warns, waits.
#[test]
fn the_mark_over_her_is_the_old_games() {
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice(false));
    let open = OpenGround::new(base::GroundRule::shipped());
    let mut compared = [0; 3];
    for line in include_str!("old_game/answers/mark.txt").lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let mut her = HerNow::standing(place(words[1]), Vec2::RIGHT);
        her.velocity = place(words[2]);
        let mut events = FakeEvents::default();
        for one in words[3].split(',') {
            let parts: Vec<&str> = one.split(':').collect();
            let flag = |i: usize| parts[3].as_bytes()[i] == b'1';
            let row = rows.by_id(parts[0]).expect("a row of the catalogue");
            let mut event = EventNow::standing(&row, place(parts[1]));
            event.velocity = place(parts[2]);
            event.is.driving = flag(0);
            if flag(1) {
                event.phase = EventPhase::Gone;
            }
            event.is.warning_by_his_hand_alone = flag(2);
            if flag(3) {
                event.phase = event.phase.max(EventPhase::BarrierAlone);
            }
            event.is.telegraphing = flag(4);
            event.is.waiting = flag(5);
            events.live.seat_made(|id| EventNow { id, ..event });
        }
        let level = match mark_over_her(&events, &open, &her).0 {
            Alert::None => 0,
            Alert::Soon => 1,
            Alert::Now => 2,
        };
        assert_eq!(level.to_string(), words[4], "{line}");
        compared[level] += 1;
    }
    assert!(compared.iter().all(|n| *n > 30), "{compared:?}");
}
