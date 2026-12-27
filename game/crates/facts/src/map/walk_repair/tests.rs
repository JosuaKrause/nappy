use super::*;

/// A flood over a drawn grid: `#` is shut, the source is `source`.
fn sweep(rows: &[&str], source: usize, shut: &[usize]) -> Vec<i32> {
    let width = rows[0].len();
    let mut field: Vec<i32> = rows
        .concat()
        .chars()
        .map(|tile| if tile == '#' { BLOCKED } else { UNREACHED })
        .collect();
    for &index in shut {
        field[index] = BLOCKED;
    }
    field[source] = 0;
    let mut queue = vec![source];
    let mut head = 0;
    while head < queue.len() {
        let index = queue[head];
        head += 1;
        for next in beside(index, width, field.len()) {
            if field[next] == UNREACHED {
                field[next] = field[index] + 1;
                queue.push(next);
            }
        }
    }
    field
}

const YARD: [&str; 5] = ["........", ".####.#.", ".#....#.", ".#.##...", "...#..#."];

#[test]
fn every_tile_shut_alone_and_in_pairs_gives_the_field_swept_anew() {
    let field = sweep(&YARD, 0, &[]);
    for one in 1..field.len() {
        for two in [one, (one * 7 + 3) % field.len()] {
            if two == 0 {
                continue;
            }
            let shut = [one, two];
            assert_eq!(
                shut_more(&field, 8, &shut),
                Some(sweep(&YARD, 0, &shut)),
                "{shut:?}"
            );
        }
    }
}

#[test]
fn shutting_one_after_another_gives_the_field_swept_anew() {
    let mut field = sweep(&YARD, 0, &[]);
    let mut shut = Vec::new();
    for index in [6, 20, 1, 33, 2, 15, 8] {
        shut.push(index);
        field = shut_more(&field, 8, &[index]).expect("no source shut");
        assert_eq!(field, sweep(&YARD, 0, &shut), "{shut:?}");
    }
}

#[test]
fn a_step_off_the_end_of_a_row_is_no_step() {
    assert_eq!(beside(7, 8, 16).collect::<Vec<_>>(), [6, 15]);
    assert_eq!(beside(8, 8, 16).collect::<Vec<_>>(), [9, 0]);
}

#[test]
fn a_source_among_the_shut_tiles_is_no_repair() {
    let field = sweep(&YARD, 0, &[]);
    assert_eq!(shut_more(&field, 8, &[1, 0]), None);
}
