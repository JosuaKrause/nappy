# A car stands over a precinct's paving

**What happens:** a car is placed, or put back in at the edge of the crowd's field, by the tile under its middle, so its nose or tail can stand a few px over a precinct's paving. One put back in facing the paving 1 px away, at cruising speed, drove 25 px into it on the player's streets (a precinct on the fifth street across, seed 1). On today's streets in the same minute one car stood over the paving's edge outside a turn.

**What it should do:** a car is placed and put back only where its whole body is on road, with room to stop before a precinct. **Files:** `src/crowd/crowd.gd` (placing and putting back), `car_strategy.gd`; the suites of the crowd's streets. **Waits for:** golden-pelican's item a-car-that-speeds-up-warns-her-in-time and the entry pebbly-gecko, for their files. **Check:** a car put back at the field's edge before a precinct, both widths; over several crowds no part of a car on paving. **crowd-traffic** governs the files.
