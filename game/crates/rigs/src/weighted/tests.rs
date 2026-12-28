use super::*;

fn walk(walkable: &[bool], steps: &[i64], blocked: &CellSet, extra: &[(Cell, i64)]) -> Vec<i32> {
    let size = Cell::new(3, 3);
    let ground = Ground {
        size,
        walkable,
        steps,
        ring: 200,
    };
    ground.sweep(Cell::new(0, 0), blocked, extra, Cell::new(9, 9))
}

#[test]
fn a_dear_tile_is_gone_round_and_a_wall_passed_by() {
    let mut walkable = [true; 9];
    walkable[4] = false;
    let field = walk(
        &walkable,
        &[1; 9],
        &CellSet::default(),
        &[(Cell::new(1, 0), 10)],
    );
    assert_eq!(field[1], 11);
    assert_eq!(
        field[2], 6,
        "round the bottom is cheaper than over the dear tile"
    );
    assert_eq!(field[4], UNREACHED);
}

#[test]
fn a_blocked_tile_is_never_entered() {
    let blocked: CellSet = [Cell::new(1, 0), Cell::new(1, 1), Cell::new(1, 2)]
        .into_iter()
        .collect();
    let field = walk(&[true; 9], &[1; 9], &blocked, &[]);
    assert_eq!(field[1], BLOCKED);
    assert_eq!(field[2], UNREACHED);
}

#[test]
fn a_start_on_no_ground_reaches_nothing() {
    let mut walkable = [true; 9];
    walkable[0] = false;
    let field = walk(&walkable, &[1; 9], &CellSet::default(), &[]);
    assert!(field.iter().all(|&at| at == UNREACHED));
}
