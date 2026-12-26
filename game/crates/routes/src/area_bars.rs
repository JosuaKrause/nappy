//! What a way to one calm area may not step on, so that it touches the area once and ends there.
//!
//! **A route to a park ends where it touches the park** (inbox #1950 in lilac-koala): its last cell is a cell of the
//! park's edge beside one of the park's corner boxes, and before that it stands neither on the park's ground nor on a
//! street beside it, nor in the box of another of its corners.
//!
//! Replaces `AreaBars` of `src/routes/route_tree.gd`, with what asks it.

use crate::growth_graph::{GrowthGraph, Node, NodeSet, Ways};
use base::{CellRect, StreetId};
use facts::{CalmArea, CityNow, Tile};

/// No box of the area's.
const NO_BOX: i32 = -1;

pub(crate) struct AreaBars {
    /// The area's own ground.
    ground: NodeSet,
    /// The cells of its edge and of the streets beside it, from front to front.
    streets: NodeSet,
    /// Which of the area's junctions the node is in the box of.
    box_of: Vec<i32>,
    street_keys: Vec<StreetId>,
    /// From where a way home is left that breaks none of this.
    gets_home: NodeSet,
}

impl AreaBars {
    pub(crate) fn of(city: CityNow<'_>, area: &CalmArea, graph: &GrowthGraph) -> Self {
        let map = city.map;
        let count = graph.node_count();
        let mut bars = Self {
            ground: vec![false; count],
            streets: vec![false; count],
            box_of: vec![NO_BOX; count],
            street_keys: Vec::new(),
            gets_home: vec![false; count],
        };
        for tile in area.rect.cells() {
            if Tile::is_calm(city.tile_at(tile))
                && let Some(node) = graph.node_at(tile)
            {
                bars.ground[node] = true;
            }
        }
        let Some(edge) = map.calm_edge(area.block) else {
            return bars;
        };
        bars.street_keys = edge.streets().to_vec();
        let edge_cells = edge
            .cells()
            .iter()
            .map(|cell| map.route_cells().rect_of(*cell));
        for rect in edge_cells.chain(bars.streets_beside(city)) {
            for node in graph.nodes_in(rect) {
                bars.streets[node] = true;
            }
        }
        for (index, junction) in (0..).zip(edge.junctions()) {
            for node in graph.nodes_in(map.lattice().box_rect(*junction)) {
                bars.box_of[node] = index;
            }
        }
        bars
    }

    pub(crate) fn ground(&self) -> &NodeSet {
        &self.ground
    }

    pub(crate) fn street_keys(&self) -> &[StreetId] {
        &self.street_keys
    }

    /// The streets beside the area, each from front to front.
    pub(crate) fn streets_beside(&self, city: CityNow<'_>) -> Vec<CellRect> {
        self.street_keys
            .iter()
            .filter_map(|key| city.map.street_network().by_key(*key))
            .map(|street| street.tile_rect())
            .collect()
    }

    /// Finds from where a way home is left. **A way that stays there always arrives**: a dead end behind a box it may not
    /// enter again, or a stretch of sidewalk between the area and the main road, would hold it for good.
    pub(crate) fn find_who_gets_home(&mut self, graph: &GrowthGraph, home: &[Node], ways: &Ways) {
        self.gets_home.fill(false);
        let mut queue = home.to_vec();
        for &node in home {
            self.gets_home[node] = true;
        }
        let mut head = 0;
        while let Some(to) = queue.get(head).copied() {
            head += 1;
            for &from in ways.onto(to) {
                if !self.gets_home[from] && !self.bars(graph, from, to, false) {
                    self.gets_home[from] = true;
                    queue.push(from);
                }
            }
        }
    }

    /// Whether a way may start by a step onto `to`: ground that is neither the area's nor beside it, and from which it gets
    /// home.
    pub(crate) fn leads_away(&self, to: Node) -> bool {
        self.gets_home[to] && !self.ground[to] && !self.streets[to]
    }

    /// Whether a way may step from `from` to `to`. `is_first` is its step off the cell it starts on.
    pub(crate) fn allows(&self, graph: &GrowthGraph, from: Node, to: Node, is_first: bool) -> bool {
        self.gets_home[to] && !self.bars(graph, from, to, is_first)
    }

    /// The street of her door is never barred, since every way ends there. A box is entered by the first step alone.
    fn bars(&self, graph: &GrowthGraph, from: Node, to: Node, is_first: bool) -> bool {
        if graph.is_home(to) {
            return false;
        }
        if self.ground[to] || self.streets[to] {
            return true;
        }
        let there = self.box_of[to];
        there != NO_BOX && !is_first && self.box_of[from] != there
    }

    /// Whether `way`, and behind it `on`, the way home from its end, keeps clear of the area: no cell of `on` is beside it, and
    /// both together are in the box of no more than one of its junctions. **What this refuses is a junction where a street ends
    /// against the long side of a large park**: that box holds cells of the park's edge, and another area's route may cross
    /// it, so a way that went on along that route would touch its own park a second time.
    pub(crate) fn is_clear(
        &self,
        way: impl Iterator<Item = Node>,
        on: impl Iterator<Item = Node>,
    ) -> bool {
        let mut in_box = NO_BOX;
        let mut enters_a_second = |node: Node| {
            let here = self.box_of[node];
            let is_second = here != NO_BOX && in_box != NO_BOX && here != in_box;
            if here != NO_BOX {
                in_box = here;
            }
            is_second
        };
        for node in way {
            if enters_a_second(node) {
                return false;
            }
        }
        for node in on {
            if self.streets[node] || enters_a_second(node) {
                return false;
            }
        }
        true
    }
}

#[cfg(test)]
mod tests;
