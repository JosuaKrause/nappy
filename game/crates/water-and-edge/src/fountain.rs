//! The water of a fountain in a park.

use base::Vec2;
use paint::{DrawList, Look, Pictures};

/// The water over the still picture of a fountain's stone.
#[derive(Clone, Debug)]
pub struct FountainWater;

impl FountainWater {
    pub fn new(fountain: &str, pictures: &dyn Pictures) -> Self {
        let _ = (fountain, pictures);
        todo!()
    }
}

impl Look<Vec2> for FountainWater {
    fn draw(&self, seen: &Vec2, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let _ = (seen, between, pictures, list);
        todo!()
    }
}
