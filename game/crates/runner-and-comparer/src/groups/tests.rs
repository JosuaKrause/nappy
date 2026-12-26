use super::{
    ANSWERS, DRAWS, GIVEN, GROUPS, MAY_BE_EMPTY, OWED_ONCE, SEAMS, group_named, head_lines,
};
use ports::fingerprint::SECTIONS;

#[test]
fn a_step_has_every_section_of_ports_and_three_of_its_own() {
    let names: Vec<&str> = GROUPS.iter().map(|group| group.name).collect();
    let mut wanted = vec![GIVEN.name];
    wanted.extend(SECTIONS.iter().map(|section| section.name));
    wanted.extend([DRAWS.name, ANSWERS.name]);
    assert_eq!(names, wanted);
    for (at, name) in names.iter().enumerate() {
        assert_eq!(group_named(name), Some(at), "{name} stands once");
    }
}

/// The recorder in the old game reads its groups there, so the file and the code may not go apart.
#[test]
fn the_list_for_the_recorder_is_this_one() {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../recordings/steps/groups.tsv"
    );
    let written = std::fs::read_to_string(file).expect("the list stands there");
    let own: String = head_lines().map(|line| line + "\n").collect();
    assert!(
        written == own,
        "write it anew: tools/game.sh steps groups > game/recordings/steps/groups.tsv"
    );
}

/// Whoever writes the recorder reads there what may be empty, in the same words.
#[test]
fn the_readme_says_what_a_walk_may_leave_empty_and_why() {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../../recordings/steps/README.md"
    );
    let readme = std::fs::read_to_string(file).expect("it stands there");
    let empty = MAY_BE_EMPTY.iter().copied();
    let unasked = SEAMS
        .iter()
        .map(|seam| (seam.name, seam.unasked.unwrap_or("never")));
    for (name, why) in empty.chain(unasked) {
        let line = format!("| {name} | {why} |");
        assert!(readme.contains(&line), "no line {line}");
    }
    for name in OWED_ONCE {
        let line = format!("| {name} | in some steps, not in all |");
        assert!(readme.contains(&line), "no line {line}");
    }
}
