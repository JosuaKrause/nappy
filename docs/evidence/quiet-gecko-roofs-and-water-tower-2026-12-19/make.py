"""Renders the parts of the roofs' family, each a picture of its own, and the shadow of each.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python make.py -- \
        --out DIR [--fine DIR] [--only NAME ...] [--samples N] [--card]

For each part DIR gets NAME.png at the game's size, and with `--fine FOLDER` FOLDER/NAME.png, eight times finer.
`parts.json` in DIR has for a thing that stands on a roof where the middle of its foot is on its picture, the ground
its foot covers, and its shadow: the outlines round it and the gaps in them, in pixels from the middle of its foot.
"""

import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import bench  # noqa: E402
import kit  # noqa: E402
import roof  # noqa: E402
import things  # noqa: E402
from bench import S  # noqa: E402
from drawing import Picture, save, smaller  # noqa: E402
from houses import burnt_colors  # noqa: E402

THINGS = {
    "water_tower": things.WaterTower,
    "chimney": things.Chimney,
    "chimney_small": lambda s: things.Chimney(s, 2, 22.0, 15.0, 25.0, 8),
    "skylight_long": things.LongSkylight,
    "skylight_small": things.PyramidSkylight,
    "stair_house": things.StairHouse,
    "air_handler": things.AirHandler,
    "condenser": things.Condenser,
    "blower_a": things.Blower,
    "blower_b": lambda s: things.Blower(s, 0.52),
    "mushroom": things.Mushroom,
    "flues": things.Flues,
    "pipe_run": things.PipeRun,
}


def burnt(build, **how):
    """A thing after a fire: no glass, no lamp, its colors gone to soot."""

    def after(scene):
        build(scene, **how)
        kit.recolored(scene, lambda color, kind: None if kind in ("glass", "glow") else (color, kind),
                      kinds=("glass", "glow"))  # fmt: skip
        del scene.lamps[:]
        burnt_colors(scene, share=0.6)

    return after


BURNT = {
    "chimney_burnt": burnt(things.Chimney),
    "skylight_long_burnt": burnt(things.LongSkylight, broken=True),
    "skylight_small_burnt": burnt(things.PyramidSkylight, broken=True),
    "stair_house_burnt": burnt(things.StairHouse),
    "mushroom_burnt": burnt(things.Mushroom),
    "water_tower_burnt": burnt(things.WaterTower),
}
EDGES = {
    "edge_north": lambda s: roof.north(s),
    "edge_south": lambda s: roof.south(s),
    "edge_west": lambda s: roof.side(s, True),
    "edge_east": lambda s: roof.side(s, False),
    "edge_north_burnt": lambda s: roof.north(s, True),
    "edge_south_burnt": lambda s: roof.south(s, True),
    "edge_west_burnt": lambda s: roof.side(s, True, True),
    "edge_east_burnt": lambda s: roof.side(s, False, True),
    "inner_north_west": lambda s: roof.inner(s, True, True),
    "inner_north_east": lambda s: roof.inner(s, False, True),
    "inner_south_west": lambda s: roof.inner(s, True, False),
    "inner_south_east": lambda s: roof.inner(s, False, False),
}
SURFACE = (256, 256)


def foot(scene):
    """The ground a thing's foot covers, in pixels of the picture: what of it is lower than 3 units."""
    low = [(x, y) for (_t, _c, _s, kind), (points, _f) in scene.parts.items() if kind != "ground"
           for x, y, z in points if -0.5 <= z < 3.0]  # fmt: skip
    xs, ys = zip(*low, strict=True)
    return [round(v, 1) for v in (min(xs), -max(ys) * S, max(xs), -min(ys) * S)]


def duct(links, scratch, samples):
    """A tile of duct, what lies beyond its north and south edges cut away."""
    scene = things.made(lambda s: things.Duct(s, links))
    size = (-16, -18, (32, 18 + 36))
    _small, fine, at, northing = bench.thing_picture(scene, scratch, samples, size)
    reach = things.Duct.REACH - 0.1
    cut = ((northing < -reach) & bool(links & things.SOUTH)) | ((northing > reach) & bool(links & things.NORTH))
    fine[cut] = 0.0
    return smaller(fine), fine, at


def duct_shadow(links, scratch):
    """The shadow of a tile of duct: of its run inside the tile alone."""
    scene = bench.Scene()
    h, low, high, r = things.Duct.HALF, things.Duct.LOW, things.Duct.HIGH, things.Duct.REACH
    scene.box((-16 if links & 1 else -h, -h, low), (16 if links & 2 else h, h, high), "ffffff")
    scene.box((-h, -r if links & 4 else -h, low), (h, r if links & 8 else h, high), "ffffff")
    return bench.shadow(scene, scratch)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the parts go to")
    parser.add_argument("--fine", type=Path, help="a folder for the same eight times finer")
    parser.add_argument("--only", nargs="*", help="these parts alone")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    kit.Rendered.CARD = options.card
    ducts = {f"duct_{n:02d}": n for n in range(1, 16)}
    stand = THINGS | BURNT
    names = ["surface", "surface_burnt", "hole_burnt", *EDGES, *stand, *ducts]
    unknown = set(options.only or ()) - set(names)
    if unknown:
        parser.error(f"no such part: {', '.join(sorted(unknown))}")
    wanted = [n for n in names if not options.only or n in options.only]
    options.out.mkdir(parents=True, exist_ok=True)
    if options.fine:
        options.fine.mkdir(parents=True, exist_ok=True)
    listed = options.out / "parts.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for name in wanted:
        fine = None
        if name in ("surface", "surface_burnt"):
            scene = roof.covering(name.endswith("burnt"), 7)
            renders = bench.Rendered(scene, bench.Scene(), 0, 0, SURFACE, options.out)
            small = smaller(Picture(renders, options.samples).fine)
        elif name in EDGES:
            small = bench.piece_picture(things.made(EDGES[name]), options.out, options.samples)
        elif name in ducts:
            small, fine, at = duct(ducts[name], options.out, options.samples)
            table[name] = {"foot": at, "shadow": duct_shadow(ducts[name], options.out)}
        else:
            scene = things.made(roof.burnt_hole if name == "hole_burnt" else stand[name])
            size = (-46, -24, (92, 48)) if name == "hole_burnt" else None
            small, fine, at, _northing = bench.thing_picture(scene, options.out, options.samples, size)
            table[name] = {"foot": at}
            if name != "hole_burnt":
                table[name] |= {"covers": foot(scene), "shadow": bench.shadow(scene, options.out)}
        save(small, options.out / f"{name}.png")
        if options.fine and fine is not None:
            save(fine, options.fine / f"{name}.png")
        print("made", name, small.shape[1], small.shape[0], flush=True)
    ordered = {name: table[name] for name in names if name in table}
    listed.write_text(json.dumps(ordered, separators=(",", ":")).replace('},"', '},\n"') + "\n")


if __name__ == "__main__":
    main()
