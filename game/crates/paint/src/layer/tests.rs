use super::Layer;

/// Each pair is a reason of the old list: what is drawn over what, and why.
#[test]
fn the_layers_keep_their_reasons() {
    use Layer::{
        Buildings, Debug, Doors, Entities, Ground, GroundLight, GroundMarks, Halo, Overhangs,
        Overhead, Screen, Shadows, Warning,
    };
    for (under, over) in [
        // The escape's walls and the city's bridge lie under everything that stands.
        (Buildings, Entities),
        // A door is drawn on its wall and always under her.
        (Buildings, Doors),
        (Doors, Entities),
        // A mark on the ground and the glow of a halo are under all that stands on them.
        (GroundMarks, Entities),
        (Halo, Entities),
        // A lamp's light lies on the ground, under every mark, glow, shadow and thing.
        (Ground, GroundLight),
        (GroundLight, GroundMarks),
        (GroundLight, Halo),
        (GroundLight, Shadows),
        (GroundLight, Entities),
        // A warning figure is over the street's figures and under the chandeliers.
        (Entities, Warning),
        (Warning, Overhead),
        // What hangs over the street is over who walks there and under every mark.
        (Entities, Overhangs),
        (Overhangs, Warning),
        // The developer's lines are over the world, the screen's furniture over all.
        (Overhead, Debug),
        (Debug, Screen),
    ] {
        assert!(under < over, "{under:?} under {over:?}");
    }
}

#[test]
fn depth_is_the_feet_only_where_things_stand() {
    for layer in [Layer::Entities, Layer::Buildings, Layer::Warning] {
        assert!(layer.is_sorted_by_feet(), "{layer:?}");
    }
    for layer in [Layer::Ground, Layer::Halo, Layer::Overhead] {
        assert!(!layer.is_sorted_by_feet(), "{layer:?}");
    }
}
