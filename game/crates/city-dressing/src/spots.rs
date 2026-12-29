//! What stands in a spot near one end of a side: a mailbox, a relay box, news boxes, a hydrant, a bicycle stand or a
//! bin, with what stands beside it. Replaces `src/city/street_spots.gd`.

use base::hash::hash_text;
use base::{BlockPurpose, Cell, CellRect, Edge, Random, Rect, SideId, StreetSide, Vec2, words};
use facts::CityNow;
use rows::fixture::{Fixture, Kind};
use rows::fixture_kinds;
use std::collections::{BTreeMap, BTreeSet};

const SHARE_OF_SIDES: f64 = 0.4;
const FIRST_TILE: i64 = 3;
const TILES: i64 = 2;
const GAP: f64 = 8.0;
const MOST_SHIFT: i64 = 6;
const FIELD_BLOCKS: i32 = 4;
const RELAY_CLEAR_BLOCKS: f64 = 2.0;
const MAILBOX_CLEAR_BLOCKS: f64 = 1.0;
/// The kinds a spot draws from, each by how many of it there are.
const DRAWN: [Kind; 3] = [Kind::Hydrant, Kind::BikeStand, Kind::Bin];
const EVERY_KIND: [Kind; 12] = [
    Kind::StreetTree,
    Kind::StreetLamp,
    Kind::SideLamp,
    Kind::TrafficLight,
    Kind::WalkLight,
    Kind::Hydrant,
    Kind::Mailbox,
    Kind::RelayBox,
    Kind::NewsBoxes,
    Kind::BikeStand,
    Kind::Bicycle,
    Kind::Bin,
];

struct Site {
    side: StreetSide,
    from_the_far_end: bool,
    draws: Random,
}

fn row_of(kind: Kind) -> fixture_kinds::Row {
    fixture_kinds::of(kind).expect("a thing of a spot has a row")
}

impl Site {
    fn ground(&self) -> Rect {
        self.side.stretch(self.from_the_far_end, FIRST_TILE, TILES)
    }

    fn along(&self, of: Vec2) -> f64 {
        if self.side.runs_up() { of.y() } else { of.x() }
    }

    /// Lays as many of `kinds` as the two tiles hold, a gap between them, a little off the end.
    fn lay(&mut self, kinds: &[Kind], ways: &[Cell], found: &mut Vec<Fixture>) {
        let mut sizes = Vec::new();
        let mut taken = -GAP;
        let room = self.along(self.ground().size);
        for &kind in kinds {
            let size = row_of(kind).foot(self.side.runs_up());
            if taken + GAP + self.along(size) > room {
                break;
            }
            taken += GAP + self.along(size);
            sizes.push(size);
        }
        let most = MOST_SHIFT.min((room - taken).floor() as i64);
        let mut from = self.draws.randi_range(0, most) as f64;
        for (i, &size) in sizes.iter().enumerate() {
            let long = self.along(size);
            let low = if self.from_the_far_end {
                self.along(self.ground().end()) - from - long
            } else {
                self.along(self.ground().position) + from
            };
            let behind = row_of(kinds[i]).behind_the_road(self.side.runs_up());
            let foot = self.side.foot_at(low, size, behind);
            found.push(Fixture::on_a_side(kinds[i], foot, &self.side, ways[i]));
            from += long + GAP;
        }
    }
}

/// What stands in the spots of `sides`, but those in `planted`.
pub(crate) fn laid_on(
    city: CityNow<'_>,
    sides: &[StreetSide],
    planted: &BTreeSet<SideId>,
) -> Vec<Fixture> {
    let mut sites = sites(city, sides, planted);
    let mut kinds: BTreeMap<usize, Kind> = BTreeMap::new();
    give_out_the_mailboxes(city, &sites, &mut kinds);
    give_out_the_relay_boxes(city, &sites, &mut kinds);
    let mut found = Vec::new();
    for (at, site) in sites.iter_mut().enumerate() {
        let kind = match kinds.get(&at) {
            Some(&kind) => kind,
            None => drawn_kind(city, site),
        };
        fill(site, kind, &mut found);
    }
    found
}

/// The ways into blocks: alleys and archways.
pub(crate) fn openings(city: CityNow<'_>) -> Vec<CellRect> {
    let map = city.map;
    let mut found = map.alley_lots().to_vec();
    for block in map.blocks_with_layouts() {
        let layout = map.layout_of(block).expect("a block with a layout has one");
        found.extend(layout.passage_rects());
    }
    found
}

/// Whether nothing that opens onto the side is under `ground`, nor under the `hides` px above it on a side that runs
/// up.
pub(crate) fn is_clear(side: &StreetSide, ground: Rect, hides: f64, opened: &[CellRect]) -> bool {
    let kept = ground.grow_side(Edge::Top, if side.runs_up() { hides } else { 0.0 });
    opened
        .iter()
        .all(|&opening| !kept.intersects(side.ground_before(opening, 1)))
}

fn name_of(prefix: &str, city: CityNow<'_>, side: &StreetSide) -> String {
    format!(
        "{prefix}:{}:{}:{}",
        city.map.city_seed(),
        words::street(side.street()),
        side.lane()
    )
}

fn sites(city: CityNow<'_>, sides: &[StreetSide], planted: &BTreeSet<SideId>) -> Vec<Site> {
    let opened = openings(city);
    let mut hides = 0.0_f64;
    for kind in EVERY_KIND {
        let of_it = fixture_kinds::of(kind).map_or(0.0, |row| row.hides());
        hides = base::floats::maxf(hides, of_it);
    }
    let mut found = Vec::new();
    for side in sides {
        if planted.contains(&side.identity()) {
            continue;
        }
        let mut draws = Random::new(hash_text(&name_of("fixture_spot", city, side)));
        if draws.randf() >= SHARE_OF_SIDES {
            continue;
        }
        let ends: Vec<bool> = [false, true]
            .into_iter()
            .filter(|&far| is_clear(side, side.stretch(far, FIRST_TILE, TILES), hides, &opened))
            .collect();
        if !ends.is_empty() {
            let from_the_far_end = ends[draws.randi_range(0, ends.len() as i64 - 1) as usize];
            found.push(Site {
                side: side.clone(),
                from_the_far_end,
                draws,
            });
        }
    }
    found
}

/// One mailbox to each field of four by four blocks that has a spot, then more, away from what has one.
fn give_out_the_mailboxes(city: CityNow<'_>, sites: &[Site], kinds: &mut BTreeMap<usize, Kind>) {
    let in_order = by_value(city, sites, "fixture_mailbox");
    let mut has_one = BTreeSet::new();
    for &at in &in_order {
        let junction = sites[at].side.street().junction;
        if has_one.insert((junction.x / FIELD_BLOCKS, junction.y / FIELD_BLOCKS)) {
            kinds.insert(at, Kind::Mailbox);
        }
    }
    let many = row_of(Kind::Mailbox).how_many();
    for &at in &in_order {
        if kinds.len() as i64 >= many {
            return;
        }
        if !kinds.contains_key(&at) && !is_near_one_of(city, sites, at, kinds, MAILBOX_CLEAR_BLOCKS)
        {
            kinds.insert(at, Kind::Mailbox);
        }
    }
}

fn give_out_the_relay_boxes(city: CityNow<'_>, sites: &[Site], kinds: &mut BTreeMap<usize, Kind>) {
    let mut left = row_of(Kind::RelayBox).how_many();
    for at in by_value(city, sites, "fixture_relay") {
        if left == 0 {
            return;
        }
        if is_near_one_of(city, sites, at, kinds, RELAY_CLEAR_BLOCKS) {
            continue;
        }
        kinds.insert(at, Kind::RelayBox);
        left -= 1;
    }
}

fn is_near_one_of(
    city: CityNow<'_>,
    sites: &[Site],
    at: usize,
    others: &BTreeMap<usize, Kind>,
    blocks: f64,
) -> bool {
    let lattice = city.map.lattice();
    let period = Vec2::new(lattice.up().period_px(), lattice.across().period_px());
    let middle = sites[at].ground().center();
    others.keys().any(|&other| {
        let apart = ((middle - sites[other].ground().center()) / period).abs();
        apart.x() + apart.y() < blocks
    })
}

fn by_value(city: CityNow<'_>, sites: &[Site], prefix: &str) -> Vec<usize> {
    let names: Vec<String> = sites
        .iter()
        .map(|site| name_of(prefix, city, &site.side))
        .collect();
    base::seeded_order::of(&names)
}

fn drawn_kind(city: CityNow<'_>, site: &mut Site) -> Kind {
    let weights: i64 = DRAWN.iter().map(|&kind| row_of(kind).how_many()).sum();
    let mut at = site.draws.randi_range(0, weights - 1);
    let map = city.map;
    let purpose = map.starting_purpose(map.anchor_of(site.side.block()));
    if matches!(purpose, BlockPurpose::Commercial | BlockPurpose::Civic) {
        return Kind::NewsBoxes;
    }
    for kind in DRAWN {
        at -= row_of(kind).how_many();
        if at < 0 {
            return kind;
        }
    }
    DRAWN[0]
}

fn fill(site: &mut Site, kind: Kind, found: &mut Vec<Fixture>) {
    let has_a_bin = site.draws.randi_range(0, 1) == 0 && kind != Kind::Hydrant && kind != Kind::Bin;
    let has_a_bicycle = site.draws.randi_range(0, 1) == 0;
    let first_way = site.draws.randi_range(0, 1) == 0;
    let toward = site.side.toward_the_road();
    let mut kinds = vec![kind];
    let mut ways = vec![-toward];
    match kind {
        Kind::Hydrant => ways = vec![toward],
        Kind::Bin => ways = vec![Cell::ZERO],
        Kind::BikeStand => {
            ways = vec![Cell::ZERO];
            if has_a_bicycle && !has_a_bin {
                let along = Cell::new(toward.y.abs(), toward.x.abs());
                kinds = vec![Kind::Bicycle];
                ways = vec![if first_way { along } else { -along }];
            } else if !has_a_bin {
                kinds.push(Kind::BikeStand);
                ways.push(Cell::ZERO);
            }
        }
        Kind::StreetTree
        | Kind::StreetLamp
        | Kind::SideLamp
        | Kind::TrafficLight
        | Kind::WalkLight
        | Kind::Mailbox
        | Kind::RelayBox
        | Kind::NewsBoxes
        | Kind::Bicycle => {}
    }
    if has_a_bin {
        kinds.push(Kind::Bin);
        ways.push(Cell::ZERO);
    }
    site.lay(&kinds, &ways, found);
}

#[cfg(test)]
mod tests;
