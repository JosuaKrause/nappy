use super::*;

/// The two numbers are the old game's hashes of `4242:run:siting:6` and `4242:run:siting:7`: with another stream a man
/// who shouts walks the other way along his street, and is refused or taken on another tile.
#[test]
fn what_is_laid_on_her_way_draws_from_the_runs_own_stream_of_the_day() {
    let mut run = RunState::new();
    run.start_run(4242);
    assert_eq!(seed_of_the_siting(&run, 6), 291_820_952);
    assert_eq!(seed_of_the_siting(&run, 7), 291_820_953);
}
