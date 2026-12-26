//! The city's edge as what is drawn.

use crate::Edge;
use base::Rect;
use paint::{DrawList, Look, Pictures};

/// The edge's pictures, found once.
#[derive(Clone, Debug)]
pub struct EdgeLook;

impl EdgeLook {
    pub fn new(pictures: &dyn Pictures) -> Self {
        let _ = pictures;
        todo!()
    }

    /// What of the edge hangs over the street, each with its part that is wholly dark.
    pub fn overhangs(&self, edge: &Edge, pictures: &dyn Pictures) -> Vec<(Rect, Rect)> {
        let _ = (edge, pictures);
        todo!()
    }
}

impl Look<Edge> for EdgeLook {
    fn draw(&self, seen: &Edge, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let _ = (seen, between, pictures, list);
        todo!()
    }
}
