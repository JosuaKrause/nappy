//! A car's step, the road it shares with the people, and the arcs a vehicle takes round a corner.
//!
//! [`car::Car`] is what makes a body a car; [`Road`] is what every body asks of the others on the street, by number;
//! [`turn::CarTurn`] is the arc, which a car holds whole and which goes out as a `ports::TurnNow`. `Car` is handed nothing
//! it keeps but the city's sizes: the street round it is lent it at every call (`ports::Streets`).

mod car;
mod entry_hold;
mod free_start;
mod gap;
mod index;
mod long_turn;
mod on_the_street;
mod over_a_line;
mod people;
mod road;
mod sizes;
mod strike;
mod turn;

#[expect(unused_imports, reason = "the kit makes it once it has a body")]
pub use car::Car;
#[expect(
    unused_imports,
    reason = "the keeper and the kit ask for it once they have bodies"
)]
pub use free_start::{CarFreeStart, SaysOfCars};
#[expect(
    unused_imports,
    reason = "the keeper and the kit ask for it once they have bodies"
)]
pub use people::PeopleOnTheRoad;
pub use road::Road;
#[expect(
    unused_imports,
    reason = "the keeper and the kit ask for it once they have bodies"
)]
pub use sizes::CarSizes;
#[expect(
    unused_imports,
    reason = "the horn and the caret ask it once they have a body"
)]
pub use strike::CarStrike;
pub use turn::Arcs;
