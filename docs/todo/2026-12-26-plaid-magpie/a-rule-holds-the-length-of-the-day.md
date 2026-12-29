# A rule holds the length of the day

**What there is.** The days are not all as long, 210 s up to day 5 and 180 s from day 6 on (`tuning::day_length`), and no test holds that the length is that of the day being played. With `config.day_length_for(1)` in `Day::dawn` (`game/crates/the-game/src/day.rs`) every test passed on 2026-12-26, and dusk would come 30 s late from day 6 on (review 6518556581 of #2959). The page plays all fourteen days, so a player would meet it. Whether the recorded days 6 and 13, which every check plays, would notice was not tried.

**Built when:** a rule that plays a day from 6 on fails where its length is another day's.
