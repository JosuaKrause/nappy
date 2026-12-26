//! The numbers that stand in the place of references, beside [`facts::EventId`], [`facts::PlanId`]
//! and [`facts::GateId`]. Nobody keeps a reference between two steps, so whoever has to
//! find a thing again keeps its number and asks the one who owns it.

/// A car of the crowd. A car taken off one edge and set down at another keeps its number.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct CarId(pub u32);

/// Somebody on foot of the crowd. A walker set down anew keeps the number, so whoever keeps one over a step asks
/// [`crate::PassersBy::walker_still_near`] whether it is still the same person.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct WalkerId(pub u32);

/// A body of the crowd, on foot or a car.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum CrowdId {
    Car(CarId),
    Walker(WalkerId),
}

/// One of the day's places a plan may hold ([`facts::Location`]), by its line in the day's book.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct LocationId(pub u32);

/// A piece of the city that dawn draws at once, by its line in the day's list of units.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct UnitId(pub u32);

/// A warning that is up before its thing exists, in the order they went up in the day. Never given twice in a day.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct WarningId(pub u32);

use facts::EventId;

/// Seats with a thing in each, handed out as [`facts::EventId`]s.
///
/// The live events' list is one of these: an event is put in and taken out by number, and the order of the walk over it
/// is the order the events came in, which decides who is asked first and so belongs to how the game plays.
#[derive(Clone, Debug)]
pub struct Seats<T> {
    seats: Vec<(u32, Option<T>)>,
    came: Vec<EventId>,
}

impl<T> Default for Seats<T> {
    fn default() -> Self {
        Self {
            seats: Vec::new(),
            came: Vec::new(),
        }
    }
}

impl<T> Seats<T> {
    /// Seats `thing` and gives its number.
    pub fn seat(&mut self, thing: T) -> EventId {
        self.seat_made(|_| thing)
    }

    /// Seats what `make` makes, which is told the number it will have. It joins the walk at the end.
    pub fn seat_made(&mut self, make: impl FnOnce(EventId) -> T) -> EventId {
        let free = self.seats.iter().position(|(_, held)| held.is_none());
        let seat = free.unwrap_or_else(|| {
            self.seats.push((0, None));
            self.seats.len() - 1
        });
        let (filling, held) = &mut self.seats[seat];
        *filling += 1;
        let id = EventId {
            seat: u32::try_from(seat).expect("fewer events than numbers"),
            filling: *filling,
        };
        *held = Some(make(id));
        self.came.push(id);
        id
    }

    /// Takes the thing out, `None` where the number is of one already gone.
    pub fn take(&mut self, id: EventId) -> Option<T> {
        let (filling, held) = self.seats.get_mut(id.seat as usize)?;
        if *filling != id.filling {
            return None;
        }
        self.came.retain(|here| *here != id);
        held.take()
    }

    /// The thing behind `id`, `None` for one that is gone.
    pub fn get(&self, id: EventId) -> Option<&T> {
        self.seats
            .get(id.seat as usize)
            .filter(|(filling, _)| *filling == id.filling)?
            .1
            .as_ref()
    }

    /// As [`Seats::get`], to change it.
    pub fn get_mut(&mut self, id: EventId) -> Option<&mut T> {
        self.seats
            .get_mut(id.seat as usize)
            .filter(|(filling, _)| *filling == id.filling)?
            .1
            .as_mut()
    }

    /// Lends the thing out together with all the others, for a step in which it reads them. While it is out its own number
    /// finds nothing. `None` for one that is gone.
    pub fn lend<R>(&mut self, id: EventId, with: impl FnOnce(&mut T, &Self) -> R) -> Option<R> {
        let seat = id.seat as usize;
        let (filling, held) = self.seats.get_mut(seat)?;
        if *filling != id.filling {
            return None;
        }
        let mut thing = held.take()?;
        let answer = with(&mut thing, self);
        self.seats[seat].1 = Some(thing);
        Some(answer)
    }

    /// Every number that finds something, in the order they came in.
    pub fn ids(&self) -> &[EventId] {
        &self.came
    }
}

#[cfg(test)]
mod tests {
    use super::Seats;

    #[test]
    fn a_number_kept_too_long_finds_nothing_though_its_seat_is_filled_again() {
        let mut live = Seats::default();
        let cat = live.seat("cat");
        assert_eq!(live.take(cat), Some("cat"));
        let dog = live.seat("dog");
        assert_eq!(dog.seat, cat.seat);
        assert_eq!(
            (
                live.get(cat).copied(),
                live.take(cat),
                live.get(dog).copied()
            ),
            (None, None, Some("dog"))
        );
    }

    #[test]
    fn what_is_lent_sees_the_others_and_not_itself_and_is_back_after() {
        let mut live = Seats::default();
        let [cat, dog] = [live.seat(1), live.seat(2)];
        let sees = live.lend(cat, |here, others| {
            *here += 10;
            (others.get(cat).copied(), others.get(dog).copied())
        });
        assert_eq!(sees, Some((None, Some(2))));
        assert_eq!((live.get(cat), live.ids()), (Some(&11), &[cat, dog][..]));
    }

    #[test]
    fn the_walk_is_in_the_order_they_came_whatever_seat_they_got() {
        let mut live = Seats::default();
        let [first, second] = [live.seat(1), live.seat(2)];
        live.take(first);
        let third = live.seat(3);
        assert_eq!(live.ids(), [second, third]);
    }
}
