//! **Where a park's people are, and who they are**: about half of the grown-ups sit on its benches and the others stand
//! where there is a reason to, a parent at the playground, two talking beside a path, somebody alone at the open place, and
//! children play in the sandbox and on the swings. Placed from the *city* seed, as the park's benches and trees are, so a
//! retried day stands the same people where they stood. Where a day's animals keep some ground, somebody is placed
//! elsewhere, or a bench there stays empty.
//!
//! **Checked before it is accepted, never thinned out afterwards**: somebody stands only where the room they keep is clear
//! of every picture already standing in the park and of everybody else's room, on the park's grass off its paths. A spot
//! that fails is rolled again, a bounded number of times, and a park with too few reasons to stand holds fewer.
//!
//! Replaces `src/city/park_people.gd`.

use crate::clock::PLAYS;
use base::hash::hash_text;
use base::{Cell, Color, Random, Rect, Vec2, floats, palette, words};
use facts::{
    BlockLayout, ChildSpot, CityMap, ParkFurniture, ParkLayout, ParkPaths, ParkStanding, Play,
    Playground,
};
use rows::park_person_clock::Pose;
use rows::park_seat::{EAST, NORTH, SOUTH, WEST};

/// The grown-ups and the children, by the word their pictures carry.
pub const GROWN_UPS: [&str; 4] = ["brown", "gray", "long", "curls"];
pub const CHILDREN: [&str; 2] = ["fair", "tails"];

/// Grown-ups per block's worth of a park's open ground: three for every block's area of tiles, the unit the park's trees
/// are counted in. A four-block calm zone's lot stands 20 grown-ups against a one-block park's 3.
const ADULTS_PER_BLOCK: f64 = 3.0;
/// Of the grown-ups, the share seated on a bench; the rest stand.
const SITTING_SHARE: f64 = 0.5;
/// Children in a sandbox: this many, and one more on half of them.
const SANDBOX_CHILDREN: i64 = 2;
/// The most who stand alone, and the parents at the playground of a larger park; a park of one block has one.
const ALONE: u32 = 2;
const PARENTS: u32 = 2;
/// How far beside a path, the open place or the playground somebody stands, and how far apart two who talk are.
const BESIDE: Vec2 = Vec2::new(8.0, 14.0);
const BETWEEN_TWO: f64 = 22.0;
/// The room a figure's picture keeps from every other picture in the park, in px each way.
const ROOM: f64 = 4.0;
/// How many spots are rolled for somebody who stands beside something: crowns, benches, lamps and beds stand there too.
const TRIES_BESIDE: u32 = 300;
/// The room somebody who stands is given, in px across and up from their feet. It is a size of its own and not the size
/// of a picture, so a new picture moves nobody.
const ROOM_STANDING: Vec2 = Vec2::new(18.0, 38.0);

/// One figure: where they are placed, their coat, who they are and the way they face, and the number their clock runs by.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Placed {
    /// The feet, and for who sits the middle of the bench.
    pub at: Vec2,
    /// One of the crowd's own colors.
    pub coat: Color,
    pub pose: Pose,
    /// Which of [`GROWN_UPS`] or [`CHILDREN`] they are.
    pub who: &'static str,
    pub way: &'static str,
    /// For a child in the sand, which of the two ways it plays.
    pub play: &'static str,
    /// What their clock is drawn from: the run's city and the place.
    pub roll: i64,
    /// What their clock takes the time of the swing from, one number for who swings and who pushes; 0 for everybody else.
    pub together: i64,
}

/// A grown-up who has a place: how they are there, and the way they face.
#[derive(Clone, Copy, Debug, PartialEq)]
pub(crate) struct Stood {
    pub at: Vec2,
    pub pose: Pose,
    pub way: &'static str,
}

/// **The people of the park on `block`**, carved as `layout` on `map`, clear of what stands there and of `kept_clear`,
/// the ground the day's animals keep: the grown-ups first, then the children at its playground where it has one. The same
/// answer for the same city every time it is asked.
///
/// **Who they are moves nobody**: it is worked out from the place, after it is found and on no stream of the city's.
pub fn placed(
    map: &CityMap,
    block: Cell,
    layout: &BlockLayout,
    kept_clear: &[Rect],
) -> Vec<Placed> {
    if !layout.has_open_ground() {
        return Vec::new();
    }
    let (Some(furniture), Some(park)) = (map.park_furniture(block), map.park_layout(block)) else {
        return Vec::new();
    };
    let size = map.lattice().block_size();
    let of_the_block = i64::from(size.x) * i64::from(size.y);
    let lots = floats::maxf(
        1.0,
        layout.open_ground().area() as f64 / of_the_block as f64,
    );
    let playground = furniture.playground().filter(|_| layout.has_playground());
    Park {
        city_seed: map.city_seed(),
        block,
        park,
        furniture,
        lots,
        playground,
    }
    .people(kept_clear)
}

/// What a park's people are placed from.
struct Park<'a> {
    city_seed: i64,
    block: Cell,
    park: &'a ParkLayout,
    furniture: &'a ParkFurniture,
    /// How many blocks' worth of open ground it has, at least 1.
    lots: f64,
    playground: Option<&'a Playground>,
}

impl Park<'_> {
    fn people(&self, kept_clear: &[Rect]) -> Vec<Placed> {
        let mut rng = Random::new(hash_text(&format!(
            "park_people:{}:{}:{}",
            self.city_seed, self.block.x, self.block.y
        )));
        let mut taken = self.furniture.pictures();
        taken.extend_from_slice(kept_clear);
        let adults = (ADULTS_PER_BLOCK * self.lots).round() as i64;
        let mut stood = seated(
            &mut rng,
            self.furniture.benches(),
            (adults as f64 * SITTING_SHARE).ceil() as usize,
            kept_clear,
        );
        stand_the_others(
            &mut rng,
            self.park,
            &Grounds::of(self.park),
            adults as usize,
            self.lots,
            &mut taken,
            &mut stood,
        );
        let spots: Vec<Vec2> = stood.iter().map(|somebody| somebody.at).collect();
        let first = first_dealt(self.city_seed, self.block);
        let dealt = dealt(&spots, &GROWN_UPS, first);
        let mut found: Vec<Placed> = stood
            .iter()
            .zip(dealt)
            .map(|(somebody, who)| Placed {
                at: somebody.at,
                coat: coat(&mut rng),
                pose: somebody.pose,
                who,
                way: somebody.way,
                play: PLAYS[0],
                roll: roll_of(self.city_seed, somebody.at),
                together: 0,
            })
            .collect();
        if let Some(playground) = self.playground {
            found.extend(at_play(
                &mut rng,
                self.city_seed,
                first,
                playground,
                kept_clear,
            ));
        }
        found
    }
}

/// Who sits: `many` at the most, each on a bench of their own, drawn on `rng`; nobody where the day's animals are.
fn seated(
    rng: &mut Random,
    benches: &[ParkStanding],
    many: usize,
    kept_clear: &[Rect],
) -> Vec<Stood> {
    let mut free: Vec<&ParkStanding> = benches
        .iter()
        .filter(|bench| !crowds(bench.drawn(), kept_clear))
        .collect();
    let mut found = Vec::new();
    while found.len() < many && !free.is_empty() {
        let bench = free.remove(rng.randi_range(0, free.len() as i64 - 1) as usize);
        found.push(Stood {
            at: bench.at(),
            pose: Pose::Sitting,
            way: way_named(bench.way().unwrap_or(SOUTH)),
        });
    }
    found
}

/// What a grown-up has a reason to stand beside in one park: its playground, the straight stretches of its paths, and its
/// open place; each empty where the park has none.
struct Grounds {
    playground: Vec<Rect>,
    runs: Vec<Rect>,
    place: Vec<Rect>,
}

impl Grounds {
    fn of(park: &ParkLayout) -> Self {
        let mut playground = Vec::new();
        if park.playground().has_area() {
            playground.push(park.play_ground());
        }
        let mut runs = Vec::new();
        for way in park.paths().runs() {
            runs.extend(way.straights());
        }
        let mut place = Vec::new();
        if !park.paths().place().is_empty() {
            let rim = ParkPaths::PLACES
                .iter()
                .find(|(name, _)| *name == park.paths().place())
                .expect("an open place has one of the three rims")
                .1;
            place.push(Rect::at(park.paths().meets() - rim, rim * 2.0));
        }
        Self {
            playground,
            runs,
            place,
        }
    }
}

/// Stands grown-ups into `stood` until there are `adults`, each with a reason to be there: at the playground, talking in
/// pairs beside a path, and at most [`ALONE`] at the open place. Their room goes into `taken`.
fn stand_the_others(
    rng: &mut Random,
    park: &ParkLayout,
    grounds: &Grounds,
    adults: usize,
    lots: f64,
    taken: &mut Vec<Rect>,
    stood: &mut Vec<Stood>,
) {
    let Grounds {
        playground,
        runs,
        place,
    } = grounds;
    let parents = if lots > 1.5 { PARENTS } else { 1 };
    for _ in 0..parents {
        if stood.len() < adults {
            stand_beside(rng, park, playground, 1, taken, stood);
        }
    }
    while stood.len() + 2 <= adults && stand_beside(rng, park, runs, 2, taken, stood) {}
    for _ in 0..ALONE {
        if stood.len() < adults {
            stand_beside(rng, park, place, 1, taken, stood);
        }
    }
}

/// Stands `many`, one or two who talk, beside one of `grounds`. Whether there was room.
fn stand_beside(
    rng: &mut Random,
    park: &ParkLayout,
    grounds: &[Rect],
    many: usize,
    taken: &mut Vec<Rect>,
    stood: &mut Vec<Stood>,
) -> bool {
    if grounds.is_empty() {
        return false;
    }
    for _ in 0..TRIES_BESIDE {
        let ground = grounds[rng.randi_range(0, grounds.len() as i64 - 1) as usize];
        let off = rng.randf_range(BESIDE.x(), BESIDE.y());
        let across = rng.randf();
        let along = Vec2::new(across, rng.randf());
        let mut at = ground.position + ground.size * along;
        let mut way = SOUTH;
        match rng.randi_range(0, 3) {
            0 => at = Vec2::new(at.x(), ground.position.y() - off),
            1 => {
                at = Vec2::new(at.x(), ground.end().y() + off);
                way = if along.x() < 0.5 { EAST } else { WEST };
            }
            2 => {
                at = Vec2::new(ground.position.x() - off, at.y());
                way = EAST;
            }
            _ => {
                at = Vec2::new(ground.end().x() + off, at.y());
                way = WEST;
            }
        }
        at = at.round();
        let stands = |at, way| Stood {
            at,
            pose: Pose::Standing,
            way,
        };
        let mut there = [stands(at, way), stands(at, way)];
        if many == 2 {
            there = [
                stands(at, EAST),
                stands(at + Vec2::new(BETWEEN_TWO, 0.0), WEST),
            ];
        }
        let there = &there[..many];
        if there.iter().all(|one| may_stand(park, one.at, taken)) {
            for one in there {
                stood.push(*one);
                taken.push(Rect::standing_on(one.at, ROOM_STANDING));
            }
            return true;
        }
    }
    false
}

/// Whether a grown-up may stand at `at`: on the grass, with their room inside the park and clear of what is `taken`.
fn may_stand(park: &ParkLayout, at: Vec2, taken: &[Rect]) -> bool {
    let room = Rect::standing_on(at, ROOM_STANDING);
    let feet = Rect::at(at - Vec2::new(6.0, 4.0), Vec2::new(12.0, 8.0));
    park.lawn().encloses(room.merge(feet)) && park.is_clear(feet) && !crowds(room, taken)
}

/// The children at `playground`, each at a place of its own but those where the day's animals are (`kept_clear`).
fn at_play(
    rng: &mut Random,
    city_seed: i64,
    first: i64,
    playground: &Playground,
    kept_clear: &[Rect],
) -> Vec<Placed> {
    let children = SANDBOX_CHILDREN + rng.randi_range(0, 1);
    let mut there: Vec<ChildSpot> = Vec::new();
    for spot in playground.children() {
        if (there.len() as i64) < children && !crowds(spot.room(), kept_clear) {
            there.push(spot);
        }
    }
    let swings = playground.at_the_swings();
    if !swings.iter().any(|spot| crowds(spot.room(), kept_clear)) {
        there.extend(swings.iter().cloned());
    }
    let spots: Vec<Vec2> = there.iter().map(ChildSpot::at).collect();
    let dealt = dealt(&spots, &CHILDREN, first);
    there
        .iter()
        .zip(dealt)
        .map(|(spot, who)| {
            let roll = roll_of(city_seed, spot.at());
            let (pose, together) = match spot.play() {
                Play::InTheSand => (Pose::Child, 0),
                Play::Swings => (Pose::ChildSwinging, roll_of(city_seed, swings[0].at())),
                Play::Pushes => (Pose::ChildPushing, roll_of(city_seed, swings[0].at())),
            };
            Placed {
                at: spot.at(),
                coat: coat(rng),
                pose,
                who,
                way: way_named(spot.way()),
                play: PLAYS[(roll / 8).unsigned_abs() as usize % PLAYS.len()],
                roll,
                together,
            }
        })
        .collect()
}

/// Which of `models` each of the people at `spots` is, in the order of `spots`, so that nobody is the double of the one
/// nearest them: of two who look alike somebody else always stands nearer to each.
///
/// Whoever is nearest somebody is dealt before them, and each is dealt the model whose nearest bearer is farthest away,
/// one nobody bears yet before any other. So the nearest one's is the last they would get, and nobody is there twice
/// before everybody is there once. `first` is the model the dealing begins with. Worked out from the places alone.
fn dealt(spots: &[Vec2], models: &[&'static str], first: i64) -> Vec<&'static str> {
    let mut dealt = vec![""; spots.len()];
    let mut number = 0;
    for start in 0..spots.len() {
        // From somebody to whoever is nearest them, and on, until one who is dealt or two who are each other's.
        let mut chain = Vec::new();
        let mut next = Some(start);
        while let Some(somebody) = next {
            if !dealt[somebody].is_empty() || chain.contains(&somebody) {
                break;
            }
            chain.push(somebody);
            next = nearest_to(spots, somebody);
        }
        chain.reverse();
        for somebody in chain {
            let mut best = -1.0;
            let mut who = "";
            for turn in 0..models.len() {
                let model = models[(first as usize + number + turn) % models.len()];
                let mut away = f64::INFINITY;
                for (other, &theirs) in dealt.iter().enumerate() {
                    if theirs == model {
                        away =
                            floats::minf(away, spots[somebody].distance_squared_to(spots[other]));
                    }
                }
                if away > best {
                    best = away;
                    who = model;
                }
            }
            dealt[somebody] = who;
            number += 1;
        }
    }
    dealt
}

/// The one of `spots` nearest the one numbered `somebody`, `None` where there is no other.
fn nearest_to(spots: &[Vec2], somebody: usize) -> Option<usize> {
    let mut nearest: Option<usize> = None;
    for other in 0..spots.len() {
        if other != somebody
            && nearest.is_none_or(|so_far| {
                spots[somebody].distance_squared_to(spots[other])
                    < spots[somebody].distance_squared_to(spots[so_far])
            })
        {
            nearest = Some(other);
        }
    }
    nearest
}

/// Where the dealing of the modelled people begins on `block`, so two parks do not begin with the same one.
fn first_dealt(city_seed: i64, block: Cell) -> i64 {
    hash_text(&format!(
        "park_people_dealt:{city_seed}:{}:{}",
        block.x, block.y
    ))
    .abs()
        % GROWN_UPS.len() as i64
}

/// The number everything of one person's own is drawn from: the run's city and the place they are in.
fn roll_of(city_seed: i64, at: Vec2) -> i64 {
    hash_text(&format!("park_person:{city_seed}:{}", words::vec2(at)))
}

/// One of the crowd's own coats, rolled on `rng`.
fn coat(rng: &mut Random) -> Color {
    palette::COATS[(rng.randi() % palette::COATS.len() as i64) as usize]
}

/// Whether `rect`, with [`ROOM`] round it, overlaps any of `others`.
fn crowds(rect: Rect, others: &[Rect]) -> bool {
    let roomy = rect.grow(ROOM);
    others.iter().any(|other| roomy.intersects(*other))
}

/// The way of `rows::park_seat` that `name` is.
fn way_named(name: &str) -> &'static str {
    [SOUTH, EAST, WEST, NORTH]
        .into_iter()
        .find(|way| *way == name)
        .unwrap_or(SOUTH)
}

#[cfg(test)]
mod tests;
