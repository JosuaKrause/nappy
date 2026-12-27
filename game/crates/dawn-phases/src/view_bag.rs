//! The bag a view draws its rows from. Replaces `src/events/model/view_bag.gd`.

use base::{OrderedMap, OrderedSet, Random};
use ports::{MakesBags, ViewBag};
use std::rc::Rc;

/// A marble: a row by its id, or none for the one that says nothing stands here.
type Marble = Option<&'static str>;

/// Makes the bags of a day.
#[derive(Clone, Copy, Debug, Default)]
pub struct Bags;

impl MakesBags for Bags {
    fn bag(&self, fill: &[(Marble, u32)], seed: i64) -> Box<dyn ViewBag> {
        Box::new(Bag::new(fill, seed))
    }
    fn kept(&self) -> Rc<dyn MakesBags> {
        Rc::new(*self)
    }
}

/// **A bag drawn from without putting back, filled again once it is empty.** It keeps how many of each marble are left and
/// not the marbles, since the empty ones outnumber all others many times over. A marble refused stays for the next draw.
#[derive(Clone, Debug)]
struct Bag {
    fill: OrderedMap<Marble, i64>,
    left: OrderedMap<Marble, i64>,
    draws: Random,
    /// The draw under way, from the first marble that comes up to the one that is taken.
    under_way: Option<UnderWay>,
}

#[derive(Clone, Debug, Default)]
struct UnderWay {
    /// Whether a second fill was put in, since nothing left was accepted.
    is_filled_again: bool,
    refused: OrderedSet<Marble>,
    /// The marble that is up.
    up: Marble,
}

impl Bag {
    fn new(fill: &[(Marble, u32)], seed: i64) -> Self {
        let fill: OrderedMap<Marble, i64> = fill
            .iter()
            .map(|&(marble, count)| (marble, i64::from(count)))
            .collect();
        Self {
            left: fill.clone(),
            fill,
            draws: Random::new(seed),
            under_way: None,
        }
    }

    fn take_out(&mut self, marble: Marble) {
        if let Some(count) = self.left.get_mut(&marble) {
            *count -= 1;
        }
    }

    /// One marble, by how many of it are left and its share, none that was refused; the outer `None` where none is left.
    fn weighed(
        &mut self,
        scale: &dyn Fn(&str) -> f64,
        refused: &OrderedSet<Marble>,
    ) -> Option<Marble> {
        let mut weights: Vec<(Marble, f64)> = Vec::new();
        let mut total = 0.0;
        for (&marble, &count) in self.left.iter() {
            if count <= 0 || refused.has(&marble) {
                continue;
            }
            let weight = count as f64 * marble.map_or(1.0, scale);
            if weight <= 0.0 {
                continue;
            }
            weights.push((marble, weight));
            total += weight;
        }
        if total <= 0.0 {
            return None;
        }
        let mut roll = self.draws.randf() * total;
        let chosen = weights.iter().find(|(_, weight)| {
            roll -= weight;
            roll <= 0.0
        });
        chosen.or(weights.last()).map(|(marble, _)| *marble)
    }
}

impl ViewBag for Bag {
    fn come_up(&mut self, scale: &dyn Fn(&str) -> f64) -> Marble {
        let mut draw = self.under_way.take().unwrap_or_else(|| {
            if self.left.iter().map(|(_, count)| count).sum::<i64>() <= 0 {
                self.left = self.fill.clone();
            }
            UnderWay::default()
        });
        loop {
            match self.weighed(scale, &draw.refused) {
                None if draw.is_filled_again => return None,
                None => {
                    draw.is_filled_again = true;
                    for (&marble, &count) in self.fill.iter() {
                        let left = self.left.get(&marble).copied().unwrap_or(0);
                        self.left.insert(marble, left + count);
                    }
                }
                Some(None) => {
                    self.take_out(None);
                    return None;
                }
                Some(marble) => {
                    draw.up = marble;
                    self.under_way = Some(draw);
                    return marble;
                }
            }
        }
    }

    fn take(&mut self) {
        if let Some(draw) = self.under_way.take() {
            self.take_out(draw.up);
        }
    }

    fn refuse(&mut self) {
        if let Some(draw) = &mut self.under_way {
            draw.refused.insert(draw.up);
        }
    }
}

#[cfg(test)]
mod tests;
