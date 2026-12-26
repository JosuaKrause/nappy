//! What of stone one public building wears. Replaces `src/city/public_front.gd`.
//!
//! **A value, dealt once**: the same look, roll and size give the same front. It knows nothing of a day: a fire is handed in
//! with each question. Places are measured from the front's foot, as those of a house's front are.

use crate::laid::Laid;
use base::hash::{Hashed, hash_list};
use base::{Cell, CellRect, FrontGrid, OrderedMap, Random, Vec2, floats, whole};
use rows::city_kit::{
    self, BayRelief, Cage, Entrance, Ornament, Part, Relief, RoofEdge, StoneStrip, Surround,
    WindowLook,
};

/// The nine looks of the seven fronts: a portico of columns with a relief over it and nothing more, which is one front under
/// any of the three reliefs; the portico with one of the three carved sets (heads on piers beside the ox's skull, the notched
/// edge with crouched eagles, lions along the ledge); and an entrance that belongs to the window over it, in place of the
/// portico. The porticos come first, which [`one_of`] counts on.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub(crate) enum Look {
    PorticoOx,
    PorticoEagle,
    PorticoLion,
    Ox,
    Eagle,
    Lion,
    Vase,
    Framed,
    Face,
}

pub(crate) const LOOKS: [Look; 9] = [
    Look::PorticoOx,
    Look::PorticoEagle,
    Look::PorticoLion,
    Look::Ox,
    Look::Eagle,
    Look::Lion,
    Look::Vase,
    Look::Framed,
    Look::Face,
];

/// The shares of the rolls: how many of the fronts with an entrance are brick from the ground, and of the rest with three
/// floors have stone on two of them; how many have stones at the corners; how many have stone round the windows over the
/// ground floor; how many of these a balustrade rather than a cornice.
const BRICK_FROM_THE_GROUND: f64 = 0.2;
const TWO_FLOORS_OF_STONE: f64 = 0.2;
const CORNER_STONES: f64 = 0.6;
const HEAVY_WINDOWS: f64 = 0.6;
const BALUSTRADE: f64 = 0.5;
/// Of the same fronts: how many have one big relief, and of the rest a small winged figure and small horns of plenty, where
/// there is room for them.
const A_BIG_RELIEF: f64 = 0.17;
const A_SMALL_FIGURE: f64 = 0.6;
const SMALL_HORNS: f64 = 0.6;
/// The fewest bays of a front with heads on piers, with corner stones or with a big relief: beside the way in's two there is
/// one on each side.
const LEAST_BAYS: i64 = 4;
/// How far under the roof's last row the picture of the notched edge's corner ends.
const CORNER_REACHES: f64 = 24.0;

impl Look {
    /// What is carved over the portico, or the entrance in its place.
    fn carved(self) -> Carved {
        match self {
            Self::PorticoOx | Self::Ox => Carved::Over(Relief::Ox),
            Self::PorticoEagle | Self::Eagle => Carved::Over(Relief::Eagle),
            Self::PorticoLion | Self::Lion => Carved::Over(Relief::Wreaths),
            Self::Vase => Carved::Entrance(Entrance::WithAVase),
            Self::Framed => Carved::Entrance(Entrance::FramingTheWindow),
            Self::Face => Carved::Entrance(Entrance::UnderAFace),
        }
    }

    fn is_a_portico_alone(self) -> bool {
        self <= Self::PorticoLion
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
enum Carved {
    Over(Relief),
    Entrance(Entrance),
}

/// Whether a building of `bays` by `floors` may wear `look`, its roof one that ends at one height all round
/// (`even_roof`), which the notched edge goes round whole.
pub(crate) fn fits(look: Look, bays: i64, floors: i64, even_roof: bool) -> bool {
    match look {
        Look::PorticoOx | Look::PorticoEagle | Look::PorticoLion => true,
        Look::Ox => bays >= LEAST_BAYS,
        Look::Eagle => even_roof,
        Look::Lion => bays > 2,
        Look::Vase | Look::Framed | Look::Face => floors > 1,
    }
}

/// **Which look each building wears**, by its place among `lots`: `choices` has what each may, none for one that is no public
/// building. Each takes one that the fewest in the city are like, by the city's seed and its place, and none like that of a
/// lot it touches while it may wear another. A city has few public buildings, so no two of them are alike until six stand.
pub(crate) fn dealt(lots: &[CellRect], choices: &[Vec<Look>], city_seed: i64) -> Vec<Option<Look>> {
    let mut found: Vec<Option<Look>> = Vec::with_capacity(lots.len());
    for (lot, choices) in lots.iter().zip(choices) {
        let mut fewest = usize::MAX;
        let mut offered = Vec::new();
        for look in choices {
            let mut alike = 0;
            for (there, worn) in lots.iter().zip(&found) {
                if worn.is_some_and(|worn| are_alike(worn, *look)) {
                    alike += if lot.grow(1).intersects(*there) {
                        lots.len()
                    } else {
                        1
                    };
                }
            }
            if alike < fewest {
                fewest = alike;
                offered.clear();
            }
            if alike == fewest {
                offered.push(*look);
            }
        }
        let roll = [
            Hashed::Whole(city_seed),
            Hashed::Cell(lot.position),
            Hashed::Text("look"),
        ];
        found.push((!offered.is_empty()).then(|| one_of(&offered, hash_list(&roll))));
    }
    found
}

/// Whether two looks are the same front to whoever stands before them: with the same carving over the portico, since what else
/// a set has stands on the ledge, over the top of the screen there; or with the same entrance; or both the portico alone.
fn are_alike(one: Look, other: Look) -> bool {
    match (one.carved(), other.carved()) {
        (Carved::Over(relief), Carved::Over(another)) => {
            relief == another || one.is_a_portico_alone() && other.is_a_portico_alone()
        }
        (Carved::Entrance(_), _) | (_, Carved::Entrance(_)) => one == other,
    }
}

/// One of these by `roll`, the portico alone as often as any other front, whichever relief is over it.
fn one_of(offered: &[Look], roll: i64) -> Look {
    let alone = offered.iter().filter(|look| look.is_a_portico_alone());
    let alone = alone.count() as i64;
    let count = offered.len() as i64;
    let fronts = count - (alone - 1).max(0);
    let which = whole::posmod(roll, fronts);
    let line = if which == 0 && alone > 0 {
        whole::posmod(roll / fronts, alone)
    } else {
        which + count - fronts
    };
    offered[line as usize]
}

/// The front of stone of one public building.
#[derive(Clone, Debug)]
pub(crate) struct Stone {
    look: Look,
    grid: FrontGrid,
    width: f64,
    floors: i64,
    /// By bay, whether it is a front's, with the street before it and no alley.
    is_open: Vec<bool>,
    /// The first of the way in's two bays.
    way_in: i64,
    stone_floors: i64,
    corners: bool,
    line: StoneStrip,
    surrounds: OrderedMap<Cell, Surround>,
    big_relief: Option<(Cell, BayRelief)>,
    figure_east_of: Option<Cell>,
    horns_over: Option<Cell>,
}

impl Stone {
    /// The front of a building `width` px wide with `floors` floors, as `look` and the building's own `roll` have it.
    pub(crate) fn new(
        look: Look,
        roll: i64,
        grid: FrontGrid,
        (width, floors): (f64, i64),
        way_in: i64,
        is_open: Vec<bool>,
    ) -> Self {
        let mut stone = Self {
            look,
            grid,
            width,
            floors,
            is_open,
            way_in,
            stone_floors: 0,
            corners: false,
            line: StoneStrip::Cornice,
            surrounds: OrderedMap::new(),
            big_relief: None,
            figure_east_of: None,
            horns_over: None,
        };
        let mut draws = Random::new(hash_list(&[Hashed::Whole(roll), Hashed::Text("stone")]));
        if stone.entrance().is_some() {
            stone.roll_the_stone(&mut draws);
            stone.roll_the_reliefs(&mut draws);
        }
        stone
    }

    fn roll_the_stone(&mut self, draws: &mut Random) {
        let from_the_ground = draws.randf() < BRICK_FROM_THE_GROUND;
        let two = draws.randf() < TWO_FLOORS_OF_STONE;
        let corners = draws.randf() < CORNER_STONES;
        let heavy = draws.randf() < HEAVY_WINDOWS;
        let balustrade = draws.randf() < BALUSTRADE;
        let style = if draws.randf() < 0.5 {
            Surround::Round
        } else {
            Surround::Pointed
        };
        self.stone_floors = if from_the_ground {
            0
        } else if two && self.floors > 2 {
            2
        } else {
            1
        };
        self.corners = corners
            && self.stone_floors > 0
            && self.bays() >= LEAST_BAYS
            && !self.is_open.contains(&false);
        if self.look == Look::Face {
            self.surrounds.insert(self.over_the_way_in(), style);
        }
        // Round the windows of the floor over the stone, or on brick from the ground of the one over the way in.
        let level = self.stone_floors.max(1);
        if heavy {
            for bay in 0..self.bays() {
                if self.is_open_at(bay) && !(level == 1 && self.is_the_way_in(bay)) {
                    self.surrounds.insert(window_at(bay, level), style);
                }
            }
            if balustrade && self.stone_floors > 0 {
                self.line = StoneStrip::Balustrade;
            }
        }
        if self.stone_floors > 1 {
            for bay in 1..self.bays() - 1 {
                if self.is_open_at(bay) && !self.is_the_way_in(bay) {
                    self.surrounds.insert(window_at(bay, 0), Surround::Garland);
                }
            }
        }
    }

    fn roll_the_reliefs(&mut self, draws: &mut Random) {
        let bays = self.bays();
        let big = draws.randf() < A_BIG_RELIEF;
        let figure = draws.randf() < A_SMALL_FIGURE;
        let horns = draws.randf() < SMALL_HORNS;
        let from = draws.randi_range(0, (bays - 1).max(0));
        for bay in (0..bays).map(|step| (from + step) % bays) {
            if !self.is_open_at(bay) || self.is_the_way_in(bay) {
                continue;
            }
            let at = window_at(bay, 1);
            if big {
                let beside_corners =
                    self.corners && self.stone_floors > 1 && (bay == 0 || bay == bays - 1);
                if self.floors > 1
                    && bays >= LEAST_BAYS
                    && !beside_corners
                    && self.big_relief.is_none()
                {
                    let which = if draws.randf() < 0.5 {
                        BayRelief::HornsOfPlenty
                    } else {
                        BayRelief::WingedFigure
                    };
                    self.big_relief = Some((at, which));
                    self.surrounds.erase(&at);
                }
                continue;
            }
            let is_bare = |bay, level| !self.surrounds.has(&window_at(bay, level));
            if horns && self.horns_over.is_none() {
                self.horns_over = (self.stone_floors..self.floors - 1)
                    .find(|level| is_bare(bay, *level) && is_bare(bay, level + 1))
                    .map(|level| window_at(bay, level));
            }
            let is_bare = |bay, level| !self.surrounds.has(&window_at(bay, level));
            if figure
                && self.figure_east_of.is_none()
                && bay + 1 < bays
                && self.is_open_at(bay + 1)
                && !self.is_the_way_in(bay + 1)
            {
                self.figure_east_of = (1..self.floors)
                    .find(|level| is_bare(bay, *level) && is_bare(bay + 1, *level))
                    .map(|level| window_at(bay, level));
            }
        }
    }

    fn bays(&self) -> i64 {
        self.is_open.len() as i64
    }

    fn is_open_at(&self, bay: i64) -> bool {
        self.is_open[bay as usize]
    }

    fn is_the_way_in(&self, bay: i64) -> bool {
        bay == self.way_in || bay == self.way_in + 1
    }

    fn over_the_way_in(&self) -> Cell {
        window_at(self.way_in, 1)
    }

    /// Which entrance its way in is, in place of the portico.
    pub(crate) fn entrance(&self) -> Option<Entrance> {
        match self.look.carved() {
            Carved::Over(_) => None,
            Carved::Entrance(entrance) => Some(entrance),
        }
    }

    /// Whether the notched edge runs along its front and round its roof.
    pub(crate) fn is_notched(&self) -> bool {
        self.look == Look::Eagle
    }

    /// Its way in, as the part laid in its two bays.
    pub(crate) fn way_in(&self, burnt: bool) -> Part {
        self.entrance().map_or_else(
            || city_kit::portico(burnt, self.floors < 2),
            |entrance| city_kit::entrance(entrance, burnt),
        )
    }

    fn is_the_entrances_own(&self, window: Cell) -> bool {
        self.entrance().is_some() && window == self.over_the_way_in()
    }

    /// How far this window stands from its bay's west end: the one that belongs to an entrance stands over the middle of it.
    pub(crate) fn shift_of_a_window(&self, window: Cell) -> Vec2 {
        match self.entrance() {
            Some(entrance) if window == self.over_the_way_in() => {
                city_kit::entrance(entrance, false).window_place()
                    + Vec2::new(0.0, self.grid.floor_height())
            }
            Some(_) | None => Vec2::default(),
        }
    }

    /// Whether the stone leaves this bay and floor its window: not in the way in's two bays on the floor over it, but for the
    /// one window that belongs to an entrance, and not where a big relief stands.
    pub(crate) fn leaves_a_window_at(&self, window: Cell) -> bool {
        if self.big_relief.is_some_and(|(at, _)| at == window) {
            return false;
        }
        window.y > 1
            || !self.is_the_way_in(i64::from(window.x))
            || self.is_the_entrances_own(window)
    }

    /// Whether this window stands in stone, with a surround round it or an entrance under it, and burns so.
    pub(crate) fn is_in_stone(&self, window: Cell) -> bool {
        self.surrounds.has(&window) || self.is_the_entrances_own(window)
    }

    /// Whether this window has to keep to its opening and leave the wall under it: in stone, beside the stones of a corner,
    /// and over the small horns.
    pub(crate) fn keeps_to_its_opening(&self, window: Cell) -> bool {
        self.is_in_stone(window)
            || self.is_beside_corner_stones(window)
            || self
                .horns_over
                .is_some_and(|at| window == at + Cell::new(0, 1))
    }

    /// Whether this window stands beside the stones of a corner, where no boards wider than it fit.
    pub(crate) fn is_beside_corner_stones(&self, window: Cell) -> bool {
        self.corners
            && i64::from(window.y) < self.stone_floors
            && (window.x == 0 || i64::from(window.x) == self.bays() - 1)
    }

    /// The stone round this window.
    pub(crate) fn surround_at(&self, window: Cell, burnt: bool) -> Option<Part> {
        let which = self.surrounds.get(&window)?;
        Some(city_kit::surround(*which, burnt))
    }

    /// How many floors of the wall are smooth stone, from the ground up.
    pub(crate) fn stone_floors(&self) -> i64 {
        self.stone_floors
    }

    /// Where along the front the stone lies, west end and east end: all along it but in a bay at an alley, which is bricks.
    pub(crate) fn stone_stretches(&self) -> Vec<Vec2> {
        let mut found: Vec<Vec2> = Vec::new();
        for bay in (0..self.bays()).filter(|bay| self.is_open_at(*bay)) {
            let west = self.grid.width_of(bay);
            let end = if bay == self.bays() - 1 {
                self.width
            } else {
                self.grid.width_of(bay + 1)
            };
            match found.last_mut() {
                Some(last) if floats::is_equal_approx(last.y(), west) => {
                    *last = Vec2::new(last.x(), end);
                }
                _ => found.push(Vec2::new(west, end)),
            }
        }
        found
    }

    /// What runs where the brick begins over the stone.
    pub(crate) fn line_over_the_stone(&self) -> StoneStrip {
        self.line
    }

    /// Whether the stone has corner stones at both ends, where then no rain pipe runs.
    pub(crate) fn has_corner_stones(&self) -> bool {
        self.corners
    }

    /// What is carved in the wall and lies under the ledge, in the order it is laid.
    pub(crate) fn in_the_wall(&self, burnt: bool) -> Vec<Laid> {
        let mut found = Vec::new();
        if let Carved::Over(relief) = self.look.carved()
            && self.floors > 1
        {
            found.push(self.on(city_kit::over_the_portico(relief, burnt), self.way_in, 1));
        }
        if self.look == Look::Ox {
            for level in 1..self.floors {
                for line in self.beside_the_way_in() {
                    found.push(self.on(city_kit::pier(level == 1, burnt), line, level));
                }
            }
        }
        if let Some((at, which)) = self.big_relief {
            let part = city_kit::bay_relief(which, burnt);
            found.push(self.on(part, i64::from(at.x), i64::from(at.y)));
        }
        if let Some(at) = self.figure_east_of {
            let part = city_kit::small_relief(BayRelief::WingedFigure, burnt);
            found.push(self.on(part, i64::from(at.x) + 1, i64::from(at.y)));
        }
        if let Some(at) = self.horns_over {
            let part = city_kit::small_relief(BayRelief::HornsOfPlenty, burnt);
            let window = city_kit::window(WindowLook::DarkBlind, at.y == 0, Cage::Box);
            let mut horns = self.on(part, i64::from(at.x), i64::from(at.y));
            horns.at += window.horns_place();
            found.push(horns);
        }
        found
    }

    /// What stands on the ledge, laid after it: on a line between two bays, and none over the way in's own middle where the
    /// relief or the portico's gable is right under the ledge.
    pub(crate) fn on_the_ledge(&self, burnt: bool) -> Vec<Laid> {
        let on = |part, line| self.on(part, line, self.floors);
        match self.look {
            Look::Ox => self
                .beside_the_way_in()
                .enumerate()
                .map(|(which, line)| {
                    let head = if which == 0 {
                        Ornament::HeadWithAVisor
                    } else {
                        Ornament::HeadInRibs
                    };
                    on(city_kit::on_the_ledge(head, burnt), line)
                })
                .collect(),
            Look::Eagle => self
                .lines()
                .filter(|line| whole::posmod(line - self.way_in, 2) == 0)
                .map(|line| {
                    let along = self.grid.width_of(line);
                    on(city_kit::gargoyle(along, self.width, burnt), line)
                })
                .collect(),
            Look::Lion => self
                .lines()
                .filter(|line| *line != self.way_in + 1 || self.floors > 2)
                .map(|line| on(city_kit::on_the_ledge(Ornament::Lion, burnt), line))
                .collect(),
            Look::PorticoOx
            | Look::PorticoEagle
            | Look::PorticoLion
            | Look::Vase
            | Look::Framed
            | Look::Face => Vec::new(),
        }
    }

    /// The lines between two whole bays, each by the bay east of it.
    fn lines(&self) -> impl Iterator<Item = i64> {
        1..self.bays()
    }

    /// Those of them at the two sides of the way in.
    fn beside_the_way_in(&self) -> impl Iterator<Item = i64> {
        let way_in = self.way_in;
        self.lines()
            .filter(move |line| *line == way_in || *line == way_in + 2)
    }

    fn on(&self, part: Part, bay: i64, level: i64) -> Laid {
        let at = Vec2::new(
            self.grid.width_of(bay),
            -level as f64 * self.grid.floor_height(),
        );
        Laid::new(part, at, Vec2::new(0.0, self.width))
    }

    /// The notched edge round a roof whose last row ends at `end`, over a wall whose head is at `head`, each a y from the
    /// front's foot: its two sides from the wall's head up to the corners, then the back with a corner at each end.
    pub(crate) fn round_the_roof(&self, head: f64, end: f64, burnt: bool) -> Vec<Laid> {
        let mut found = Vec::new();
        // A piece of the edge is half a bay long each way.
        let piece = city_kit::HALF_BAY;
        let sides_end = end + CORNER_REACHES;
        let east = self.width - piece;
        let whole = Vec2::new(0.0, self.width);
        let edge = |which, x, y| {
            let part = city_kit::round_the_roof(which, burnt);
            Laid::new(part, Vec2::new(x, y), whole)
        };
        let mut at = head;
        while at > sides_end {
            let height = floats::minf(piece, at - sides_end);
            found.push(edge(RoofEdge::West, 0.0, at).no_higher_than(height));
            found.push(edge(RoofEdge::East, east, at).no_higher_than(height));
            at -= piece;
        }
        let mut x = piece;
        while x < east {
            let part = city_kit::round_the_roof(RoofEdge::Back, burnt);
            found.push(Laid::new(part, Vec2::new(x, end), Vec2::new(0.0, east)));
            x += piece;
        }
        found.push(edge(RoofEdge::CornerWest, 0.0, end));
        found.push(edge(RoofEdge::CornerEast, east, end));
        found
    }
}

/// A window by its bay and floor.
pub(crate) fn window_at(bay: i64, level: i64) -> Cell {
    Cell::new(bay as i32, level as i32)
}

#[cfg(test)]
mod tests;
