//! The white pictograms that say what comes from beyond the screen's edge.

/// **What is coming, as the badge at the screen's edge shows it**: the idea of the thing and never the game's own picture
/// of it (inbox #3062 in amber-hedgehog). A row that is warned of before it is there names its own
/// ([`crate::LookSpec::announced_as`]), and several may share one, so that it is learned once: every soldier who runs after
/// her has the same.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Pictogram {
    FireTruck,
    Robber,
    Bicycle,
    Dog,
    Policeman,
    Soldier,
    ArmyTruck,
    Van,
    Explosion,
}

impl Pictogram {
    pub const ALL: [Self; 9] = [
        Self::FireTruck,
        Self::Robber,
        Self::Bicycle,
        Self::Dog,
        Self::Policeman,
        Self::Soldier,
        Self::ArmyTruck,
        Self::Van,
        Self::Explosion,
    ];

    /// The name its drawing has on the sheets. Each is drawn facing left.
    pub fn picture(self) -> &'static str {
        match self {
            Self::FireTruck => "ui/edge_fire_truck",
            Self::Robber => "ui/edge_robber",
            Self::Bicycle => "ui/edge_bicycle",
            Self::Dog => "ui/edge_dog",
            Self::Policeman => "ui/edge_policeman",
            Self::Soldier => "ui/edge_soldier",
            Self::ArmyTruck => "ui/edge_army_truck",
            Self::Van => "ui/edge_van",
            Self::Explosion => "ui/edge_explosion",
        }
    }
}
