//! The pieces a roadblock is laid out of. Replaces `src/events/model/roadblock_pieces.gd`.

use base::StreetLattice;
use facts::plan::body_stance::BodyStance;
use rows::barrier_kit::Piece;
use rows::body_spec::Span;

/// One piece, its middle `along` px down the line it stands on from the body's middle, and how much of the line it covers.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Laid {
    pub piece: Piece,
    pub along: f64,
    pub length: f64,
}

/// **The pieces of a body that stands so, the upper or left one first**, over the very ground it closes: sidewalk, road and
/// sidewalk where it closes its street, its own sidewalk and the road where it leaves one open, one piece over a road or a
/// mouth alone.
pub fn pieces_of_a_roadblock(stance: &BodyStance) -> Vec<Laid> {
    let lattice = stance.row().lattice();
    // A row of barriers that lies down the screen bars a street running across it.
    let street = lattice.streets(!stance.lies_vertically());
    let road = street.road_px();
    let sidewalk = (street.width_px() - road) * 0.5;
    let laid = |piece, along, length| Laid {
        piece,
        along,
        length,
    };
    match stance.row().body().spans() {
        Span::WholeStreet => vec![
            laid(Piece::Sidewalk, -(road + sidewalk) * 0.5, sidewalk),
            laid(Piece::Road, 0.0, road),
            laid(Piece::SidewalkBeyond, (road + sidewalk) * 0.5, sidewalk),
        ],
        Span::KerbAndRoad if stands_beyond_the_middle(stance, lattice) => vec![
            laid(Piece::RoadOpen, -sidewalk * 0.5, road),
            laid(Piece::SidewalkBeyond, road * 0.5, sidewalk),
        ],
        Span::KerbAndRoad => vec![
            laid(Piece::Sidewalk, -road * 0.5, sidewalk),
            laid(Piece::RoadOpen, sidewalk * 0.5, road),
        ],
        Span::Road => vec![laid(Piece::Road, 0.0, road)],
        Span::None => vec![over_a_mouth(stance, lattice, sidewalk)],
    }
}

/// The one piece of a body that covers no more than a sidewalk or an alley's mouth.
fn over_a_mouth(stance: &BodyStance, lattice: &StreetLattice, sidewalk: f64) -> Laid {
    let offsets = lattice.offsets_at(lattice.grid().tile_at(stance.center()));
    let across = if stance.lies_vertically() {
        offsets.y
    } else {
        offsets.x
    };
    let (piece, length) = if across < 0 {
        (Piece::Alley, stance.row().body().drawn_width())
    } else if i64::from(across) >= lattice.streets(!stance.lies_vertically()).road_start() {
        (Piece::SidewalkBeyond, sidewalk)
    } else {
        (Piece::Sidewalk, sidewalk)
    };
    Laid {
        piece,
        along: 0.0,
        length,
    }
}

/// Whether the sidewalk an open roadblock shuts is the lower or the right one.
fn stands_beyond_the_middle(stance: &BodyStance, lattice: &StreetLattice) -> bool {
    let off = stance.center() - lattice.street_middle_beside(stance.center());
    (if stance.lies_vertically() {
        off.y()
    } else {
        off.x()
    }) > 0.0
}

#[cfg(test)]
mod tests;
