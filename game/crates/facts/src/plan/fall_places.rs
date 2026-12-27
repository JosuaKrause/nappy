//! Replaces `src/city/fall_places.gd`.

use crate::below::*;
use base::whole::posmod;
use rows::WallFall;
use rows::wall_fall::Wall;

/// **Where a wall can fall into a street, street by street** (`rows::WallFall`), as the houses that stand say it: a
/// house settles its windows, its door and its roof only once it stands. What shuts a street with a fallen wall is
/// handed them, and says here which of them it let fall ([`FallPlaces::let_fall`]), so that the house can be shown
/// without it. One is made for each dawn. Empty where no house stands.
#[derive(Clone, Debug, Default)]
pub struct FallPlaces {
    by_street: OrderedMap<StreetId, Vec<WallFall>>,
    fallen: Vec<WallFall>,
}

impl FallPlaces {
    /// Adds a wall that can fall into the street `key`.
    pub fn add(&mut self, key: StreetId, fall: WallFall) {
        self.by_street.get_or_insert_with(key, Vec::new).push(fall);
    }

    /// **The walls that can fall into the street `key`, in the order they are tried**: one side of the street after the
    /// other, so that the side with few places comes first as often as the one with many, and `pick`, never below 0,
    /// says which is first and where on it to begin. None of a house that lost a wall today: it shows one gap, so no
    /// house loses two in one day.
    pub fn on(&self, key: StreetId, pick: i64) -> Vec<WallFall> {
        let here = self.by_street.get(&key).map_or(&[][..], Vec::as_slice);
        let sides: Vec<Vec<WallFall>> = Wall::ALL
            .into_iter()
            .map(|side| {
                here.iter()
                    .filter(|fall| fall.side() == side)
                    .copied()
                    .collect()
            })
            .filter(|on_it: &Vec<WallFall>| !on_it.is_empty())
            .collect();
        let count = |all: usize| all as i64;
        let mut found = Vec::new();
        for n in 0..sides.len() {
            let side = &sides[posmod(pick + count(n), count(sides.len())) as usize];
            for at in 0..side.len() {
                let fall = side[posmod(pick / 2 + count(at), count(side.len())) as usize];
                if !self.has_lost_a_wall(fall.lot_of_the_house()) {
                    found.push(fall);
                }
            }
        }
        found
    }

    /// Lets `fall`, one of its own, fall today: its house stands without that wall from here on and offers no other
    /// ([`FallPlaces::on`]).
    pub fn let_fall(&mut self, fall: WallFall) {
        self.fallen.push(fall);
    }

    /// The walls that lie in the streets today, in the order they fell.
    pub fn fallen(&self) -> &[WallFall] {
        &self.fallen
    }

    fn has_lost_a_wall(&self, lot: CellRect) -> bool {
        self.fallen
            .iter()
            .any(|fall| fall.lot_of_the_house() == lot)
    }
}

#[cfg(test)]
mod tests;
