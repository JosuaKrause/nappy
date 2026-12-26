//! The tree while it grows: what a way taken into it changes, and where a new one may end.
//!
//! **A way carries the color of its area**, the place of its branch among the branches. Ways of two colors may join, and
//! the stretch they share then carries both. Ways of one color may not, so that where an area has two routes they share no
//! ground of their own.
//!
//! Replaces `_adopt()` and `_resettle_the_tails()` of `src/routes/route_tree.gd`, with what they keep.

use crate::growth_graph::{Node, NodeSet};
use base::{Cell, OrderedMap};
use facts::ReachabilityGrid;

/// Colors as bits. Each is an open calm area, and a city has 121 blocks.
type Colors = u128;

pub(crate) struct TreeSoFar {
    home: NodeSet,
    home_nodes: Vec<Node>,
    /// The next node on the way home. Set when a node joins and never changed, which is what keeps it a tree.
    parents: OrderedMap<i64, i64>,
    parent_of: Vec<Option<Node>>,
    /// Whose way home goes through the node next.
    children: Vec<Vec<Node>>,
    /// Which colors a node carries, each in the order it came.
    carried: OrderedMap<i64, Vec<i64>>,
    colors: Vec<Colors>,
    /// The colors of a node's whole way home. A way may end at a node only where its own is not among them.
    colors_home: Vec<Colors>,
    /// The nodes some route runs through and does not only end on.
    run_through: NodeSet,
    adopted: Vec<Vec<Cell>>,
}

impl TreeSoFar {
    /// Nothing yet but the street of her door, whose nodes `home_nodes` are.
    pub(crate) fn new(count: usize, home_nodes: &[Node]) -> Self {
        let mut home = vec![false; count];
        for &node in home_nodes {
            home[node] = true;
        }
        Self {
            home,
            home_nodes: home_nodes.to_vec(),
            parents: OrderedMap::new(),
            parent_of: vec![None; count],
            children: vec![Vec::new(); count],
            carried: OrderedMap::new(),
            colors: vec![0; count],
            colors_home: vec![0; count],
            run_through: vec![false; count],
            adopted: Vec::new(),
        }
    }

    pub(crate) fn is_empty(&self) -> bool {
        self.carried.is_empty()
    }

    pub(crate) fn home_nodes(&self) -> &[Node] {
        &self.home_nodes
    }

    pub(crate) fn is_on_it(&self, node: Node) -> bool {
        self.colors[node] != 0
    }

    pub(crate) fn carries(&self, node: Node, color: usize) -> bool {
        self.colors[node] & bit(color) != 0
    }

    /// The first color of those a node on the tree carries.
    pub(crate) fn lowest_color_of(&self, node: Node) -> usize {
        self.colors[node].trailing_zeros() as usize
    }

    /// The nodes on the tree, in the order they joined.
    pub(crate) fn nodes(&self) -> impl Iterator<Item = Node> {
        self.carried.keys().map(|node| *node as Node)
    }

    pub(crate) fn is_run_through(&self, node: Node) -> bool {
        self.run_through[node]
    }

    /// Whether a way of `color` may end at `node`: her street, or a node whose whole way home is without that color.
    pub(crate) fn may_end_at(&self, node: Node, color: usize) -> bool {
        self.home[node]
            || (self.parent_of[node].is_some() && self.colors_home[node] & bit(color) == 0)
    }

    /// The way home from `node`, which it begins with.
    pub(crate) fn way_home_from(&self, node: Node) -> impl Iterator<Item = Node> {
        std::iter::successors(Some(node), |at| {
            if self.home[*at] {
                None
            } else {
                self.parent_of[*at]
            }
        })
        .take(self.home.len() + 1)
    }

    /// Takes `way` into the tree, from its far end to where it met the tree or her street, and gives the whole route
    /// it stands for: on from there home, without her street, since a door is no route. The way home then carries `color` as
    /// well. `ends_at_an_area` is a branch's: its first cell is where the route ends, and only the others are run through.
    pub(crate) fn adopt(
        &mut self,
        grid: &ReachabilityGrid,
        way: &[Node],
        color: usize,
        ends_at_an_area: bool,
    ) -> Vec<Cell> {
        for step in way.windows(2) {
            if self.parent_of[step[0]].is_none() {
                // A way home ends at her street. One that went on from it could lead back to itself, and the colors
                // would then be handed round without end.
                debug_assert!(!self.home[step[0]], "a way goes on from her street");
                self.parent_of[step[0]] = Some(step[1]);
                self.parents.insert(step[0] as i64, step[1] as i64);
                self.children[step[1]].push(step[0]);
            }
        }
        let mut nodes = way.to_vec();
        if let Some(&last) = way.last() {
            nodes.extend(self.way_home_from(last).skip(1));
        }
        let mut route = Vec::with_capacity(nodes.len());
        for (index, node) in nodes.into_iter().enumerate() {
            if self.home[node] {
                continue;
            }
            // A way that ends at no area (the trunk, the spur) runs through what it adds, and leaves what was there as it was.
            let is_run_through = if ends_at_an_area {
                index > 0
            } else {
                !self.is_on_it(node)
            };
            self.run_through[node] |= is_run_through;
            if !self.carries(node, color) {
                self.colors[node] |= bit(color);
                self.carried
                    .get_or_insert_with(node as i64, Vec::new)
                    .push(color as i64);
            }
            route.push(grid.cell_of(node as i64));
        }
        self.adopted.push(route.clone());
        self.find_the_colors_home();
        route
    }

    /// Finds every node's colors home anew, from her street outwards: a color added to a node is added for all that
    /// come home through it.
    fn find_the_colors_home(&mut self) {
        let mut left = self.home_nodes.clone();
        while let Some(node) = left.pop() {
            for &child in &self.children[node] {
                self.colors_home[child] = self.colors_home[node] | self.colors[child];
                left.push(child);
            }
        }
    }

    /// What was kept, for the finished value: the parents, the colors of each node, every way taken in.
    pub(crate) fn into_parts(self) -> TreeParts {
        TreeParts {
            parents: self.parents,
            branches_of_node: self.carried,
            home_nodes: self.home_nodes.iter().map(|node| *node as i64).collect(),
            adopted: self.adopted,
        }
    }
}

/// A tree that is done growing, as `GrownRoutes` holds it.
#[derive(Clone)]
pub(crate) struct TreeParts {
    pub parents: OrderedMap<i64, i64>,
    pub branches_of_node: OrderedMap<i64, Vec<i64>>,
    pub home_nodes: Vec<i64>,
    pub adopted: Vec<Vec<Cell>>,
}

fn bit(color: usize) -> Colors {
    1 << color
}

#[cfg(test)]
mod tests;
