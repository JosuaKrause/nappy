//! The free ground round each junction box a route crosses, and the one flood over it that two rules ask.
//!
//! Replaces `src/events/model/street_rules/route_line_ground.gd`.
//!
//! **Her line** is followed from a box onto the sidewalks she walks to it and from it: rows that each leave a free tile at
//! the box and a free row along the sidewalk, and between them leave the two unjoined, take it. **A way across** is a tile
//! against the buildings across the street from one sidewalk of a route's street, free and joined to her line. The street
//! her door opens onto is the first stretch of every route, though no route names it, so its two boxes are here as well and
//! both its sidewalks are walked.

use crate::bands::is_a_carriageway_tile;
use crate::reads::{Among, Read};
use crate::rules::is_ground_off_the_street;
use crate::window::{NEIGHBOR_STEPS, Window};
use base::{Cell, CellRect, OrderedMap, OrderedSet, Rect, RectBuckets, StreetId};
use facts::{CityNow, Corridor, EventPlan, Segment, WorldMap};
use std::rc::Rc;

/// How many tiles of a route street's far sidewalk, counted from the box, a way across may be joined over.
const WAY_ACROSS_FAR_TILES: i32 = 2;

/// The most answers kept at once.
const MOST_ANSWERS: usize = 4096;

/// How far along a street nothing lies, and the bound that leaves a sidewalk whole.
const NOWHERE_ALONG: i32 = -(1 << 30);
const NO_LIMIT: i32 = 1 << 30;

/// One route street meeting a box: the open tiles of what she walks along it and of the other sidewalk, each with those of
/// its outermost open column away from the box.
struct Arm {
    street: Segment,
    walked: Stretch,
    across: Stretch,
}

#[derive(Default)]
struct Stretch {
    tiles: Vec<Cell>,
    end: Vec<Cell>,
}

/// One sidewalk of a route street carried straight on through the box.
struct Line {
    horizontal: bool,
    at: i32,
    /// The tiles against the buildings across the street: a way across, where one is free and joined.
    far: Vec<Cell>,
    /// The first tiles of the far sidewalks, ground the flood goes on over once her line is found.
    extra: Vec<Cell>,
}

/// A route's junction box and what is joined through it.
struct Piece {
    open: Vec<Cell>,
    arms: Vec<Arm>,
    /// What a route runs along off the street beside the box or a walked sidewalk, each opening by itself.
    mouths: Vec<Vec<Cell>>,
    lines: Vec<Line>,
    extent: CellRect,
    ground: Rect,
}

/// What the plans of one list stand for at one piece.
struct Standing {
    plans: Vec<Rc<Read>>,
    /// Which tiles they deny, asked once each: [`DENIED`] or [`FREE`].
    asked: Window,
    /// Which lines have a way across among them alone, a bit a line; none inside where her line does not survive.
    ways: Option<Option<u64>>,
}

const FREE: u8 = 1;
const DENIED: u8 = 2;

/// The question a flood answered: the piece, the candidate's row, and its numbers with those of the plans round it.
type AnswerKey = (usize, &'static str, Vec<u64>);

/// The ground of one day's routes. An answer of the flood is which lines have a way across, a bit a line, or none where her
/// line does not survive.
pub(crate) struct LineGround {
    corridor: Option<Rc<Corridor>>,
    pieces: Option<(Vec<Piece>, RectBuckets)>,
    answers: OrderedMap<AnswerKey, Option<u64>>,
    list: u64,
    standing: OrderedMap<usize, Standing>,
}

impl LineGround {
    pub(crate) fn new(corridor: Option<Rc<Corridor>>) -> Self {
        Self {
            corridor,
            pieces: None,
            answers: OrderedMap::new(),
            list: 0,
            standing: OrderedMap::new(),
        }
    }

    /// Works the pieces out, if nobody has yet.
    fn find_the_pieces(&mut self, city: CityNow<'_>) {
        if self.pieces.is_none() {
            let pieces = self
                .corridor
                .as_deref()
                .map_or_else(Vec::new, |corridor| pieces_of(city, corridor));
            let grounds: Vec<Rect> = pieces.iter().map(|piece| piece.ground).collect();
            self.pieces = Some((pieces, RectBuckets::new(&grounds)));
        }
    }

    /// The pieces the candidate's line reach touches, by index, lowest first; none for one that counts against no line.
    pub(crate) fn pieces_touched_by(&mut self, city: CityNow<'_>, candidate: &Read) -> Vec<usize> {
        self.find_the_pieces(city);
        let Some((pieces, cells)) = &self.pieces else {
            return Vec::new();
        };
        candidate
            .pieces
            .get_or_init(|| pieces_near(pieces, cells, &candidate.plan))
            .clone()
    }

    /// Whether her line still runs through the piece with `candidate` standing among the others.
    pub(crate) fn keeps_her_line(
        &mut self,
        city: CityNow<'_>,
        piece: usize,
        candidate: &Read,
        among: &Among,
    ) -> bool {
        self.answer(city, piece, candidate, among).is_some()
    }

    /// Whether every line through the piece that has a way across among the others keeps one with `candidate` standing too. A
    /// line the city itself leaves none refuses nothing, nor does one that her own line does not survive on.
    pub(crate) fn keeps_the_ways_across(
        &mut self,
        city: CityNow<'_>,
        piece: usize,
        candidate: &Read,
        among: &Among,
    ) -> bool {
        let Some(after) = self.answer(city, piece, candidate, among) else {
            return true;
        };
        let Some((pieces, _)) = &self.pieces else {
            return true;
        };
        let all = (1 << pieces[piece].lines.len()) - 1;
        if after == all {
            return true;
        }
        let Some(standing) = self.standing.get_mut(&piece) else {
            return true;
        };
        let before = match standing.ways {
            Some(ways) => ways,
            None => {
                let ways = flood(city, &pieces[piece], None, standing);
                standing.ways = Some(ways);
                ways
            }
        };
        before.is_none_or(|before| before & !after == 0)
    }

    fn answer(
        &mut self,
        city: CityNow<'_>,
        index: usize,
        candidate: &Read,
        among: &Among,
    ) -> Option<u64> {
        self.find_the_pieces(city);
        let (pieces, cells) = self.pieces.as_ref()?;
        let piece = &pieces[index];
        if self.list != among.list {
            self.list = among.list;
            self.standing.clear();
        }
        let standing = self.standing.get_or_insert_with(index, || {
            let reaches = |read: &&Rc<Read>| {
                read.pieces
                    .get_or_init(|| pieces_near(pieces, cells, &read.plan))
                    .contains(&index)
            };
            Standing {
                plans: among.reads.iter().filter(reaches).cloned().collect(),
                asked: Window::over(piece.extent),
                ways: None,
            }
        });
        let key = key_of(index, &candidate.plan, &standing.plans);
        if let Some(kept) = self.answers.get(&key) {
            return *kept;
        }
        let answer = flood(city, piece, Some(&candidate.plan), standing);
        if self.answers.len() >= MOST_ANSWERS {
            self.answers.clear();
        }
        self.answers.insert(key, answer);
        answer
    }
}

/// Everything the flood's answer follows from.
fn key_of(index: usize, plan: &EventPlan, others: &[Rc<Read>]) -> AnswerKey {
    let place = |at: base::Vec2| (u64::from(at.x.to_bits()) << 32) | u64::from(at.y.to_bits());
    let mut numbers = vec![
        plan.line_reach().to_bits(),
        u64::from(plan.walks_a_beat()),
        place(plan.body_at()),
        place(plan.placed_at()),
        place(plan.faces()),
        plan.walks().len() as u64,
    ];
    numbers.extend(plan.walks().iter().map(|at| place(*at)));
    numbers.extend(others.iter().map(|read| read.number));
    (index, plan.row().id(), numbers)
}

fn pieces_near(pieces: &[Piece], cells: &RectBuckets, plan: &EventPlan) -> Vec<usize> {
    if !plan.counts_against_the_line() {
        return Vec::new();
    }
    let reach = plan.line_reach();
    let mut found = cells.near(plan.reach_box(reach));
    found.retain(|index| plan.reach_touches(pieces[*index].ground, reach));
    found
}

fn is_free(
    city: CityNow<'_>,
    tile: Cell,
    candidate: Option<&EventPlan>,
    others: &mut Standing,
) -> bool {
    let at = city.tile_to_world(tile);
    if !others.plans.is_empty() {
        if others.asked.mark(tile) == 0 {
            let denies = |read: &Rc<Read>| read.plan.denies(at, read.plan.line_reach());
            let is_denied = others.plans.iter().any(denies);
            others
                .asked
                .put(tile, if is_denied { DENIED } else { FREE });
        }
        if others.asked.mark(tile) == DENIED {
            return false;
        }
    }
    candidate.is_none_or(|plan| !plan.denies(at, plan.line_reach()))
}

/// The flood of one piece, `candidate` standing among `others`.
///
/// One piece of free ground, joined four ways, has to hold a tile of the box, of the far end of every street meeting it and
/// of every opening off the street. A street's far sidewalk is ground too while somebody walks a beat on that street, since
/// he is passed on the far side. The search begins at one free tile of the first far end after the other and never at all
/// at once: a far end may lie on two sidewalks that meet nowhere in this piece.
fn flood(
    city: CityNow<'_>,
    piece: &Piece,
    candidate: Option<&EventPlan>,
    others: &mut Standing,
) -> Option<u64> {
    let mut ends: Vec<Vec<Cell>> = Vec::new();
    let mut ground: Vec<&[Cell]> = vec![&piece.open];
    for arm in &piece.arms {
        ground.push(&arm.walked.tiles);
        let mut end = arm.walked.end.clone();
        let mut standing = candidate
            .into_iter()
            .chain(others.plans.iter().map(|read| &read.plan));
        if standing.any(|plan| a_beat_stands_on(city, &arm.street, plan)) {
            ground.push(&arm.across.tiles);
            end.extend_from_slice(&arm.across.end);
        }
        if !end.is_empty() {
            ends.push(end);
        }
    }
    for mouth in &piece.mouths {
        ground.push(mouth);
        ends.push(mouth.clone());
    }
    let mut free = Window::over(piece.extent);
    for tile in ground.into_iter().flatten() {
        if is_free(city, *tile, candidate, others) {
            free.put(*tile, 1);
        }
    }
    let reached = match ends.split_first() {
        None => Some(free.joined_to(piece.open.iter().copied())),
        Some((first, rest)) => {
            let mut seen = Window::over(piece.extent);
            first.iter().find_map(|start| {
                if !free.has(*start) || seen.has(*start) {
                    return None;
                }
                let joined = free.joined_to([*start]);
                for tile in joined.tiles() {
                    seen.put(*tile, 1);
                }
                (joined.has_any(&piece.open) && rest.iter().all(|end| joined.has_any(end)))
                    .then_some(joined)
            })
        }
    }
    .filter(|reached| !reached.tiles().is_empty())?;
    for tile in piece.lines.iter().flat_map(|line| &line.extra) {
        if !free.has(*tile) && is_free(city, *tile, candidate, others) {
            free.put(*tile, 1);
        }
    }
    let joined = free.joined_to(reached.tiles().iter().copied());
    let mut ways = 0;
    for (bit, line) in piece.lines.iter().enumerate() {
        if joined.has_any(&line.far) {
            ways |= 1 << bit;
        }
    }
    Some(ways)
}

/// Whether `plan` walks a beat and was put, or has a corner of its beat, on the street's own tiles.
fn a_beat_stands_on(city: CityNow<'_>, street: &Segment, plan: &EventPlan) -> bool {
    let is_on_it = |at: &base::Vec2| {
        city.map
            .street_network()
            .segment_containing(city.world_to_tile(*at))
            .is_some_and(|on| on.key() == street.key())
    };
    plan.walks_a_beat() && (plan.walks().iter().any(is_on_it) || is_on_it(&plan.placed_at()))
}

/// The boxes a route crosses, with those at the ends of her own street, in the order the routes name them. A box no route's
/// cell stands in is none: her line joins the far end to where she leaves without it.
fn pieces_of(city: CityNow<'_>, corridor: &Corridor) -> Vec<Piece> {
    let home = corridor
        .street_it_starts_in()
        .and_then(|key| city.map.street_network().by_key(key));
    let mut junctions = corridor.route_junctions().to_vec();
    for junction in home.into_iter().flat_map(|home| [home.a(), home.b()]) {
        if !junctions.contains(&junction) {
            junctions.push(junction);
        }
    }
    let is_crossed = |junction: &Cell| {
        home.is_some_and(|home| home.a() == *junction || home.b() == *junction)
            || city
                .map
                .lattice()
                .box_rect(*junction)
                .cells()
                .any(|tile| corridor.carries_a_route(tile))
    };
    junctions
        .into_iter()
        .filter(is_crossed)
        .map(|junction| piece_at(city, corridor, junction, home))
        .collect()
}

fn walked_bands(corridor: &Corridor, street: StreetId) -> Vec<CellRect> {
    corridor
        .walked_sidewalks()
        .iter()
        .filter(|one| one.street == street)
        .map(|one| one.tiles)
        .collect()
}

/// The piece round one box. A route street's arm is the part of its walked sidewalks that runs on from the box: where the
/// route leaves by a square or an archway the arm ends, since she never walks the stretch past it.
fn piece_at(
    city: CityNow<'_>,
    corridor: &Corridor,
    junction: Cell,
    home: Option<&Segment>,
) -> Piece {
    let lattice = city.map.lattice();
    let junction_box = lattice.box_rect(junction);
    let mut extent = junction_box;
    let mut arms = Vec::new();
    for street in city.map.street_network().at_junction(junction) {
        let (rect, horizontal) = (street.tile_rect(), street.is_horizontal());
        let both = lattice.sidewalk_bands(rect, horizontal);
        let is_home = home.is_some_and(|home| home.key() == street.key());
        let bands = if is_home {
            both.clone()
        } else if corridor.depth(rect.position) == 0 {
            walked_bands(corridor, street.key())
        } else {
            Vec::new()
        };
        if bands.is_empty() {
            continue;
        }
        let away = street.other_end(junction) - junction;
        let mut arm = Arm {
            street,
            walked: Stretch::default(),
            across: Stretch::default(),
        };
        let mut reach = NOWHERE_ALONG;
        let mut joined_bands = Vec::new();
        for band in bands {
            let joined = (!is_home).then(|| joined_part(corridor, band, away.sign(), junction_box));
            if joined.as_ref().is_some_and(OrderedSet::is_empty) {
                continue;
            }
            joined_bands.push(band);
            let taken = Taken {
                band,
                horizontal,
                away,
                only: joined.as_ref(),
                up_to: NO_LIMIT,
            };
            reach = reach.max(take_band(city, &taken, &mut arm.walked));
        }
        if arm.walked.tiles.is_empty() && !is_home {
            continue;
        }
        for band in both.into_iter().filter(|band| !joined_bands.contains(band)) {
            let taken = Taken {
                band,
                horizontal,
                away,
                only: None,
                up_to: reach,
            };
            take_band(city, &taken, &mut arm.across);
        }
        arms.push(arm);
        extent = extent.merge(rect);
    }
    let open: Vec<Cell> = junction_box
        .cells()
        .filter(|tile| city.is_open(*tile))
        .collect();
    let mouths = mouths_of(city, corridor, &open, &arms);
    for tile in mouths.iter().flatten() {
        extent = extent.expand(*tile).expand(*tile + Cell::ONE);
    }
    Piece {
        lines: lines_of(city, &arms, junction, junction_box),
        ground: city.tile_rect_to_world(extent),
        open,
        arms,
        mouths,
        extent,
    }
}

/// The lines of a box, one for each sidewalk of each street meeting it; the two arms of one axis share theirs.
fn lines_of(city: CityNow<'_>, arms: &[Arm], junction: Cell, junction_box: CellRect) -> Vec<Line> {
    let lattice = city.map.lattice();
    let mut lines: Vec<Line> = Vec::new();
    for arm in arms {
        let horizontal = arm.street.is_horizontal();
        let across_of = |at: Cell| if horizontal { at.y } else { at.x };
        let along_of = |at: Cell| if horizontal { at.x } else { at.y };
        let tile = |along: i32, across: i32| {
            if horizontal {
                Cell::new(along, across)
            } else {
                Cell::new(across, along)
            }
        };
        let rect = arm.street.tile_rect();
        let bands = lattice.sidewalk_bands(rect, horizontal);
        let away = arm.street.other_end(junction) - junction;
        let is_onward = (away.x + away.y).signum() > 0;
        let (box_low, box_high) = (
            along_of(junction_box.position),
            along_of(junction_box.end()),
        );
        for band in &bands {
            let other = if bands[0] == *band {
                bands[1]
            } else {
                bands[0]
            };
            let at = across_of(band.position);
            let first = across_of(other.position);
            let width = lattice.sidewalk() as i32 - 1;
            let (outer, inner) = if first == across_of(rect.position) {
                (first, first + width)
            } else {
                (first + width, first)
            };
            let known = lines
                .iter()
                .position(|line| line.horizontal == horizontal && line.at == at);
            let index = known.unwrap_or_else(|| {
                let corners = [box_low, box_low + 1, box_high - 2, box_high - 1];
                lines.push(Line {
                    horizontal,
                    at,
                    far: corners
                        .into_iter()
                        .map(|along| tile(along, outer))
                        .filter(|tile| city.is_open(*tile))
                        .collect(),
                    extra: Vec::new(),
                });
                lines.len() - 1
            });
            let line = &mut lines[index];
            for step in 0..WAY_ACROSS_FAR_TILES {
                let along = if is_onward {
                    box_high + step
                } else {
                    box_low - 1 - step
                };
                for across in [outer, inner] {
                    let tile = tile(along, across);
                    if !rect.has_cell(tile)
                        || !city.is_open(tile)
                        || is_a_carriageway_tile(city, tile, horizontal)
                    {
                        continue;
                    }
                    line.extra.push(tile);
                    if across == outer {
                        line.far.push(tile);
                    }
                }
            }
        }
    }
    lines
}

/// The tiles of `band` a route runs on over from the box, which lies one `step` before them.
fn joined_part(
    corridor: &Corridor,
    band: CellRect,
    step: Cell,
    junction_box: CellRect,
) -> OrderedSet<Cell> {
    let mut routes = Window::over(band);
    for tile in band.cells() {
        if corridor.carries_a_route(tile) {
            routes.put(tile, 1);
        }
    }
    let starts = band
        .cells()
        .filter(|tile| junction_box.has_cell(*tile - step));
    routes.joined_to(starts).tiles().iter().copied().collect()
}

/// Which tiles of a sidewalk's band an arm takes: those of `only`, and none further along than `up_to`, counted the way
/// `away` points.
struct Taken<'a> {
    band: CellRect,
    horizontal: bool,
    away: Cell,
    only: Option<&'a OrderedSet<Cell>>,
    up_to: i32,
}

/// Adds them, those that are open and no road, to `stretch`, and says how far along the furthest of them lies.
fn take_band(city: CityNow<'_>, taken: &Taken<'_>, stretch: &mut Stretch) -> i32 {
    let outward = taken.away.x + taken.away.y;
    let along = |tile: Cell| (if taken.horizontal { tile.x } else { tile.y }) * outward;
    let open: Vec<Cell> = taken
        .band
        .cells()
        .filter(|tile| taken.only.is_none_or(|only| only.has(tile)))
        .filter(|tile| city.is_open(*tile) && !is_a_carriageway_tile(city, *tile, taken.horizontal))
        .filter(|tile| along(*tile) <= taken.up_to)
        .collect();
    let furthest = open
        .iter()
        .map(|tile| along(*tile))
        .fold(NOWHERE_ALONG, i32::max);
    let end = open.iter().filter(|tile| along(**tile) == furthest);
    stretch.end.extend(end);
    stretch.tiles.extend(&open);
    furthest
}

/// The tiles a route runs along next to the box or a walked sidewalk that are off the street, or on a street the routes do
/// not walk (the end of a route to a park), each opening by itself.
fn mouths_of(
    city: CityNow<'_>,
    corridor: &Corridor,
    open: &[Cell],
    arms: &[Arm],
) -> Vec<Vec<Cell>> {
    let walked = arms.iter().flat_map(|arm| &arm.walked.tiles);
    let near: OrderedSet<Cell> = open.iter().chain(walked).copied().collect();
    let mut opening = OrderedSet::new();
    for tile in near.iter() {
        for step in NEIGHBOR_STEPS {
            let next = *tile + step;
            if !near.has(&next)
                && corridor.carries_a_route(next)
                && (is_ground_off_the_street(city, next) || corridor.depth(next) > 0)
            {
                opening.insert(next);
            }
        }
    }
    let mut seen = OrderedSet::new();
    let mut mouths = Vec::new();
    for tile in opening.iter() {
        if !seen.insert(*tile) {
            continue;
        }
        let mut mouth = vec![*tile];
        let mut head = 0;
        while let Some(&at) = mouth.get(head) {
            head += 1;
            for step in NEIGHBOR_STEPS {
                let next = at + step;
                if opening.has(&next) && seen.insert(next) {
                    mouth.push(next);
                }
            }
        }
        mouths.push(mouth);
    }
    mouths
}

#[cfg(test)]
mod tests;
