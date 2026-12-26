//! Replaces `src/events/data/sidewalk_filling.gd`.

use crate::{PlacePerson, event_def, sidewalk_people, site_crew};
use base::{OrderedMap, Vec2};
use std::sync::{Arc, LazyLock};

/// The four sidewalks: above and below the road of a street running across the screen, left and right of one
/// running up.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum Place {
    Upper,
    Lower,
    Left,
    Right,
}

/// The atlas group that holds every picture here and its shadow.
pub const PAGE: &str = "sidewalk_fillings";

const FOLDER: &str = "illustrated/sidewalk-fillings/";

/// **What fills a sidewalk from the houses to the curb, rendered from a model, one row a thing** (`of()`): how
/// long it is along its street, and for each of the four sidewalks a street has (`Place`) the picture it is
/// drawn from there, its long shadow and where the middle of its ground lies on both. The pictures are at 25 px
/// to a metre, beside her (`art/illustrated/sidewalk-fillings/`; `docs/GRAPHICS.md`, "What fills a sidewalk").
///
/// **As wide as its sidewalk, whatever that is** (`half_extents()`): nobody gets past one, so its body leaves
/// no strip at either side (inbox #2736 in amber-marten), and its length alone is written here.
///
/// **A thing need not have a picture for every place** (`stands_at()`): the seal that puts it down knows where
/// it goes. **One with a front has two for each** (`turns()`): the market stall's seller looks along the
/// sidewalk, one way or the other. One that leans on a house, or hangs from its window, says so
/// (`Picture::leans_on_a_front()`, `Picture::hangs_from_a_window()`), and is put down only where there is one:
/// the dumpster on the upper sidewalk has its chute where it is turned to the house, up the screen, and stands
/// there without one where it is turned any other way.
///
/// **Who is there moves** (`Picture::people()`): the restaurant's guests and waiter, the stall's seller and the
/// dug-up sidewalk's workers are pictures of their own laid on the picture of the place without them. The
/// restaurant and the stall stand for themselves elsewhere by a picture with everybody in it (`icon()`).
///
/// Data, with no scene: the pictures are named and never loaded.
#[derive(Clone, Debug)]
pub struct SidewalkFilling {
    look: event_def::Look,
    /// How long its ground is along a street running across and along one running up, in px as seen.
    long_across: f64,
    long_up: f64,
    pictures: OrderedMap<Place, Picture>,
    /// Its pictures turned to the right or down the screen, on the places where that shows another one than
    /// `_pictures` has for the left and up: all of them for a thing with a front, the upper sidewalk's for the
    /// dumpster; empty for every other.
    pictures_turned: OrderedMap<Place, Picture>,
    /// The picture that stands for it where nobody could move, or empty for the one of the upper sidewalk.
    /// Starts as `""`.
    whole: String,
    /// How far what is drawn of it stands from the middle of its ground, in px: to either side on a street
    /// running across, and toward the top and the bottom of the screen on one running up. Starts as `0.0`.
    drawn_across: f64,
    /// Starts as `Vec2::ZERO`.
    drawn_up: Vec2,
    /// Whether nothing of it ever passes its house's corner (`keeping_to_its_house()`). Starts as `false`.
    keeps_to_its_house: bool,
}

impl SidewalkFilling {
    /// Where a caller has none of its own: `turned` is `{}`, `whole` is `""`.
    pub fn new(
        look_of_it: event_def::Look,
        long_across: f64,
        long_up: f64,
        pictures: &OrderedMap<Place, Picture>,
        turned: &OrderedMap<Place, Picture>,
        whole: &'static str,
    ) -> Self {
        Self {
            look: look_of_it,
            long_across,
            long_up,
            pictures: pictures.clone(),
            pictures_turned: turned.clone(),
            whole: if whole.is_empty() {
                String::new()
            } else {
                format!("{FOLDER}{whole}")
            },
            drawn_across: 0.0,
            drawn_up: Vec2::ZERO,
            keeps_to_its_house: false,
        }
    }

    /// The same, its pictures standing `across` px to either side of the middle of its ground on a street
    /// running across, and `up` px toward the top of the screen and `down` px toward the bottom on one running
    /// up: the solid pixels of the widest and the tallest picture it has, rounded to the px (the soft edge of a
    /// picture, half opaque or less, is not counted).
    pub fn drawn_to(self, across: f64, up: f64, down: f64) -> Self {
        Self {
            drawn_across: across,
            drawn_up: Vec2::new(up, down),
            ..self
        }
    }

    /// The same, of a thing nothing of which passes its house's corner into the crossing street
    /// (`keeps_to_its_house()`).
    pub fn keeping_to_its_house(self) -> Self {
        Self {
            keeps_to_its_house: true,
            ..self
        }
    }

    /// The row named `thing`.
    pub fn of(thing: &str) -> &'static Self {
        EVERY
            .iter()
            .find(|(name, _)| *name == thing)
            .map(|(_, row)| row)
            .expect("a filling is asked for by a name of the table")
    }

    /// The row the game draws `look_of_it` from, or `None` for a look that is drawn another way.
    pub fn drawn_as(look_of_it: event_def::Look) -> Option<&'static Self> {
        EVERY
            .iter()
            .map(|(_, row)| row)
            .find(|row| row.look == look_of_it)
    }

    /// Half its ground as seen, along its street by across it, on a sidewalk `sidewalk_px` wide of a street
    /// running up the screen where `runs_up`.
    pub fn half_extents(&self, runs_up: bool, sidewalk_px: f64) -> Vec2 {
        let long = if runs_up {
            self.long_up
        } else {
            self.long_across
        };
        Vec2::new(long, sidewalk_px) * 0.5
    }

    /// Whether a place where it would pass its house's corner is refused it: every one but the market stall,
    /// which only keeps off the corner itself.
    pub fn keeps_to_its_house(&self) -> bool {
        self.keeps_to_its_house
    }

    /// **How far from the middle of its ground it reaches toward each end of its street**, on its ground or in
    /// what is drawn of it, whichever is further, in px: `x` toward the low end (the left on a street running
    /// across, the top of the screen on one running up), `y` toward the high end. On a street running up what
    /// stands high is drawn up the screen past its own ground, so it reaches further toward that end than
    /// toward the other.
    pub fn reach_along_its_street(&self, runs_up: bool) -> Vec2 {
        let half = if runs_up {
            self.long_up
        } else {
            self.long_across
        } * 0.5;
        let drawn = if runs_up {
            self.drawn_up
        } else {
            Vec2::new(self.drawn_across, self.drawn_across)
        };
        Vec2::new(
            base::floats::maxf(half, drawn.x()),
            base::floats::maxf(half, drawn.y()),
        )
    }

    /// Whether it has a picture for `place`.
    pub fn stands_at(&self, place: Place) -> bool {
        self.pictures.has(&place)
    }

    /// Its picture on `place`, turned `toward`, and on a place it has none for the one of the upper sidewalk,
    /// which faces her.
    ///
    /// Where a caller has none of its own: `toward` is `Vec2::LEFT`.
    pub fn at(&self, place: Place, toward: Vec2) -> Picture {
        if toward.x() + toward.y() > 0.0
            && let Some(turned) = self.pictures_turned.get(&place)
        {
            return turned.clone();
        }
        self.pictures
            .get(&place)
            .unwrap_or_else(|| self.upper())
            .clone()
    }

    /// Whether it has a front, which looks along its street one way or the other.
    pub fn turns(&self) -> bool {
        self.pictures_turned.len() == self.pictures.len()
    }

    /// The picture that stands for it at any size, in a badge or a thought.
    pub fn icon(&self) -> String {
        if self.whole.is_empty() {
            self.upper().picture()
        } else {
            self.whole.clone()
        }
    }

    /// Everybody who is there on any of its places.
    pub fn people(&self) -> Vec<PlacePerson> {
        // The old list leaves out a person it already holds, which is the same object: a picture that stands on
        // two places shares its people, and two pictures made alike do not.
        let mut counted: Vec<&Arc<[PlacePerson]>> = Vec::new();
        for picture in self.pictures.values().chain(self.pictures_turned.values()) {
            if !counted
                .iter()
                .any(|held| Arc::ptr_eq(held, &picture.people))
            {
                counted.push(&picture.people);
            }
        }
        counted
            .iter()
            .flat_map(|list| list.iter().cloned())
            .collect()
    }

    /// Its picture on the upper sidewalk, which every row has.
    fn upper(&self) -> &Picture {
        self.pictures
            .get(&Place::Upper)
            .expect("every filling has a picture for the upper sidewalk")
    }

    /// Every picture it is drawn from and the one that stands for it, shadows and people apart.
    pub fn pictures(&self) -> Vec<String> {
        let mut found = vec![self.icon()];
        for picture in self.pictures.values().chain(self.pictures_turned.values()) {
            let named = picture.picture();
            if !found.contains(&named) {
                found.push(named);
            }
        }
        found
    }
}

/// The table, made at its first ask and lent from then on.
static EVERY: LazyLock<Vec<(&'static str, SidewalkFilling)>> = LazyLock::new(every);

/// Every row by its name, in the order the old table holds them, which is the order `drawn_as()` asks them in.
fn every() -> Vec<(&'static str, SidewalkFilling)> {
    let dumpster_across = Picture::new(
        "dumpster_across",
        Vec2::new(80.0, 53.0),
        Vec2::new(83.0, 36.0),
    );
    let dumpster_up = Picture::new("dumpster_up", Vec2::new(43.0, 82.0), Vec2::new(57.0, 55.0));
    let scaffolding_up = Picture::new(
        "scaffolding_up",
        Vec2::new(44.0, 152.0),
        Vec2::new(103.0, 50.0),
    )
    .against_a_house();
    let dug_up_across = Picture::new(
        "dug_up_across",
        Vec2::new(71.0, 63.0),
        Vec2::new(83.0, 38.0),
    )
    .with_at_times(&site_crew::at(false));
    let dug_up_up = Picture::new("dug_up_up", Vec2::new(44.0, 79.0), Vec2::new(55.0, 54.0))
        .with_at_times(&site_crew::at(true));
    let stall = |named, on_the_picture: f64, above: f64, on_the_shadow: f64, way| {
        Picture::new(
            named,
            Vec2::new(on_the_picture, above),
            Vec2::new(on_the_shadow, above),
        )
        .with(&sidewalk_people::behind_the_stall(way))
    };
    let stall_west = stall("stall_west", 59.0, 83.0, 107.0, "west");
    let stall_east = stall("stall_east", 59.0, 83.0, 107.0, "east");
    let stall_north = stall("stall_north", 45.0, 69.0, 93.0, "north");
    let stall_south = stall("stall_south", 45.0, 69.0, 93.0, "south");

    let restaurant = SidewalkFilling::new(
        event_def::Look::Cafe,
        158.0,
        88.7,
        &places(&[
            (
                Place::Upper,
                Picture::new(
                    "restaurant_upper",
                    Vec2::new(85.0, 77.0),
                    Vec2::new(133.0, 77.0),
                )
                .with(&sidewalk_people::at_the_tables_across()),
            ),
            (
                Place::Lower,
                Picture::new(
                    "restaurant_lower",
                    Vec2::new(85.0, 77.0),
                    Vec2::new(133.0, 77.0),
                )
                .with(&sidewalk_people::at_the_tables_across()),
            ),
            (
                Place::Left,
                Picture::new(
                    "restaurant_left",
                    Vec2::new(45.0, 82.0),
                    Vec2::new(93.0, 82.0),
                )
                .with(&sidewalk_people::at_the_tables_on_the_left()),
            ),
            (
                Place::Right,
                Picture::new(
                    "restaurant_right",
                    Vec2::new(45.0, 82.0),
                    Vec2::new(93.0, 82.0),
                )
                .with(&sidewalk_people::at_the_tables_on_the_right()),
            ),
        ]),
        &OrderedMap::new(),
        "restaurant_whole",
    )
    .drawn_to(80.0, 65.0, 44.0)
    .keeping_to_its_house();

    let dumpster = SidewalkFilling::new(
        event_def::Look::Skip,
        154.4,
        106.0,
        &places(&[
            (
                Place::Upper,
                Picture::new(
                    "dumpster_below_a_window",
                    Vec2::new(80.0, 138.0),
                    Vec2::new(83.0, 36.0),
                )
                .below_a_window(),
            ),
            (Place::Lower, dumpster_across.clone()),
            (Place::Left, dumpster_up.clone()),
            (Place::Right, dumpster_up),
        ]),
        &places(&[(Place::Upper, dumpster_across)]),
        "",
    )
    .drawn_to(78.0, 80.0, 53.0)
    .keeping_to_its_house();

    let scaffolding = SidewalkFilling::new(
        event_def::Look::Scaffolding,
        103.4,
        96.0,
        &places(&[
            (
                Place::Upper,
                Picture::new(
                    "scaffolding_upper",
                    Vec2::new(54.0, 185.0),
                    Vec2::new(148.0, 39.0),
                )
                .against_a_house(),
            ),
            (Place::Left, scaffolding_up.clone()),
            (Place::Right, scaffolding_up),
        ]),
        &OrderedMap::new(),
        "",
    )
    .drawn_to(52.0, 150.0, 48.0)
    .keeping_to_its_house();

    let dug_up_sidewalk = SidewalkFilling::new(
        event_def::Look::Roadworks,
        137.2,
        104.6,
        &places(&[
            (Place::Upper, dug_up_across.clone()),
            (Place::Lower, dug_up_across),
            (Place::Left, dug_up_up.clone()),
            (Place::Right, dug_up_up),
        ]),
        &OrderedMap::new(),
        "",
    )
    .drawn_to(69.0, 77.0, 52.0)
    .keeping_to_its_house();

    let market_stall = SidewalkFilling::new(
        event_def::Look::Stall,
        106.0,
        34.1,
        &places(&[
            (Place::Upper, stall_west.clone()),
            (Place::Lower, stall_west),
            (Place::Left, stall_north.clone()),
            (Place::Right, stall_north),
        ]),
        &places(&[
            (Place::Upper, stall_east.clone()),
            (Place::Lower, stall_east),
            (Place::Left, stall_south.clone()),
            (Place::Right, stall_south),
        ]),
        "stall_whole",
    )
    .drawn_to(55.0, 62.0, 17.0);

    vec![
        ("restaurant", restaurant),
        ("dumpster", dumpster),
        ("scaffolding", scaffolding),
        ("dug_up_sidewalk", dug_up_sidewalk),
        ("market_stall", market_stall),
    ]
}

fn places(held: &[(Place, Picture)]) -> OrderedMap<Place, Picture> {
    let mut map = OrderedMap::new();
    for (place, picture) in held {
        map.insert(*place, picture.clone());
    }
    map
}

/// Its picture on one sidewalk, with the point of each canvas that lies on the middle of its ground. A copy
/// shares the table's name and people.
#[derive(Clone, Debug)]
pub struct Picture {
    named: Arc<str>,
    middle: Vec2,
    middle_of_the_shadow: Vec2,
    /// Starts as `false`.
    leans: bool,
    /// Starts as `false`.
    hangs: bool,
    people: Arc<[PlacePerson]>,
    /// Starts as `false`.
    is_left_alone_at_times: bool,
}

impl Picture {
    pub fn new(named: &'static str, on_the_picture: Vec2, on_the_shadow: Vec2) -> Self {
        Self {
            named: format!("{FOLDER}{named}").into(),
            middle: on_the_picture,
            middle_of_the_shadow: on_the_shadow,
            leans: false,
            hangs: false,
            people: Arc::from([]),
            is_left_alone_at_times: false,
        }
    }

    /// The same picture of a thing that stands against a house.
    pub fn against_a_house(self) -> Self {
        Self {
            leans: true,
            ..self
        }
    }

    /// The same picture of a thing that hangs from a window over its middle.
    pub fn below_a_window(self) -> Self {
        Self {
            hangs: true,
            ..self.against_a_house()
        }
    }

    /// The same picture with those people on it, in the order they are drawn.
    pub fn with(self, people: &[PlacePerson]) -> Self {
        Self {
            people: Arc::from(people),
            ..self
        }
    }

    /// The same with nobody there at half of the places it stands at.
    pub fn with_at_times(self, people: &[PlacePerson]) -> Self {
        Self {
            is_left_alone_at_times: true,
            ..self.with(people)
        }
    }

    /// Who is there, in the order they are drawn: nobody for most things.
    pub fn people(&self) -> &[PlacePerson] {
        &self.people
    }

    /// Whether they are there at half of the places alone.
    pub fn is_left_alone_at_times(&self) -> bool {
        self.is_left_alone_at_times
    }

    /// Whether it makes sense only with a house at its back, all along it.
    pub fn leans_on_a_front(&self) -> bool {
        self.leans
    }

    /// Whether its middle has to be a window's.
    pub fn hangs_from_a_window(&self) -> bool {
        self.hangs
    }

    pub fn picture(&self) -> String {
        self.named.to_string()
    }

    pub fn shadow(&self) -> String {
        format!("{}_shadow", self.named)
    }

    /// The point of its canvas, from the top left, that lies on the middle of its ground.
    pub fn middle(&self) -> Vec2 {
        self.middle
    }

    /// The same point of its shadow's canvas.
    pub fn middle_of_the_shadow(&self) -> Vec2 {
        self.middle_of_the_shadow
    }
}

#[cfg(test)]
mod tests;
