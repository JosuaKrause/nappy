//! What a way to one area may step on, on streets drawn by hand round one park or one court.

use super::*;
use crate::drawn::{key, lay_a_court, lay_a_park, on, painted, streets, wall_off};
use base::Cell;
use facts::{CityDraft, CityMap, Mover, ReachabilityGrid, Today};
use std::rc::Rc;

const HOME: Cell = Cell::new(5, 5);

/// The bars of the area at `block`, with the ways of a graph nothing is kept off, so that the bars alone rule.
struct Case {
    map: CityMap,
    graph: GrowthGraph,
    bars: AreaBars,
    ways: Rc<Ways>,
}

impl Case {
    fn of(draft: CityDraft, block: Cell) -> Self {
        let map = draft.finish();
        let today: Today = painted(&map, 3, &[]);
        let now = on(&map, &today);
        let grid = Rc::new(ReachabilityGrid::build(now, Some(Mover::ground())));
        let count = grid.node_count() as usize;
        let home: Vec<Node> = map
            .home_street()
            .tile_rect()
            .cells()
            .filter_map(|tile| usize::try_from(grid.node_at(tile)).ok())
            .collect();
        let mut is_home = vec![false; count];
        for &node in &home {
            is_home[node] = true;
        }
        let mut graph = GrowthGraph::new(now, grid, is_home, false);
        let areas = now.calm_areas();
        let area = areas.iter().find(|area| area.block == block);
        let mut bars = AreaBars::of(now, area.expect("the area is calm"), &graph);
        let ways = graph.ways();
        bars.find_who_gets_home(&graph, &home, &ways);
        Self {
            map,
            graph,
            bars,
            ways,
        }
    }

    fn node(&self, tile: Cell) -> Node {
        self.graph.node_at(tile).expect("open ground")
    }

    /// The node in the middle of the lower or right sidewalk of a street.
    fn on_the_street(&self, x: i32, y: i32, runs_up: bool) -> Node {
        let network = self.map.street_network();
        let street = network.by_key(key(x, y, runs_up)).expect("a street");
        let rect = street.tile_rect();
        let middle = rect.center();
        self.node(if runs_up {
            Cell::new(rect.end().x - 1, middle.y)
        } else {
            Cell::new(middle.x, rect.end().y - 1)
        })
    }

    fn in_the_box(&self, x: i32, y: i32) -> Node {
        self.node(self.map.lattice().box_rect(Cell::new(x, y)).position)
    }

    /// Whether a step onto `to` is allowed, from a node of a way to it, not as the way's first.
    fn is_stepped_onto(&self, to: Node) -> bool {
        let from = self.ways.onto(to).iter().copied();
        from.into_iter()
            .any(|from| self.bars.allows(&self.graph, from, to, false))
    }
}

fn with_a_park(park: Cell) -> CityDraft {
    let mut draft = streets(3, HOME);
    lay_a_park(&mut draft, CellRect::at(park, Cell::new(1, 1)));
    draft
}

#[test]
fn a_way_steps_neither_onto_the_areas_ground_nor_beside_it() {
    let park = Cell::new(7, 7);
    let case = Case::of(with_a_park(park), park);
    let ground = case.node(case.map.lattice().block_rect(park).position);
    let beside = case.on_the_street(7, 7, false);
    let free = case.on_the_street(3, 3, false);
    for barred in [ground, beside] {
        assert!(!case.is_stepped_onto(barred));
        assert!(!case.bars.leads_away(barred));
    }
    assert!(case.is_stepped_onto(free) && case.bars.leads_away(free));
}

/// The park is across her own street, which runs beside it: every way ends there all the same.
#[test]
fn her_street_is_never_barred() {
    let park = Cell::new(5, 6);
    let case = Case::of(with_a_park(park), park);
    let home = case.map.home_street().tile_rect();
    let beside_the_park = case.node(Cell::new(home.center().x, home.end().y - 1));
    assert!(case.is_stepped_onto(beside_the_park));
}

/// A dead end off one of the park's corners: home from it only back through the corner's box, which a way may not enter
/// again, so no step leads there and no way starts that way.
#[test]
fn no_way_goes_where_no_way_home_is_left() {
    let park = Cell::new(7, 7);
    let mut draft = with_a_park(park);
    // The street that goes on west from the corner, walled off at its far end.
    wall_off(&mut draft, key(6, 7, false), true);
    let case = Case::of(draft, park);
    let in_the_dead_end = case.on_the_street(6, 7, false);
    assert!(!case.is_stepped_onto(in_the_dead_end));
    assert!(!case.bars.leads_away(in_the_dead_end));
    assert!(case.bars.leads_away(case.on_the_street(6, 6, false)));
}

#[test]
fn a_box_of_the_park_is_entered_by_the_first_step_alone() {
    let park = Cell::new(7, 7);
    let case = Case::of(with_a_park(park), park);
    let corner = case.in_the_box(7, 7);
    let from = case.ways.onto(corner).to_vec();
    let outside = from.iter().find(|node| case.bars.box_of[**node] == NO_BOX);
    let inside = from.iter().find(|node| case.bars.box_of[**node] != NO_BOX);
    let (outside, inside) = (*outside.expect("a way in"), *inside.expect("within"));
    assert!(case.bars.allows(&case.graph, outside, corner, true));
    assert!(!case.bars.allows(&case.graph, outside, corner, false));
    assert!(case.bars.allows(&case.graph, inside, corner, false));
}

/// A court is shut in by its block: the edge of it is the end of its archway next to the court, which a way starts on and
/// never steps onto again, and the court itself is its ground.
#[test]
fn a_courts_edge_is_barred_as_a_parks_is() {
    let block = Cell::new(7, 7);
    let mut draft = streets(3, HOME);
    let court = lay_a_court(&mut draft, block);
    let case = Case::of(draft, block);
    let in_the_archway = |below: i32| case.node(Cell::new(court.center().x, court.end().y + below));
    for barred in [case.node(court.position), in_the_archway(0)] {
        assert!(!case.is_stepped_onto(barred));
        assert!(!case.bars.leads_away(barred));
    }
    assert!(case.bars.leads_away(in_the_archway(2)));
}

/// A way and the way home it joins are in no more than one of the park's boxes between them, and the way home is never
/// beside the park.
#[test]
fn a_way_and_the_way_home_it_joins_keep_to_one_box_of_the_park() {
    let park = Cell::new(7, 7);
    let case = Case::of(with_a_park(park), park);
    let (one, other) = (case.in_the_box(7, 7), case.in_the_box(8, 8));
    let free = case.on_the_street(3, 3, false);
    let beside = case.on_the_street(7, 7, false);
    let is_clear =
        |way: &[Node], on: &[Node]| case.bars.is_clear(way.iter().copied(), on.iter().copied());
    assert!(is_clear(&[free, one, one], &[free]));
    assert!(is_clear(&[free], &[one, one]));
    assert!(!is_clear(&[one, free, other], &[]));
    assert!(!is_clear(&[free], &[one, other]));
    assert!(!is_clear(&[one], &[free, other]));
    assert!(!is_clear(&[free], &[beside]));
}
