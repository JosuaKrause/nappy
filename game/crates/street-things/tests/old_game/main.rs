//! What stands in the streets and parks, beside what the old game draws there: the cases of
//! `game/recordings/street-things/street.gd`, read here, given to `StreetThings` as the same day, and every picture of
//! it compared, to the bit. `answers/` holds the small set; `OLD_GAME_ANSWERS` names the folder of the large one, both
//! written by `game/recordings/street-things/ask.sh`.
//!
//! **What is compared** is each thing's layer, picture, place, part, mirroring, tint and way of being lit, and for what
//! stands its feet and the order it is drawn in, which is what says whether it is before her or behind. On the other
//! layers the order says nothing, so they are compared whatever their order.

mod read;
mod told;

#[test]
fn every_day_of_the_recorded_cities_looks_as_in_the_old_game() {
    let folder = read::folder();
    let files = read::files(&folder);
    assert!(!files.is_empty(), "no recording in {}", folder.display());
    let mut differences = Vec::new();
    let mut cases = 0;
    for file in &files {
        let recording = read::recording(file);
        for case in &recording.cases {
            cases += 1;
            differences.extend(told::compare(&folder, &recording, case));
        }
    }
    assert!(cases >= 4, "only {cases} days were recorded");
    assert!(
        differences.is_empty(),
        "{} differences over {cases} days:\n{}",
        differences.len(),
        differences[..differences.len().min(400)].join("\n")
    );
}
