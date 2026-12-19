# How a parked van fills its sidewalk

Pictures for a decision in the queue entry `docs/todo/2026-12-14-golden-pelican/`: on a street running across the screen a parked van
leaves a strip of its sidewalk empty on both sides, and the road looks narrow (inbox #2419). Nothing in the game changes.

| Picture | What it shows |
|---|---|
| `0-and-c.png` | One junction, as planned now and with the vehicles' ground drawn as long up the screen as the streets are |

`deeper.py` renders the vehicles of C, `models/` has them, `ways.py` puts the pictures together.

## Make them again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made from main at
772757e4b64520b063c752d073571b05c7c6bf68.

```bash
here=docs/evidence/golden-pelican-a-van-fills-its-sidewalk-2026-12-19
for vehicle in car delivery_van; do
  blender --background --factory-startup --python-exit-code 1 --python $here/deeper.py -- \
    --vehicle $vehicle --size 1.9 --out DIR/$vehicle
  docs/evidence/how-big-the-vehicles-are-2026-12-14/keep.sh DIR/$vehicle $here/models/1.90/$vehicle
done
uv run python $here/ways.py
```
