//! The numbers things are named by where the old code keeps a reference.

/// The plan of one event of the day, by its place in the day's list (`DayPlan::plans()`), seals and the regions' bodies
/// included. It holds for one day; nothing is ever taken out of that list, so a number never comes to mean another plan.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct PlanId(pub u32);

/// One checkpoint's boom, by its place in the day's list of gates (`Gates`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct GateId(pub u32);

/// One body on the list of who means to step where (`ProposedMoves`). Numbers are given out in the order bodies join and
/// are not used again within a day, so the number of a body that left finds nothing.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct MoveId(pub u32);
