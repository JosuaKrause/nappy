# tall-penguin — The intro's camera travels at 300 px a second, however long the way · 2026-12-22

tall-penguin's one item, in one pull request with pebbly-newt, round-llama and dotted-koala.

**The travel took 5 seconds whatever its length** (`OpeningShot.TRAVEL_SECONDS`), which is 669 px a second on the way of the game's streets. The player asked for a fixed speed and not a fixed time (inbox #2493 in mossy-lark), and for a slower one, twice (inbox #2355 in woolly-elk, inbox #2579 in plush-magpie).

**Now the speed is the setting**, `OpeningShot.TRAVEL_SPEED`, 300 px a second along the way, and the time follows from the way. The player chose it from two clips, one at 380 px a second (8.4 s in all) and one at 300 (inbox #2588 in tiny-pelican): the first was fine for now, the second is the one that stays.

**Measured over 120 cities** (`tests/probes/pebbly_newt_way_length.gd`): the shortest, the typical and the longest way are the same, 3344 px with square corners, since every day 1 route is a street from her door and a long run after it and the blocks are all one size. So the travel is 10.8 s in every city, the corners rounded off, and the whole shot from its first frame to her stepping out about 14.5 s with the fade, the rest and the door. With blocks two tiles deeper the way is 3587 px, 12 s. No cap is built; the player asked for none.

**What reads the shot's length asks the shot**, which works it out once from the day's way: the ground kept free of cars and the door. A test and a probe that gave the shot 12 and 14 seconds stopped before its end and give it more now.
