# The main road's traffic lights at real size: before and after

**Claim.** The main road's traffic lights are drawn from the modelled pictures `signal_<way>_<state>` of
`art/illustrated/street-fixtures/`, 72 px high in place of 42, each with the long shadow `signal_<way>` in place
of the oval, and each lamp shows what `TrafficSignals` gives its arm as before. The pictures show the same
junction, her beside the head at its north-east corner, in each of the four phases of the cycle, by day and
at dusk, before and after, and the lights dark in the blackout.

**Limits.** One seed and one junction (`--spawn signal`), one frame to a cell: the pictures say how a head and its
shadow look, not how they sort against a crowd in motion. The phase of each cell is held for the whole run so that
the four phases can be shown at one place and time: a local, uncommitted change to `TrafficSignals._phase_of()` made
it answer the phase named by an environment variable. The change is in no commit, and the lamps' phases are
`TrafficLight._lamp()`'s as on `main`. "Dusk" is the daylight of the last second of a day shortened to 12 s
(`--day-length 12`), which is close to the full `Palette.LIGHT_DUSK`, the darkest light an ordinary day gets (`City.set_daylight()` runs from `LIGHT_MIDDAY` at dawn to it at the day's end). The screen draws the world at twice its size, so a 72 px head stands 144 px high here.

**How.** From the commit below, `tools/shot.sh <png> 4 --seed 4242 --spawn signal --invincible --no-save` for
day and `tools/shot.sh <png> 11.3 --seed 4242 --spawn signal --no-save --day-length 12` for dusk, each with the
phase held (0 the main road green, 1 its amber, 2 the side street green, 3 the side street's amber), and
`--blackout` added for the dark one; the "before" cells are the same commit with `src/city/traffic_light.gd` and
`src/city/traffic_light_drawer.gd` as `main` has them (`5f5546140`). The cells are cropped to 800 by 630 px of the 1280 by 720 frame (no debug readout) and joined with Pillow; the zoom
sheets are 140 by 195 px of the screen round each head, enlarged twice with nearest neighbour. Revision: `c9663d13b451579ce9f449c02076036f0ff86384`, and `refs/pull/2468/head` for the pull request that carries these files.

| File | What it shows |
|---|---|
| `before-day.png`, `after-day.png`, `before-dusk.png`, `after-dusk.png` | A 2 by 2 sheet, left to right and top to bottom the phases 0, 1, 2, 3 |
| `before-zoom.png`, `after-zoom.png` | The four heads of the junction (the one facing down the screen, the two edge-on, the one showing its back), one phase to a row, in the order 0, 1, 2, 3 from the top, enlarged |
| `before-her-beside-one.png`, `after-her-beside-one.png` | The side street's green (phase 2), 960 by 660 px of the 1280 by 720 frame; she stands two tiles (64 px) east of the edge-on head's pole with a walker between them, so the pair shows her height beside the head's and not her at a post |
| `after-blackout.png` | The same junction with `--blackout`: every head with its lenses unlit |

- Footprint: 10 files: this README and the nine pictures.
