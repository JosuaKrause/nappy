//! Who is in a park: who sits, swings, plays and stands there, by the day and the clock, and how they look.
//!
//! **Silent scenery, which is what keeps a park the quiet place it is**: a person here has no body, no field, no noise and
//! is no one of the crowd. The parks' trees and things are `street-things`'.
//!
//! **The order of a day** is the root's: [`ParkPeople::dress`] once the day's plan is made and its ground repainted
//! (before that `Today` still has yesterday's fence, and nothing would tell), before the first frame. Then
//! [`ParkPeople::step`] in each frame the park moves in, which is behind the title and the shot of her door too, where
//! the day's clock stands, and not while the walk is paused; and the two looks (`paint::Look<()>` for those at rest and
//! what they left, `paint::Look<ParkPersonSeen>` for a child walking out). `street-things` is told
//! `ports::ParkFolk::seats_taken` once the people are dressed.
//!
//! **One time for all of them**, the seconds since they were placed: each has a clock of their own that is told it, and is
//! run on to it only while they are in view, since the same time gives the same person however late it is asked.
//!
//! Replaces `src/city/park_figure.gd` and the parts of `src/city/city.gd` that put the park's people up.

mod clock;
mod look;
mod placed;
mod swing;

pub use placed::{CHILDREN, GROWN_UPS, Placed, placed};

use base::{BlockPurpose, Cell, CellRect, Rect, Vec2};
use clock::Clock;
use facts::{CityMap, CityNow, CityState, Playground};
use look::{FigureLook, Finder, Now, OnFoot, REACH_FROM, REACH_SIZE, Walking};
use paint::{DrawList, Look, Pictures};
use ports::{ParkFolk, ParkPersonSeen};
use rows::park_person_clock::Pose;

/// The name of the swings among what stands in a park (`rows::park_things`).
const SWINGS: &str = "swing";

/// One of a park's people.
#[derive(Clone, Debug)]
struct Figure {
    placed: Placed,
    /// The tile of the map's grid they are on.
    tile: Cell,
    look: FigureLook,
    clock: Clock,
    /// Whether they have got up and gone.
    has_left: bool,
}

/// The people of every park of today, in the order they were placed; a person's number is their place in it.
#[derive(Clone, Debug)]
pub struct ParkPeople {
    figures: Vec<Figure>,
    /// Seconds since they were placed.
    now: f64,
    on_foot: OnFoot,
    /// The pictures asked for that the table does not have, each once.
    missing: Vec<String>,
}

impl ParkPeople {
    /// Nobody yet.
    pub fn new(pictures: &dyn Pictures) -> Self {
        let mut missing = Vec::new();
        let on_foot = OnFoot::new(&mut Finder {
            pictures,
            missing: &mut missing,
        });
        Self {
            figures: Vec::new(),
            now: 0.0,
            on_foot,
            missing,
        }
    }

    /// **The park's people stood in every park the day leaves open**: every park of today on its benches and beside its
    /// paths, unless it is the park this run fences, whose fence is the whole of what it shows, or calm ground today's
    /// dawn spoils (`spoiled`), whose things standing in it are what the park is busy with today. Every figure's picture
    /// keeps clear of `kept_clear`, what the dawn stood in the parks before them (the squirrels' group), so a person and
    /// an animal never share ground. Asked once the day's plan is made, before the first frame; yesterday's are taken
    /// down first, so asking again for the same day stands the same people. Replaces `City.people_the_parks()`.
    pub fn dress(
        &mut self,
        city: CityNow<'_>,
        state: &CityState,
        spoiled: &[CellRect],
        kept_clear: &[Rect],
        pictures: &dyn Pictures,
    ) {
        self.take_down();
        let map = city.map;
        if map.has_stretch() {
            return;
        }
        for block in map.blocks_with_plans() {
            let Some(layout) = map.layout_of(block) else {
                continue;
            };
            let open = layout.open_ground();
            if state.purpose_of(map.plans_by_block(), block) != BlockPurpose::Park
                || city.today.fenced_park_block() == Some(block)
                || spoiled.iter().any(|ground| ground.intersects(open))
            {
                continue;
            }
            let seats = seats_of(map, block);
            self.stand(
                map,
                &placed(map, block, layout, kept_clear),
                &seats,
                pictures,
            );
        }
    }

    /// Stands `people` of one park, whose benches and swing have their `seats` at these places.
    fn stand(&mut self, map: &CityMap, people: &[Placed], seats: &[Vec2], pictures: &dyn Pictures) {
        let mut somebody_swings = false;
        for &placed in people {
            let sits = matches!(placed.pose, Pose::Sitting | Pose::ChildSwinging);
            let pushes = placed.pose == Pose::ChildPushing;
            // A scene's edge may leave out the seat and not who is placed there, and nobody pushes an empty swing.
            if !shows(map, placed.at)
                || sits && !seats.contains(&placed.at)
                || pushes && !somebody_swings
            {
                continue;
            }
            somebody_swings |= placed.pose == Pose::ChildSwinging;
            self.add(placed, map.grid().tile_at(placed.at), pictures);
        }
    }

    fn add(&mut self, placed: Placed, tile: Cell, pictures: &dyn Pictures) {
        let mut finder = Finder {
            pictures,
            missing: &mut self.missing,
        };
        self.figures.push(Figure {
            placed,
            tile,
            look: FigureLook::new(
                placed.pose,
                placed.who,
                placed.way,
                placed.play,
                &mut finder,
            ),
            clock: Clock::new(placed.pose, placed.roll, placed.play, placed.together),
            has_left: false,
        });
    }

    /// Nobody is in any park.
    pub fn take_down(&mut self) {
        self.figures.clear();
        self.now = 0.0;
    }

    /// `delta` seconds pass. Whoever is in `view`, the ground the camera shows grown by the drawn view's margin (`None`
    /// where there is no screen, which shows everything), is run on to now; who is out of it keeps their time and is
    /// asked nothing.
    pub fn step(&mut self, delta: f64, view: Option<Rect>) {
        self.now += delta;
        for figure in &mut self.figures {
            if self.now < figure.clock.next_change()
                || view.is_some_and(|view| !view.intersects(reach(figure.placed.at)))
            {
                continue;
            }
            figure.clock.run_to(self.now);
        }
    }

    /// Where each of them is who has not got up and gone, in their order. For whoever counts them.
    pub fn places(&self) -> impl Iterator<Item = Vec2> {
        let there = self.figures.iter().filter(|figure| !figure.has_left);
        there.map(|figure| figure.placed.at)
    }

    /// The names of pictures that were asked for and are not in the table: the root logs them.
    pub fn missing_pictures(&self) -> &[String] {
        &self.missing
    }

    fn here(&self, person: u32) -> Option<&Figure> {
        self.figures
            .get(person as usize)
            .filter(|figure| !figure.has_left)
    }
}

impl ParkFolk for ParkPeople {
    fn people_on(&self, ground: CellRect) -> Vec<(u32, Vec2)> {
        (0..)
            .zip(&self.figures)
            .filter(|(_, figure)| !figure.has_left && ground.has_cell(figure.tile))
            .map(|(person, figure)| (person, figure.placed.at))
            .collect()
    }

    fn seats_taken(&self) -> Vec<Vec2> {
        self.figures
            .iter()
            .filter(|figure| matches!(figure.placed.pose, Pose::Sitting | Pose::ChildSwinging))
            .map(|figure| figure.placed.at)
            .collect()
    }

    fn gets_up_in(&self, person: u32, after: f64) -> f64 {
        self.here(person).map_or(after, |figure| {
            figure.clock.gets_up_at(self.now + after) - self.now
        })
    }

    fn take(&mut self, person: u32) -> Option<ParkPersonSeen> {
        self.here(person)?;
        let now = self.now;
        let figure = &mut self.figures[person as usize];
        figure.has_left = true;
        figure.clock.run_to(now);
        let doing = figure.clock.pose();
        figure.clock.get_up();
        let placed = figure.placed;
        Some(ParkPersonSeen {
            place_before: placed.at,
            place: placed.at,
            // However they sat or knelt, the walk begins turned south.
            facing: Vec2::DOWN,
            figure: placed.who,
            is_a_child: CHILDREN.contains(&placed.who),
            coat: placed.coat,
            doing,
            clock: 0.0,
        })
    }
}

/// Everybody at rest, and what those who left have left behind.
impl Look<()> for ParkPeople {
    fn draw(&self, (): &(), _between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        for figure in &self.figures {
            if !list.shows(reach(figure.placed.at)) {
                continue;
            }
            let seen = Now {
                place: figure.placed.at,
                coat: figure.placed.coat,
                pose: figure.clock.pose(),
                look: figure.clock.look(),
                breathes_in: figure.clock.breathes_in(),
                has_left: figure.has_left,
            };
            figure.look.draw(&seen, pictures, list);
        }
    }
}

/// A child of a park walking out of it, between the two places it is given, as far into the step as the picture is: its
/// step is taken from `doing` and `clock` as they stand. A grown-up who walks is one of the crowd's figures and nothing
/// is written here.
impl Look<ParkPersonSeen> for ParkPeople {
    fn draw(
        &self,
        seen: &ParkPersonSeen,
        between: f64,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        if !seen.is_a_child {
            return;
        }
        let at = seen.place_before.lerp(seen.place, between);
        if !list.shows(reach(at)) {
            return;
        }
        let walked = (seen.doing == "walks").then_some(seen.clock);
        let child = Walking {
            who: seen.figure,
            place: at,
            facing: seen.facing,
            walked,
            coat: seen.coat,
        };
        self.on_foot.draw(child, pictures, list);
    }
}

/// Everything the pictures of somebody at `place` cover.
fn reach(place: Vec2) -> Rect {
    Rect::at(place + REACH_FROM, REACH_SIZE)
}

/// The places somebody can sit at in the park on `block`: each bench, and the western seat of its swings, where the
/// scene shows them.
fn seats_of(map: &CityMap, block: Cell) -> Vec<Vec2> {
    let Some(furniture) = map.park_furniture(block) else {
        return Vec::new();
    };
    let benches = furniture
        .benches()
        .iter()
        .map(facts::ParkStanding::at)
        .filter(|at| shows(map, *at));
    let swings = furniture
        .others()
        .into_iter()
        .filter(|standing| standing.thing() == SWINGS && shows(map, standing.at()))
        .map(|standing| Playground::seat_at(standing.at()));
    benches.chain(swings).collect()
}

/// Whether what stands at `at` is shown at all: everywhere in a city, only in the window of an authored scene. Replaces
/// `City._recipe_contains()`; a stretch has no park people.
fn shows(map: &CityMap, at: Vec2) -> bool {
    map.scene()
        .filter(|scene| scene.has_exterior && map.shows_a_part())
        .is_none_or(|scene| scene.window.has_cell(map.grid().tile_at(at)))
}

#[cfg(test)]
mod old_game;
#[cfg(test)]
mod tests;
