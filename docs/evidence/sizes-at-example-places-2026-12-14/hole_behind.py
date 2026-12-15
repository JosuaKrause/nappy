"""Renders the sewer crew's repair van with the hole it works at behind it, along the street, and not beside it.

    blender --background --factory-startup --python hole_behind.py -- --out DIR

The van, the site, the light and the sizes are those of `sized.py` (`how-big-the-vehicles-are-2026-12-14`) and of the
repair van's own script; here only the places of the things change: the hole is in the van's middle line behind its rear
doors, the cover, the coil and the cones lie behind the hole, and the thin hose runs off the reel in the van's back into
it. The fat hose is left on its reel in the side. Real size, from behind, the one view a street running up shows.
"""

import sys
import types
from pathlib import Path

sys.dont_write_bytecode = True
SIZED = Path(__file__).resolve().parent.parent / "how-big-the-vehicles-are-2026-12-14" / "sized.py"
sized = types.ModuleType("sized")
sized.__file__ = str(SIZED)
exec(compile(SIZED.read_text(encoding="utf-8").removesuffix("main()\n"), str(SIZED), "exec"), sized.__dict__)
bpy, loaded = sized.bpy, sized.script
BEHIND = 13.0  # from the rear of the van to the middle of the hole, at today's size


def script(path, name, *rest):
    """The repair van's script with the hole's place and the canvas of the longer model."""
    module = loaded(path, name, *rest)
    if name == "repair_van":
        module.SITE = (module.REAR - BEHIND, 0.0, 0.0)
        heading, wide, _high, empty = module.CANVASES["north"]
        module.CANVASES["north"] = (heading, wide, 72, empty)
        module.build = lambda: build(module)
    return module


def build(sewer):
    site, car = sewer.site, sewer.car
    bpy.data.collections.new(car.UNLINED)
    root = bpy.data.objects.new("repair van", None)
    bpy.context.collection.objects.link(root)
    made = sewer.Van(root, (0.0, 0.0, 0.0))
    for part in (sewer.bodies, sewer.roof, sewer.cab, sewer.flanks, sewer.bay, sewer.room, sewer.ends):
        part(made)
    place = site.Place(root, sewer.SITE)
    site.hole(place)
    site.rungs(place, 285.0)
    site.round_rail(place, 135.0, 200.0)
    site.barrier(place)
    way = sized.math.radians(135.0)
    stands = (sewer.SITE[0] - 1.9 * sized.math.cos(way), sewer.SITE[1] - 1.9 * sized.math.sin(way), 0.0)
    site.worker(site.Place(root, stands, 135.0))
    site.cover(place, (-14.0, 4.6))
    site.coil(place, (-14.0, -6.0), "3c3f46", wide=3.8)
    for spot in ((-20.0, 0.0), (-9.0, -10.0), (-9.0, 10.0)):
        site.cone(place, spot)
    rear, deck, hole = sewer.REAR, sewer.DECK, sewer.SITE
    path = [
        (rear + 3.2, 4.0, deck + 4.0),
        (rear + 1.0, 4.0, deck + 1.6),
        (rear - 1.4, 3.8, deck - 0.4),
        (rear - 3.4, 3.2, 2.4),
        (rear - 4.6, 2.8, 1.0),
        (hole[0] + 4.0, 1.8, 1.0),
        (hole[0] + 2.6, 1.2, -3.0),
        (hole[0] + 2.2, 1.0, -9.0),
    ]
    site.Place(root).pipe("wash_hose", sewer.site.smooth(path, 9), 0.85, car.material("wash", "3c3f46"))
    site.rimmed(root, site.STANDING | {"leaf", "sewer_pipe", "vent", "beacon", "wash_hose", "mirror"})
    return root


sized.script = script
given = sys.argv[sys.argv.index("--") + 1 :]
sys.argv = [
    *sys.argv[: sys.argv.index("--") + 1],
    "--vehicle",
    "repair_van",
    "--size",
    "1.90",
    "--view",
    "north",
    *given,
]
sized.main()
