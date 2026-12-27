# A rule holds the length of the day

**What there is.** The days are not all as long, 210 s up to day 5 and 180 s from day 6 on (`tuning::day_length`), and no test holds that the length is that of the day being played. With `config.day_length_for(1)` in `Day::dawn` (`game/crates/the-game/src/day.rs`) every test passes, and dusk would come 30 s late from day 6 on (review 6518556581 of #2959). The page plays day 1 alone, so nobody can meet it there.

**When.** It is taken up where step 3 of the move to Rust begins, the whole of day 1 (an item of sandy-bunny), whose builder works in `Day::dawn`. The other items of this entry do not wait for it.

**Built when:** a rule that plays a day from 6 on fails where its length is another day's.
