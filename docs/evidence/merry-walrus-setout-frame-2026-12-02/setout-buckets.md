| run | seed | tick | frame ms | rig ms | frame without rig ms | resistance ms | other buckets over 0.3 ms |
|---|---|---:|---:|---:|---:|---:|---|
| windowed/1-main | 4242 | 614 | 41.8 | 22.5 | 19.3 | 12.0 | process_rest 0.4, scenery 0.9, crowd 2.3, events 0.8, cues 0.6, render 1.5 |
| windowed/1-main | 1234 | 1204 | 35.4 | 21.5 | 13.9 | 5.9 | process_rest 0.5, crowd 2.1, events 1.3, cues 0.6, render 1.9, physics_tail 0.4, unit_draw 0.8 |
| windowed/2-change | 4242 | 614 | 36.5 | 22.6 | 13.9 | 6.5 | process_rest 0.4, scenery 0.9, crowd 2.3, events 0.8, cues 0.6, draw 0.3, render 1.5 |
| windowed/2-change | 1234 | 1204 | 35.6 | 21.3 | 14.3 | 5.0 | process_rest 0.4, crowd 2.1, events 1.3, cues 0.5, render 1.8, physics_tail 0.4, unit_draw 2.3 |
| windowed/3-change | 4242 | 614 | 38.6 | 23.9 | 14.7 | 8.0 | process_rest 0.4, crowd 2.6, events 0.9, cues 0.6, render 1.4 |
| windowed/3-change | 1234 | 1204 | 35.5 | 21.1 | 14.4 | 5.0 | process_rest 0.5, crowd 2.1, events 1.3, cues 0.5, render 1.8, physics_tail 0.4, unit_draw 2.2 |
| windowed/4-main | 4242 | 614 | 42.3 | 22.5 | 19.8 | 13.5 | process_rest 0.4, crowd 2.4, events 0.8, cues 0.6, render 1.4 |
| windowed/4-main | 1234 | 1204 | 34.7 | 21.1 | 13.6 | 5.8 | process_rest 0.5, crowd 2.0, events 1.3, cues 0.5, render 1.8, physics_tail 0.4, unit_draw 0.8 |
| windowed-seed67-after150/1-main | 67 | 2412 | 35.0 | 20.7 | 14.3 | 6.3 | process_rest 0.5, scenery 0.8, crowd 2.2, events 1.1, cues 0.7, render 1.9, physics_tail 0.5 |
| windowed-seed67-after150/2-change | 67 | 2412 | 32.5 | 20.4 | 12.1 | 5.0 | process_rest 0.5, crowd 2.1, events 1.0, cues 0.7, render 1.8, physics_tail 0.5 |
| windowed-seed67-after150/3-change | 67 | 2412 | 34.8 | 20.6 | 14.2 | 5.3 | physics_rest 0.3, process_rest 0.6, scenery 0.9, crowd 2.2, events 1.2, cues 0.7, render 2.1, physics_tail 0.6 |
| windowed-seed67-after150/4-main | 67 | 2412 | 36.5 | 21.4 | 15.2 | 6.3 | physics_rest 0.3, process_rest 0.6, scenery 0.9, crowd 2.3, events 1.2, cues 0.8, render 2.0, physics_tail 0.6 |