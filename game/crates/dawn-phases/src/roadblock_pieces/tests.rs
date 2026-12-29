use super::{Laid, pieces_of_a_roadblock};
use crate::hand::{Day, her_street, segment};
use base::{Cell, Vec2};
use facts::WorldMap;
use facts::plan::body_stance::BodyStance;
use rows::barrier_kit::Piece;
use rows::body_spec::Span;

/// The pieces of `row` standing on the road of her street, or of the street up the screen, `off` px from its middle
/// across it.
fn pieces(day: &Day, row: &str, is_upright: bool, off: f64) -> Vec<Laid> {
    let street = if is_upright {
        segment((2, 2), false)
    } else {
        her_street()
    };
    let middle = day.now().tile_rect_to_world(street.tile_rect()).center();
    let off = if is_upright {
        Vec2::new(off, 0.0)
    } else {
        Vec2::new(0.0, off)
    };
    let row = day.row(row);
    pieces_of_a_roadblock(&BodyStance::of(&day.now(), &row, middle + off, Vec2::ZERO))
}

fn row_that_spans(day: &Day, span: Span) -> String {
    let rows = day.rows.all();
    let row = rows.iter().find(|row| row.body().spans() == span);
    row.expect("a row spans so").id().to_owned()
}

fn kinds(laid: &[Laid]) -> Vec<Piece> {
    laid.iter().map(|one| one.piece).collect()
}

#[test]
fn the_pieces_cover_the_ground_the_body_closes_the_upper_or_left_one_first() {
    let day = Day::new(14);
    for is_upright in [false, true] {
        let street = day.map.lattice().streets(is_upright);
        let (road, width) = (street.road_px(), street.width_px());
        let sidewalk = (width - road) * 0.5;
        let whole = pieces(
            &day,
            &row_that_spans(&day, Span::WholeStreet),
            is_upright,
            0.0,
        );
        assert_eq!(
            kinds(&whole),
            [Piece::Sidewalk, Piece::Road, Piece::SidewalkBeyond]
        );
        let edges: Vec<(f64, f64)> = whole.iter().map(|p| (p.along, p.length)).collect();
        assert_eq!(edges[0], (-(road + sidewalk) * 0.5, sidewalk));
        assert_eq!(edges[1], (0.0, road));
        assert_eq!(edges[2], ((road + sidewalk) * 0.5, sidewalk));
        let over_the_road = pieces(&day, &row_that_spans(&day, Span::Road), is_upright, 0.0);
        assert_eq!(kinds(&over_the_road), [Piece::Road]);
        assert_eq!(over_the_road[0].length, road);
    }
}

#[test]
fn a_roadblock_that_leaves_a_sidewalk_open_shuts_the_one_it_stands_on() {
    let day = Day::new(13);
    for is_upright in [false, true] {
        let street = day.map.lattice().streets(is_upright);
        let (road, width) = (street.road_px(), street.width_px());
        let sidewalk = (width - road) * 0.5;
        let upper = pieces(&day, "roadblock", is_upright, -sidewalk * 0.5);
        assert_eq!(kinds(&upper), [Piece::Sidewalk, Piece::RoadOpen]);
        assert_eq!(
            [
                (upper[0].along, upper[0].length),
                (upper[1].along, upper[1].length)
            ],
            [(-road * 0.5, sidewalk), (sidewalk * 0.5, road)]
        );
        let lower = pieces(&day, "roadblock", is_upright, sidewalk * 0.5);
        assert_eq!(kinds(&lower), [Piece::RoadOpen, Piece::SidewalkBeyond]);
        assert_eq!(
            [
                (lower[0].along, lower[0].length),
                (lower[1].along, lower[1].length)
            ],
            [(-sidewalk * 0.5, road), (road * 0.5, sidewalk)]
        );
    }
}

#[test]
fn a_body_that_covers_no_more_than_a_sidewalk_is_one_piece_of_it() {
    let day = Day::new(14);
    let id = row_that_spans(&day, Span::None);
    let street = day.map.lattice().streets(false);
    let sidewalk = (street.width_px() - street.road_px()) * 0.5;
    let across = (street.road_px() + sidewalk) * 0.5;
    for (off, piece) in [(-across, Piece::Sidewalk), (across, Piece::SidewalkBeyond)] {
        let laid = pieces(&day, &id, false, off);
        assert_eq!(kinds(&laid), [piece]);
        assert_eq!((laid[0].along, laid[0].length), (0.0, sidewalk));
    }
    let row = day.row(&id);
    let in_the_block =
        day.middle_of(day.map.lattice().block_rect(Cell::new(4, 4)).position + Cell::new(4, 4));
    let mouth = pieces_of_a_roadblock(&BodyStance::of(&day.now(), &row, in_the_block, Vec2::ZERO));
    assert_eq!(kinds(&mouth), [Piece::Alley]);
    assert_eq!(mouth[0].length, row.body().drawn_width());
}
