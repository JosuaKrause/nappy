//! Where the trees of a block's open ground stand: rolled from the city's seed and so the same every morning. A park's
//! own are `facts::ParkFurniture`'s. Replaces `src/city/park_trees.gd`.

use base::floats::{maxf, roundi};
use base::hash::hash_text;
use base::{BlockPurpose, Cell, Random, Vec2, tuning};
use facts::{CityNow, Tile};
use rows::{PictureSizes, picture_names::MONUMENT_FOOTING_RADIUS, tree_pictures};

/// The smallest and largest scale a tree's picture is rolled at.
const SCALES: (f64, f64) = (0.75, 1.25);

/// One tree: where it stands, which picture it is and how large.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Planted {
    pub at: Vec2,
    pub variant: i64,
    pub scale: f64,
}

/// Trees per block of open ground, by what the block is now.
fn per_block(purpose: BlockPurpose) -> i64 {
    match purpose {
        BlockPurpose::Forest => 22,
        BlockPurpose::QuietSquare => 4,
        BlockPurpose::Courtyard => 3,
        BlockPurpose::Park
        | BlockPurpose::Residential
        | BlockPurpose::Commercial
        | BlockPurpose::Industrial
        | BlockPurpose::Civic
        | BlockPurpose::Requisitioned
        | BlockPurpose::BoardedUp
        | BlockPurpose::BurntOut
        | BlockPurpose::BigBuilding => 0,
    }
}

/// The trees of the lot anchored at `block` while it is `purpose`, in the order they are rolled: none for a purpose that
/// has none and for a lot with no open ground.
pub fn planted(
    city: CityNow<'_>,
    block: Cell,
    purpose: BlockPurpose,
    sizes: &PictureSizes,
) -> Vec<Planted> {
    let map = city.map;
    let mut found: Vec<Planted> = Vec::new();
    let per_block = per_block(purpose);
    let Some(layout) = map.layout_of(block) else {
        return found;
    };
    if per_block == 0 || !layout.has_open_ground() {
        return found;
    }
    let grid = map.grid();
    let monument_at = if layout.has_monument() {
        grid.rect_of(layout.monument_rect()).center()
    } else {
        Vec2::INF
    };
    // A block's worth of open ground is the unit of the table, so the count follows the area dressed; a court is at
    // least one block's worth.
    let block_size = map.lattice().block_size();
    let block_area = f64::from(block_size.x * block_size.y);
    let open = layout.open_ground();
    let lots = maxf(1.0, f64::from(open.size.x * open.size.y) / block_area);
    let wanted = roundi(per_block as f64 * lots);
    let mut rng = Random::new(hash_text(&format!(
        "props:{}:{}:{}",
        map.city_seed(),
        block.x,
        block.y
    )));
    let lot = grid.rect_of(open);
    let mut attempts = 0;
    let spacing = tree_pictures::widest_canopy(sizes) * SCALES.1;
    // The park this run fences has its trees clear of the fence's line.
    let mut margin = 16.0;
    if city.today.fenced_park_block() == Some(block) && map.calm_area_rect(block) == open {
        margin += tuning::CLOSURE_BARRIER_DEPTH;
    }
    while (found.len() as i64) < wanted && attempts < wanted * 8 {
        attempts += 1;
        let x = rng.randf_range(lot.position.x() + margin, lot.end().x() - margin);
        let y = rng.randf_range(lot.position.y() + margin, lot.end().y() - margin);
        let at = Vec2::new(x, y);
        if !Tile::is_calm(city.tile_type_at_world(at)) {
            continue;
        }
        if found.iter().any(|other| at.distance_to(other.at) < spacing) {
            continue;
        }
        // No tree stands in front of the statue or the fountain or grows out of it.
        if at.distance_to(monument_at) < MONUMENT_FOOTING_RADIUS + spacing {
            continue;
        }
        let variant = rng.randi();
        let scale = rng.randf_range(SCALES.0, SCALES.1);
        found.push(Planted { at, variant, scale });
    }
    found
}

#[cfg(test)]
mod tests;
