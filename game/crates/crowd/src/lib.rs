//! The crowd: a walker's step, a car's step, and who is kept where.
//!
//! One crate, since a walker and a car share one body (the old `LaneMover`) and the keeper steps both. Three modules,
//! so that they can be written side by side: the third column of `game/parts-of-the-old-game.tsv` says which old script
//! is whose. What one asks of another is asked by [`kind`] and by the traits of `ports`; `ports` holds what others ask.
//!
//! **Who owns what.**
//!
//! | What | Owned by | Lent as |
//! |---|---|---|
//! | the list of all bodies, walkers first and then cars, whoever comes later at its end | [`Keeper`], in `keeper` | nobody is lent it: `ports::Crowd::bodies` shows it to the others |
//! | who is on which road, whose box is whose, where a gap is, the hold on new cars | [`Road`], in `cars`, a field of the keeper's `Grounds` | `ports::Traffic` |
//! | the places at the curbs, the field round her, the clear runs | [`Curbs`], [`Field`], [`ClearGround`], in `walkers`, fields of `Grounds` | `ports::CurbLines`, `CrowdField`, `ClearRuns` |
//! | the lanes nobody gets out of | `CrowdPockets`, in `keeper`, a field of `Grounds` | `ports::Pockets` |
//! | the lines at the huts | the root, since a neighbor of an event stands in them too: [`Huts`], in `walkers` | `ports::HutLines` |
//! | one body: its lane, its plan, its draws, its burst | [`Body`], in `walkers` | `ports::LaneBody`, to its own kind and to nobody else |
//! | what makes it a walker or a car | [`Walker`] in `walkers`, `Car` in `cars`, in a box beside its body | [`kind::LaneKind`], to its own body |
//!
//! **What is asked by number.** A body never sees another one. A car and a walker find each other by their numbers in
//! [`Road`], which keeps the `ports::LaneBodyNow` of every car as it is now and the way of every walker who is on a road
//! (`Traffic::sees`). So the keeper can lend one body to be changed while everything it asks about is lent beside it:
//! the bodies and `Grounds` are two fields of the keeper, and `Grounds::streets` puts the `ports::Streets` of a call
//! together.
//!
//! **What no step does.** Nobody looks through all bodies for each body. The queues are one sort of the cars by lane, the
//! junctions one pass over the cars, the bodies near her one pass by distance; an event's figures near a walker are
//! `facts::SeparationPass`'s own buckets. There is no grid of the crowd, as there is none in the old game.
//!
//! **The random draws come in one order.** The day's stream (`Crowd.start_day()`'s `rng`) gives **one draw a body, its
//! seed**, all walkers and then all cars, in the order of the list; the evenly spread crowd of a still draws the way each
//! goes before each seed. After that nothing of the crowd draws from a stream of the day: every body has a generator of
//! its own, so neither the order of the bodies in a step nor the length of one's rolls moves another's draws. Of its own
//! generator a body draws, in this order:
//!
//! 1. set down: a walker's answer to a hut (one), then its place, again until one fits (a walker: the street by weight,
//!    its lane, its way, its speed; a car: its axis by weight, the street, its lane, its speed; then where along it, up to
//!    24 times, and one for the axis of the next street, up to 4 times), then its coat (one);
//! 2. in its step: a walker at each new junction one (does he turn), if he does another (which way), and one where he
//!    cannot go on; a car one where it chooses an arm;
//! 3. recycled: a walker's new answer to a hut, then the axis, the lane and the place of each roll, up to 24. No coat.
//!
//! The keeper has two streams besides, handed in by the root: that of an opening shot's cars and that of the walkers a shot
//! comes to.
#![allow(
    dead_code,
    unused_variables,
    reason = "the skeleton of three builders: goes with the last of their bodies"
)]

mod cars;
mod keeper;
pub mod kind;
mod walkers;

pub use cars::{Arcs, Road};
pub use keeper::{DayOfTheCrowd, Keeper};
pub use walkers::{Body, ClearGround, CurbGrounds, Curbs, Field, Huts, Kit, Places, Walker};
