//! The rules of `ports` against the old game's answers, to the bit: a car's berth, what of her is near a way, the bumps,
//! the crosswalk wish walked through three cities, and a source's cost ahead. `game/recordings/ports/ask.sh` writes the
//! answers; each line is worked out here again from its own inputs and compared as it is written.

use base::vehicle_footprint::CROWD_CAR;
use base::{
    Cell, CitySizes, GroundRule, HerGround, Json, Rect, StreetLane, StreetLattice, TileType, Vec2,
    VehicleFootprint,
};
use facts::{CityDraft, DrivenWay, OpenGround, TrafficSignals, WorldMap};
use ports::{
    AllThatLands, Berth, CrosswalkWish, FakeCity, FrontParts, Gives, HerCrossing, HerNow,
    HerOnTheStreet, bump_direction, bump_overlap, expected_impact, middle_of_the_fire, net_landed,
};
use rows::PictureSizes;
use rows::city_kit::Entrance;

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

fn berths_and_the_rest(lines: &str) -> usize {
    let mut berth = Berth::default();
    let mut her = None;
    let mut heading = Vec2::ZERO;
    let mut compared = 0;
    for line in lines.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let want = match words[0] {
            "begin" => {
                berth = Berth::begin_at(float(words[1]));
                berth.keeps = float(words[2]);
                line.to_owned()
            }
            "drives" => {
                berth.drives(float(words[1]));
                format!("drives {} {}", words[1], of(berth.over))
            }
            "after" => format!(
                "after {} {}",
                words[1],
                of(berth.over_after(float(words[1])))
            ),
            "lay" => {
                heading = place(words[3]);
                lay(&berth, &words)
            }
            "spare" => {
                let band = place(words[1]);
                let lane = StreetLane::new(0, band.x(), band.y(), true, -1.0, false);
                let spare = Berth::spare_in(&lane, float(words[2]));
                format!(
                    "spare {} {} {} {}",
                    at(lane.band()),
                    words[2],
                    of(spare),
                    at(Berth::toward_the_middle(heading))
                )
            }
            "her" => {
                let (made, line) = her_line(&words);
                her = Some(made);
                line
            }
            "near" => {
                let her: &HerOnTheStreet = her.as_ref().expect("her comes first");
                let way = Rect::at(place(words[1]), place(words[2]));
                let near = u8::from(her.is_near(way));
                format!("near {} {near}", rect(way))
            }
            "overlap" => {
                let (distance, reach) = (float(words[1]), float(words[3]));
                let over = bump_overlap(distance, words[2] == "1", reach);
                format!(
                    "overlap {} {} {} {}",
                    words[1],
                    words[2],
                    words[3],
                    of(over)
                )
            }
            "direction" => {
                let way = bump_direction(place(words[1]), place(words[2]));
                format!("direction {} {} {}", words[1], words[2], at(way))
            }
            "net" => {
                let net = net_landed(float(words[1]), float(words[2]), float(words[3]));
                format!("net {} {} {} {}", words[1], words[2], words[3], of(net))
            }
            other => panic!("an answer of a kind unknown here: {other}"),
        };
        assert_eq!(want, line);
        compared += 1;
    }
    compared
}

fn lay(berth: &Berth, words: &[&str]) -> String {
    let mut way = DrivenWay::new(&VehicleFootprint::of(CROWD_CAR));
    let already = float(words[1]);
    if already > 0.0 {
        way.goes_straight(Vec2::ZERO, Vec2::RIGHT, already);
    }
    let skipped = way.pieces().len();
    let (from, heading) = (place(words[2]), place(words[3]));
    berth.lay(&mut way, from, heading, float(words[4]), float(words[5]));
    let mut line = words[..6].join(" ");
    for piece in way.pieces().iter().skip(skipped) {
        line = format!("{line} {} {}", at(piece.place(0.0)), of(piece.length()));
    }
    line
}

fn her_line(words: &[&str]) -> (HerOnTheStreet, String) {
    let (middle, pram) = (place(words[1]), place(words[2]));
    let ground = if pram == Vec2::INF {
        HerGround::new(middle)
    } else {
        HerGround::with_stroller(middle, pram, 8.0)
    };
    let count: usize = words[5].parse().expect("a count");
    let crossing = |i: usize| HerCrossing {
        ground: Rect::at(place(words[6 + 4 * i]), place(words[7 + 4 * i])),
        road_runs_up: true,
        hers_in: 0.0,
        wants_to_cross: false,
        steps_out: false,
    };
    let her = HerOnTheStreet {
        ground,
        going: place(words[3]),
        crossings: (0..count).map(crossing).collect(),
        horn_seconds: 1.0,
    };
    let mut line = format!(
        "her {} {} {} {} {count}",
        words[1],
        words[2],
        words[3],
        of(her.comes_to())
    );
    for one in &her.crossings {
        line = format!("{line} {} {}", rect(one.ground), rect(her.leans_over(one)));
    }
    (her, line)
}

fn walks(lines: &str) -> usize {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut town: Option<(FakeCity, TrafficSignals)> = None;
    let mut wish = CrosswalkWish::default();
    let mut compared = 0;
    for (number, line) in lines.lines().enumerate() {
        let words: Vec<&str> = line.split(' ').collect();
        match words[0] {
            "city" => {
                let mut draft = CityDraft::new(&lattice, GroundRule::shipped());
                for tile in &words[3..] {
                    let (x, y) = tile.split_once(',').expect("a tile");
                    let cell = Cell::new(x.parse().expect("x"), y.parse().expect("y"));
                    draft.set_tile(cell, TileType::Crossing);
                }
                draft.lay_main_road(words[2].parse().expect("the main road"));
                let map = draft.laid().clone();
                let lights = TrafficSignals::new(&map);
                town = Some((FakeCity::new(map), lights));
            }
            "walk" => {
                let (_, lights) = town.as_mut().expect("a city comes first");
                lights.use_power(words[1] == "1");
                wish = CrosswalkWish::default();
            }
            "step" => {
                let (city, lights) = town.as_mut().expect("a city comes first");
                let delta = float(words[1]);
                lights.advance(delta);
                let mut her = HerNow::standing(place(words[2]), Vec2::RIGHT);
                her.velocity = place(words[3]);
                wish.follow(delta, &her, city, lights);
                let seen = wish.her_on_the_street(&her, city);
                let mut got = format!(
                    "step {} {} {} {}",
                    words[1],
                    words[2],
                    words[3],
                    of(seen.horn_seconds)
                );
                for one in &seen.crossings {
                    got = format!(
                        "{got} {} {}{}{} {}",
                        rect(one.ground),
                        u8::from(one.road_runs_up),
                        u8::from(one.wants_to_cross),
                        u8::from(one.steps_out),
                        of(one.seconds_until_hers(false))
                    );
                }
                assert_eq!(got, line, "line {number}");
                compared += 1;
            }
            other => panic!("an answer of a kind unknown here: {other}"),
        }
    }
    compared
}

/// The source `impact.gd` asks about: its field falls off in a straight line to nothing at its reach.
struct Falls {
    from: Vec2,
    peak: f64,
    reach: f64,
    goes: Vec2,
    reckoned: bool,
    catches: f64,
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
    fn costs_if_it_catches(&self, _at: Vec2) -> f64 {
        self.catches
    }
}

fn costs(lines: &str) -> usize {
    let open = OpenGround::new(GroundRule::shipped());
    let mut compared = 0;
    for line in lines.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let source = Falls {
            from: place(words[0]),
            peak: float(words[1]),
            reach: float(words[2]),
            goes: place(words[3]),
            reckoned: words[4] == "1",
            catches: float(words[5]),
        };
        let her = place(words[6]);
        let lands = (words[7] == "1").then(|| AllThatLands {
            her: HerGround::new(her),
            her_velocity: place(words[8]),
            decay_rate: 3.0,
            sensitivity: float(words[9]),
            total: float(words[10]),
            decay_taken: float(words[11]),
        });
        let cost = expected_impact(&source, her, lands.as_ref(), &open);
        assert_eq!(of(cost), words[12], "{line}");
        compared += 1;
    }
    compared
}

/// The words of a list, none where it is written `-`.
fn listed(word: &str) -> impl Iterator<Item = &str> {
    word.split(',').filter(|one| *one != "-")
}

fn cell(word: &str) -> Cell {
    let (x, y) = word.split_once(':').expect("a cell");
    let number = |part: &str| part.parse().expect("a number");
    Cell::new(number(x), number(y))
}

/// The front a line of `fire.txt` puts together, and the old game's middle of its fire: `INF` there where nothing burns.
fn a_burning_front(words: &[&str]) -> (FrontParts, f64) {
    let spot = |word: &str| (word != "-").then(|| place(word));
    let windows = listed(words[1]).map(|window| {
        let (which, at) = window.rsplit_once(':').expect("a window and its place");
        (cell(which), place(at))
    });
    let entrances = [
        Entrance::WithAVase,
        Entrance::FramingTheWindow,
        Entrance::UnderAFace,
    ];
    let stone = (words[8] != "-").then(|| {
        let (which, at) = words[8].split_once(':').expect("which and where");
        (
            entrances[which.parse::<usize>().expect("a number")],
            place(at),
        )
    });
    let parts = FrontParts {
        windows: windows.collect(),
        tall: listed(words[2]).map(cell).collect(),
        kept_from_fire: listed(words[3]).map(cell).collect(),
        in_stone: listed(words[4]).map(cell).collect(),
        entrance: spot(words[5]),
        shops: listed(words[6]).map(place).collect(),
        portico: spot(words[7]),
        stone_entrance: stone,
        ..FrontParts::default()
    };
    (parts, float(words[9]))
}

#[test]
fn the_middle_of_a_fire_is_the_old_games_on_every_kind_of_front() {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    let sizes = PictureSizes::read(&Json::parse(&text).expect("JSON")).expect("a whole table");
    let mut compared = 0;
    for line in include_str!("old_game/answers/fire.txt").lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let (parts, theirs) = a_burning_front(&words);
        let ours = middle_of_the_fire(&parts, &sizes).unwrap_or(f64::INFINITY);
        assert_eq!(of(ours), of(theirs), "{line}");
        compared += 1;
    }
    assert_eq!(compared, 1 + 16 + 3 + 3 + 60);
}

#[test]
fn the_berth_her_and_the_bumps_come_to_what_the_old_game_says() {
    let compared = berths_and_the_rest(include_str!("old_game/answers/numbers.txt"));
    assert!(compared > 2000, "{compared}");
}

#[test]
fn the_crosswalks_that_are_hers_are_those_of_the_old_game_at_every_step() {
    let compared = walks(include_str!("old_game/answers/wish.txt"));
    assert_eq!(compared, 3 * 9 * 32);
}

#[test]
fn a_cost_ahead_is_the_old_games() {
    let compared = costs(include_str!("old_game/answers/impact.txt"));
    assert_eq!(compared, 400);
}
