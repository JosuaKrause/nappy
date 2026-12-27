use super::*;

fn of(kind: HintKind, way: Way) -> SignSeen {
    sign_of(kind, way).expect("a sign")
}

#[test]
fn an_arrow_is_turned_to_the_way_from_the_way_its_picture_points() {
    let turns = |way| of(HintKind::WayToPark, way).quarter_turns;
    let steps = [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP];
    assert_eq!(steps.map(|step| turns(Way::walk(step))), [0, 1, 2, 3]);
    assert_eq!(steps.map(|step| turns(Way::back(step))), [2, 3, 0, 1]);
    assert_eq!(of(HintKind::WayToPark, Way::walk(Cell::UP)).picture, MOVE);
    assert_eq!(of(HintKind::TurnBack, Way::back(Cell::UP)).picture, TURN);
}

#[test]
fn an_arrow_stands_left_when_it_points_left_and_on_the_picture_for_the_crosswalk() {
    for step in [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP] {
        let beside = of(HintKind::TurnBack, Way::back(step));
        assert_eq!(beside.sits_left, step == Cell::LEFT);
        assert!(!beside.is_on_the_picture);
        let on_it = of(HintKind::CrossStreet, Way::walk(step));
        assert!(on_it.is_on_the_picture && !on_it.sits_left);
    }
}

#[test]
fn with_no_way_only_the_chalk_mark_and_the_noise_carry_a_sign() {
    let sign = |kind| sign_of(kind, Way::NONE).map(|sign| sign.picture);
    assert_eq!(sign(HintKind::ChalkMark), Some(QUESTION));
    assert_eq!(sign(HintKind::WalkWide), Some(NOISE));
    for kind in [
        HintKind::BackToRoute,
        HintKind::UseZebra,
        HintKind::TurnBack,
        HintKind::CrossStreet,
        HintKind::WayToPark,
        HintKind::WalkThroughHut,
        HintKind::TurnHere,
        HintKind::HeadHome,
    ] {
        assert_eq!(sign(kind), None);
    }
}
