//! The pelican's bag: one marble in four hundred.

use super::{Street, dressed};
use ports::EventsAtHand;

#[test]
fn one_cyclist_in_every_four_hundred_of_a_run_is_the_pelican() {
    let mut street = Street::new(dressed::nothing);
    let row = street.row("cyclist");
    street.manager.living_mut().use_the_pelicans_bag(42, 0);
    let counts = street.with(|manager, around| {
        let living = manager.living_mut();
        let mut on = around.on();
        let mut counts = Vec::new();
        for _ in 0..300 {
            let drawn = (0..400).filter(|_| living.rolls_a_pelican(&mut on, &row));
            counts.push(drawn.count());
        }
        counts
    });
    assert_eq!(counts, vec![1; 300]);
}
