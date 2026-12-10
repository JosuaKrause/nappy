# Tally: the gates before and after the camera's move

Generated from the files beside it (`gates/before`, `gates/after`, `probes/before`, `probes/after`): a walk's bubbles are paired by walker and seed, and a bubble by its place in the walk's order when the order of the ids is the same on both sides; a walk whose order of ids changed is listed as such. A step of the probe is 0.1 s, so every second is a multiple of 0.1: a move of the camera's 6 px at a walk (0.07 s) shows as one step on some walks and none on others.

## Per run

| gate run | seeds | walks | walks with a bubble moved | dog walker's thought: second moved by (steps: walks) | the stall's thought: second moved by | walks where his thought's case or second moved | his noise over the walking decay (6.0 a second) before -> after, of the landed walks | walks whose order of bubbles changed | summary lines that differ |
|---|---|---|---|---|---|---|---|---|---|
| his1.5 | 1-150 | 150 | 145 | 0.0: 147 | 0.0: 84, 0.1: 58 | 1 | 149/149 -> 149/149 | 3 | 0 |
| his1.5 | 1000-1149 | 150 | 147 | 0.0: 146, 0.1: 1 | 0.0: 66, 0.1: 76 | 2 | 145/145 -> 145/145 | 3 | 1 |
| his1.5 | 1150-1299 | 150 | 147 | 0.0: 148 | 0.0: 66, 0.1: 74 | 1 | 147/147 -> 147/147 | 2 | 1 |
| stand2.0 | 1-150 | 150 | 146 | 0.0: 147 | 0.0: 84, 0.1: 58 | 1 | 73/149 -> 73/149 | 3 | 1 |
| stand2.0 | 1000-1149 | 150 | 147 | 0.0: 146, 0.1: 1 | 0.0: 66, 0.1: 76 | 2 | 74/148 -> 74/148 | 3 | 2 |
| stand2.0 | 1150-1299 | 150 | 148 | 0.0: 148 | 0.0: 66, 0.1: 74 | 1 | 76/148 -> 76/148 | 2 | 2 |
| day2 | 1-150 | 150 | 148 | - | 0.0: 2 | 0 | 0/0 -> 0/0 | 0 | 0 |
| day2 | 1000-1149 | 150 | 142 | - | - | 0 | 0/0 -> 0/0 | 0 | 0 |
| day2 | 1150-1299 | 150 | 141 | - | 0.0: 2 | 0 | 0/0 -> 0/0 | 0 | 0 |
| instant | 1-150 | 450 | 433 | 0.0: 438 | 0.0: 250, 0.1: 174 | 3 | 0/298 -> 0/298 | 12 | 0 |
| instant | 1000-1149 | 450 | 436 | 0.0: 434, 0.1: 3 | 0.0: 196, 0.1: 226 | 6 | 3/296 -> 3/296 | 13 | 4 |
| instant | 1150-1299 | 450 | 437 | 0.0: 439 | 0.0: 195, 0.1: 220 | 3 | 1/296 -> 1/296 | 11 | 3 |

A "walk" of the `instant` runs counts each of the three walkers (LINE, CROSSING, HIS) once per seed; "over the decay" is read from `REACHPEAK` of the walkers that landed.

## Walks where his thought (the dog walker's) moved in case or second

- LINE 27: {"kind":"keep_away","at":10} -> {"kind":"keep_away","at":8.9}
- CROSSING 27: {"kind":"keep_away","at":10} -> {"kind":"keep_away","at":8.9}
- HIS 27: {"kind":"keep_away","at":10} -> {"kind":"keep_away","at":8.9}
- LINE 1129: {"kind":"keep_away","at":9.4} -> {"kind":"cross","at":8.9}
- CROSSING 1129: {"kind":"keep_away","at":9.4} -> {"kind":"cross","at":8.9}
- HIS 1129: {"kind":"keep_away","at":9.4} -> {"kind":"cross","at":8.9}
- LINE 1133: {"kind":"keep_away","at":5.8} -> {"kind":"keep_away","at":5.9}
- CROSSING 1133: {"kind":"keep_away","at":5.8} -> {"kind":"keep_away","at":5.9}
- HIS 1133: {"kind":"keep_away","at":5.8} -> {"kind":"keep_away","at":5.9}
- LINE 1279: {"kind":"keep_away","at":9.9} -> {"kind":"cross","at":9.9}
- CROSSING 1279: {"kind":"keep_away","at":9.9} -> {"kind":"cross","at":9.9}
- HIS 1279: {"kind":"keep_away","at":9.9} -> {"kind":"cross","at":9.9}

## Walks whose order of bubbles changed (instant runs, a seed once per walker)

- seed 15 (LINE): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-  ->  fine_far/market_stall,cross/dog_walker,keep_away/leaf_blower,between/homeless_yeller,way_to_park/-/-
- seed 20 (LINE, CROSSING, HIS): fine_far/market_stall,cross/dog_walker,way_to_park/-/-,keep_away/leaf_blower  ->  fine_far/market_stall,cross/dog_walker,keep_away/leaf_blower,way_to_park/-/-
- seed 27 (LINE, CROSSING, HIS): fine_far/market_stall,fine_room/cafe_tables,keep_away/dog_walker,between/homeless_yeller,way_to_park/-/-  ->  fine_far/market_stall,keep_away/dog_walker,keep_away/leaf_blower,between/homeless_yeller,way_to_park/-/-
- seed 88 (LINE, CROSSING, HIS): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-,keep_away/leaf_blower  ->  fine_far/market_stall,cross/dog_walker,between/homeless_yeller,keep_away/leaf_blower,way_to_park/-/-
- seed 141 (LINE, HIS): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-  ->  fine_far/market_stall,cross/dog_walker,keep_away/leaf_blower,between/homeless_yeller,way_to_park/-/-
- seed 1030 (LINE, CROSSING, HIS): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-,keep_away/leaf_blower  ->  fine_far/market_stall,cross/dog_walker,between/homeless_yeller,keep_away/leaf_blower,way_to_park/-/-
- seed 1049 (LINE, CROSSING, HIS): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-,keep_away/leaf_blower  ->  fine_far/market_stall,cross/dog_walker,between/homeless_yeller,keep_away/leaf_blower,way_to_park/-/-
- seed 1086 (LINE, HIS): fine_far/market_stall,between/homeless_yeller,cross/dog_walker,cross/leaf_blower,way_to_park/-/-  ->  fine_far/market_stall,between/homeless_yeller,cross/dog_walker,keep_away/leaf_blower,way_to_park/-/-
- seed 1129 (LINE, CROSSING, HIS): fine_far/market_stall,keep_away/dog_walker,between/homeless_yeller,way_to_park/-/-  ->  fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-
- seed 1131 (LINE, HIS): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-  ->  fine_far/market_stall,cross/dog_walker,keep_away/leaf_blower,between/homeless_yeller,way_to_park/-/-
- seed 1166 (LINE, HIS): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-  ->  fine_far/market_stall,cross/dog_walker,keep_away/leaf_blower,between/homeless_yeller,way_to_park/-/-
- seed 1190 (LINE, HIS): fine_far/market_stall,cross/dog_walker,cross/leaf_blower,between/homeless_yeller,way_to_park/-/-  ->  fine_far/market_stall,cross/dog_walker,keep_away/leaf_blower,between/homeless_yeller,way_to_park/-/-
- seed 1223 (LINE): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-  ->  fine_far/market_stall,cross/dog_walker,keep_away/leaf_blower,between/homeless_yeller,way_to_park/-/-
- seed 1279 (LINE, CROSSING, HIS): keep_away/leaf_blower,fine_room/market_stall,keep_away/dog_walker,between/homeless_yeller,fine_room/cafe_tables,way_to_park/-/-  ->  keep_away/leaf_blower,fine_room/market_stall,cross/dog_walker,between/homeless_yeller,fine_room/cafe_tables,way_to_park/-/-
- seed 1296 (LINE, CROSSING, HIS): fine_far/market_stall,cross/dog_walker,between/homeless_yeller,way_to_park/-/-,keep_away/leaf_blower  ->  fine_far/market_stall,cross/dog_walker,between/homeless_yeller,keep_away/leaf_blower,way_to_park/-/-

## Probe `curly_puffin_sight.gd` (first sight of every thing along day 1's walk, six seeds and the city suites')

- Sights parsed: 1714 before, 1703 after; paired within a seed and row by the sorted times: 1661; unchanged 631, later by 0.1 s 1027, later by 1.5 s 2 (4462's alley mouse), later by 4.8 s 1 (4524's construction).
- Seed-and-row groups with a different number of sights: 10 (71808/scaffolding: 15 -> 13; 4462/squirrels: 2 -> 1; 4493/market_stall: 4 -> 3; 5178/cafe_tables: 3 -> 2; 5204/cafe_tables: 4 -> 3; 5217/cafe_tables: 4 -> 3; 5230/market_stall: 6 -> 5; 5230/squirrels: 2 -> 1; 5243/scaffolding: 9 -> 8; 5295/cafe_tables: 4 -> 3); each is a thing she had seen at an edge of the view that the 6 px of lead no longer shows.
- The 34 `DOGWALKER` lines (created, first in sight, whole sight, nearest approach, lead to it) are identical before and after.
