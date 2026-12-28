//! The order the world's pictures are drawn in.

/// Every layer, from the bottom. One list for the city and the building, and the only place that says what is drawn over
/// what. Replaces `src/world/draw_layer.gd` and the nodes that hosted a layer (`WorldLayers`).
///
/// Within [`Layer::Entities`], [`Layer::Buildings`] and [`Layer::Warning`] depth is the feet. A thing longer than a tile whose ground runs away from the camera
/// cannot sort at one point, so it is drawn as slices, each at its own feet ([`crate::slice_feet`]).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
#[repr(u8)]
pub enum Layer {
    /// The ground, what lies flat on it, the houses' shadows.
    Ground,
    /// The escape building's walls; in the city what is built and lies flat, never a house.
    Buildings,
    /// The building's doors and sills, always under her.
    Doors,
    /// The light a lit lamp lays on the ground.
    GroundLight,
    /// The chalk.
    GroundMarks,
    /// The glow of what is charging the meter.
    Halo,
    /// The shadows of what stands: a layer of their own, so that they come one after another from one sheet.
    Shadows,
    /// Everything that stands, the houses included.
    Entities,
    /// What hangs over whoever stands under it: the tunnel's front, the bridge.
    Overhangs,
    /// What must not be hidden while it warns: the marks over her, the thought, and a man who stands with his hand up
    /// before he comes for her. By feet among themselves, so her mark is over him where she stands nearer than he does.
    Warning,
    /// What lies over everything of the world: the last night's dark, the drain of a lost day.
    Overhead,
    /// The developer's own lines.
    Debug,
    /// The screen's furniture, over the whole world, laid out in px of the screen.
    Screen,
}

impl Layer {
    /// Whether depth within the layer is the feet. In every other the order they were added in is the order they are
    /// drawn in.
    pub const fn is_sorted_by_feet(self) -> bool {
        matches!(self, Self::Buildings | Self::Entities | Self::Warning)
    }
}

#[cfg(test)]
mod tests;
