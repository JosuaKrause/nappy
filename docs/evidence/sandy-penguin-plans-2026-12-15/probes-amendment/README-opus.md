# The Opus side's probes for its answer to the amendment

Beside the draft's own (`README.md`). The Godot runs are on a copy of the draft's scratch tree (main at 7276d3441 with a
block of 10, the row rule, the apartment court 12 and the park at 36 tiles), outside the repository, headless, with its own
user folder (the three `XDG_*_HOME` variables), one run of this side at a time. Streets are main's six tiles in both directions.

| File | What it is | How it was run | Output |
|---|---|---|---|
| `t5_court_shapes.gd` | `t1_city_at_10.gd` with what a one-block court is to the game added: the calm areas a city has, how many of them the escape's planner counts, the parks each of its two ways passes, and how far from a chalk mark in a court's archway the robber can stand | copied to `tests/probes/`, then `COURT_WIDE=4 COURT_DEEP=4 COURT_KEEPS=3 tools/test.sh probes/t5_court_shapes.gd` and the other two shapes | `t5_court_4x2_rows4.out.txt` (the draft's court), `t5_court_6x2_rows4.out.txt`, `t5_court_4x4_rows3.out.txt` (this side's), `t5_today_block8.out.txt` (main's generator at a block of 8) |
| `t5_court_shapes.patch` | the copy's generator against main's for the square court: the draft's patch, the court's shape read from the environment, and the join of shallow pieces and the validation asked for the lot's own least rows. A probe, not the build. The runs of 4 by 2 and 6 by 2 had the join still at four rows, which is the same number for them | `diff -u` | |
| `t6_court_and_thumbs.py` | arithmetic: a court by its shape; the lower sidewalk against the rings and the thumbs; the repair van's site at a junction's corner; the start values of section 4 worked out again | `python3 -I t6_court_and_thumbs.py` | `t6_court_and_thumbs.out.txt` |
| the draft's `t2_numbers_at_10.py` | its section 7 over the lots of the city with square courts | `--lots t5_court_4x4_rows3.out.txt` | `t2_numbers_with_square_courts.out.txt` |
| the three suites | `test_generator`, `test_home_block`, `test_blocks` with the square court | `COURT_* tools/test.sh test_generator test_home_block test_blocks` | `t7_suites_court_4x4.out.txt` |

A first run of the square court, with the join of shallow pieces still asking for a neighbor of four rows, made a city on 14 of
40 seeds: an archway to the west or east leaves two rows and one beside it, and they may take their strip from a band of three.
With the join asking for the lot's own least rows it is 40 of 40.
