#!/usr/bin/env python3
"""Renders the modelled families again from their Blender models, installs the game's pictures and bakes the sheets.

The table below (`FAMILIES`) is the one place that says which script makes which family: each family's scripts stay
in the records under `docs/evidence/` and are run from there, never edited. Run it as `tools/render-models.sh`.

Every family goes the same way. Its steps run into a scratch folder; the files a `Take` names, and the entries of
`long-shadows/shadows.json` an `Entry` names, are put together there as a small copy of `art/illustrated/`; that copy
is compared with what is installed (`--check`) or installed (the default). A picture no further from the installed one
than a renderer's own noise (`NOISE_PIXELS`, `NOISE_LEVELS`) counts as the same and is named. A step two families share
runs once per call.
The camera, the canvas and the ground point are each script's own: none of them takes one as an argument.
"""

from __future__ import annotations

import argparse
import filecmp
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from collections.abc import Sequence
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageChops

ROOT = Path(__file__).resolve().parent.parent
ART = Path("art/illustrated")
SHADOWS_JSON = "long-shadows/shadows.json"
EVIDENCE = "docs/evidence"
# What two renders of one model may differ by, of any family: a graphics card leaves a pixel or two one step apart.
NOISE_PIXELS, NOISE_LEVELS = 5, 1


@dataclass(frozen=True)
class Blender:
    """A script of a record, run by Blender with no window. `card` says it takes `--card` and that its installed
    pictures were rendered with it, on the graphics card; the processor's render differs from them."""

    script: str
    args: tuple[str, ...] = ()
    card: bool = False


@dataclass(frozen=True)
class Python:
    """A script of a record, run by this environment's Python, or by `uv` with `packages` where it pins one."""

    script: str
    args: tuple[str, ...] = ()
    packages: tuple[str, ...] = ()


@dataclass(frozen=True)
class Shell:
    """One of the repository's own tools, or a record's shell script. An argument with a `*` is expanded."""

    script: str
    args: tuple[str, ...] = ()


Step = Blender | Python | Shell


@dataclass(frozen=True)
class Take:
    """The files of the scratch folder that are the game's pictures: a glob under it, the folder under
    `art/illustrated/` they go to, and `rename`, pairs of a pattern and its replacement applied to each name."""

    source: str
    into: str
    rename: tuple[tuple[str, str], ...] = ()


@dataclass(frozen=True)
class Entry:
    """One entry of a JSON file a step wrote (a shadow's canvas and ground point), put into the game's
    `shadows.json` under `as_key`."""

    source: str
    key: str
    as_key: str


@dataclass(frozen=True)
class Table:
    """A file of numbers a step wrote beside its pictures (where a hand is in each of them) that the game reads, and
    its path in the repository, which is no picture's: `art/` is in no build."""

    source: str
    path: str


@dataclass(frozen=True)
class Family:
    """One modelled family: what makes it, and `owns`, the globs under `art/illustrated/` of the files it holds."""

    name: str
    holds: str
    steps: tuple[Step, ...]
    takes: tuple[Take, ...]
    owns: tuple[str, ...]
    entries: tuple[Entry, ...] = ()
    tables: tuple[Table, ...] = ()


def _record(folder: str, script: str) -> str:
    return f"{EVIDENCE}/{folder}/{script}"


def _out(name: str) -> tuple[str, str]:
    return ("--out", "{work}/" + name)


HOUSE_FALLS = "curly-walrus-the-fallen-house-front-2026-12-25"
# Every picture on the light wall (6) and on the dark one (7), which its bricks are told from the rest of it by.
FALLEN_FRONTS = (
    *(f"heap_front_{side}_{wall}" for wall in (6, 7) for side in ("north", "south", "west", "east")),
    *(f"gap_front_{side}_{wall}" for wall in (6, 7) for side in ("north", "west", "east")),
    *(f"gap_front_{side}_{wall}_torn" for wall in (6, 7) for side in ("west", "east")),
    *(f"open_front_{floors}_{wall}" for wall in (6, 7) for floors in (1, 2, 3)),
    *(f"window_{which}" for which in "abc"),
)
LEAF_BLOWER = "curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24"
ROADBLOCKS = "curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24"
ARMY_AND_BOOM = "curly-walrus-the-army-barriers-and-the-boom-2026-12-24"
GARBAGE = "curly-walrus-garbage-sacks-and-litter-2026-12-24"
PARK_THINGS = "sandy-penguin-the-parks-things-as-pictures-2026-12-22"
PLAYGROUND = "minty-ibis-the-playground-floor-2026-12-23"
# Both floors a playground may have and the mat at a slide's end. That script makes a second color for poured rubber,
# which is not the game's.
PLAY_FLOORS = (
    *("play_poured", "play_tiles", "play_tile_light", "play_mat"),
    *(f"play_edge_{side}" for side in "nsew"),
)
CAR_CRASH = "sunny-trout-the-crash-in-the-game-2026-12-24"
# `blue_driver_north-south_0.png` is `up_blue_000.png` in the game: the kind of street, who, and which picture.
CRASH_PEOPLE = (
    ("_driver", ""),
    (r"^(\w+)_north-south_(\d)\.png$", r"up_\1_00\2.png"),
    (r"^(\w+)_east-west_(\d)\.png$", r"across_\1_00\2.png"),
)
# What lies on the road is flat and casts nothing, so its shadow is not taken.
CRASH_CARS = ((r"^crash_", ""), (r"_steam_(\d\d)\.png$", r"_steam_0\1.png"))
FLASHING = "lilac-lemur-flashing-lights-2026-12-22"
HEADS = "golden-magpie-front-diagonals-2026-12-14"
BETWEEN = "polite-raven-sixteen-ways-2026-12-26"
PARENTS_GAME = "golden-magpie-parents-in-game-2026-12-14"
# The mother, the father and the stroller are cut from one another's renders by one script, so each of the three
# families runs all of these. That script makes a walk of 8 pictures; the last three steps render the game's, of 32,
# and put it over them: the only pictures of the parents that the later record replaces.
WALK_IN_32 = ("--gait", "walk", "--frames", "32")
STANDS_AND_RUNS = ("--gait", "stand", "--gait", "run")
PARENTS_STEPS: tuple[Step, ...] = (
    Blender(_record("amber-tapir-her-torso-upright-2026-12-15", "upright.py"), _out("her")),
    Blender(_record(HEADS, "his.py"), _out("him")),
    Blender(_record(PARENTS_GAME, "strollers.py"), _out("strollers")),
    Python(
        _record(PARENTS_GAME, "pictures.py"),
        ("--her", "{work}/her", "--him", "{work}/him", "--strollers", "{work}/strollers", *_out("parents")),
    ),
    Blender(_record("amber-tapir-her-torso-upright-2026-12-15", "upright.py"), (*_out("her-walk"), *WALK_IN_32)),
    Blender(_record(HEADS, "his.py"), (*_out("him-walk"), *WALK_IN_32)),
    Python(
        _record("leafy-stork-parents-walk-in-32-2026-12-21", "walk_pictures.py"),
        ("--her", "{work}/her-walk", "--him", "{work}/him-walk", *_out("parents")),
    ),
    # The eight ways between those eight: the parent who pushes and the stroller are drawn in sixteen.
    Blender(_record(BETWEEN, "between.py"), ("--of", "stroller", *_out("between/strollers"))),
    Blender(_record(BETWEEN, "between.py"), ("--of", "her", *_out("between/her"), *STANDS_AND_RUNS)),
    Blender(_record(BETWEEN, "between.py"), ("--of", "him", *_out("between/him"), *STANDS_AND_RUNS)),
    Blender(_record(BETWEEN, "between.py"), ("--of", "her", *_out("between/her-walk"), *WALK_IN_32)),
    Blender(_record(BETWEEN, "between.py"), ("--of", "him", *_out("between/him-walk"), *WALK_IN_32)),
    Python(
        _record(BETWEEN, "pictures.py"),
        (
            *("--her", "{work}/between/her", "--him", "{work}/between/him"),
            *("--her-walk", "{work}/between/her-walk", "--him-walk", "{work}/between/him-walk"),
            *("--strollers", "{work}/between/strollers", *_out("parents")),
        ),
    ),
)


def _parent(name: str, holds: str) -> Family:
    return Family(name, holds, PARENTS_STEPS, (Take(f"parents/{name}/*.png", name),), (f"{name}/*.png",))


CARRYING = "golden-magpie-parents-carrying-the-baby-2026-12-24"


def _parent_carrying(name: str) -> Family:
    """One script makes the game's pictures of both parents at one height, so each family renders both."""
    return Family(
        f"{name}-carrying",
        f"the {name} carrying the baby in the escape",
        (
            *(
                Blender(_record(CARRYING, "carry.py"), ("--who", who, *_out(f"carrying/{who}")))
                for who in ("mother", "father")
            ),
            Python(_record(CARRYING, "pictures.py"), ("--made", "{work}/carrying", *_out("parents-carrying"))),
        ),
        (Take(f"parents-carrying/{name}-carrying/*.png", f"{name}-carrying"),),
        (f"{name}-carrying/*.png",),
    )


def _figure(name: str, holds: str, folder: str, also: tuple[Step, ...] = (), takes: tuple[Take, ...] = ()) -> Family:
    """The policeman, the guard and the robber: his own script renders pictures and shadows in the game's layout, his
    walks in 8 pictures, the later record's puts the game's walks, of 32 with 16 shadows, over those, and the last
    stands him with a small motion. `also` and `takes` are what a further record adds to him."""
    return Family(
        name,
        holds,
        (
            Blender(_record(folder, "render.py"), _out(name)),
            Blender(
                _record("leafy-stork-men-walk-in-32-2026-12-21", "render.py"),
                ("--man", name, "--only", "pictures", *_out(name)),
            ),
            Blender(
                _record("jolly-penguin-the-guards-who-stand-2026-12-25", "stands.py"),
                ("--man", name, *_out(name)),
            ),
            *also,
        ),
        (Take(f"{name}/{name}/*.png", name), Take(f"{name}/long-shadows/{name}_*.png", "long-shadows"), *takes),
        (f"{name}/*.png", f"long-shadows/{name}_*.png"),
    )


DOGS = "curly-walrus-the-dogs-and-the-dog-walker-2026-12-24"


def _dog(name: str, holds: str) -> Family:
    """The man who walks his dog, or one of the three dogs: one script renders all four on one canvas, and
    one cuts them to the game's."""
    return Family(
        name,
        holds,
        (
            Blender(_record(DOGS, "render.py"), _out("dogs")),
            Python(_record(DOGS, "pack.py"), ("--from", "{work}/dogs", "--game", "{work}/dogs-cut")),
        ),
        (Take(f"dogs-cut/{name}/*.png", name), Take(f"dogs-cut/long-shadows/{name}_*.png", "long-shadows")),
        (f"{name}/*.png", f"long-shadows/{name}_*.png"),
    )


WHEELS = _record("busy-koala-wheels-with-spokes-2026-12-14", "wheels.py")
# Every modelled vehicle at 1.9 times the size it was made at, its real size beside people.
CROWD_CARS = _record("art-real-size-moving-vehicles-2026-12-15", "render.py")
# The wheels' first step is installed under the plain name.
FIRST_WHEELS = (r"_wheels_0\.png$", "_wheels.png")

POLES = "silver-elk-police-drop-the-poles-2026-12-22"

FIRE = "burning-building-fire-2026-12-14"
ESCAPE_ROOMS = "curly-walrus-escape-hallways-and-stairwell-2026-12-24"
ESCAPE_BASEMENT = "curly-walrus-escape-basement-2026-12-24"
FRONT_FIRE = "crisp-toad-the-fire-in-the-new-fronts-2026-12-22"
# The two burnt fronts of a tile a bay that `drawn.py` and `parts.py` draw over, which the game does not draw.
FIRE_DRAWINGS = ("--art", f"{EVIDENCE}/quiet-koala-fire-flat-bars-2026-12-23/drawings")


def _burn(scene: str) -> Blender:
    return Blender(_record(FIRE, "simulate.py"), ("--scene", scene, *_out("fire-seen")))


def _fire(script: str, *args: str) -> Python:
    return Python(_record(FIRE, script), args, ("numpy==2.3.5",))


def _preview(out: str, svgs: str) -> Shell:
    return Shell("tools/svg-preview.sh", ("--scale", "1", "--out", "{work}/" + out, svgs))


FURNITURE = "sandy-penguin-the-streets-furniture-2026-12-19"
CURBSIDE = "sandy-penguin-mailbox-and-hydrants-2026-12-19"
BINS = "spotted-stork-the-bin-filling-2026-12-20"

WAYS4 = ("south", "east", "north", "west")
FURNITURE_THINGS = (
    *(f"street_lamp_{way}{lit}" for way in WAYS4 for lit in ("", "_lit")),
    *(f"signal_{way}_{lamp}" for way in ("south", "east", "west") for lamp in ("dark", "red", "amber", "green")),
    "signal_north_dark",
    *(f"walk_{way}_{lamp}" for way in ("south", "east", "west") for lamp in ("dark", "stop", "walk")),
    "walk_north_dark",
)
CURB_THINGS = (
    *(f"{thing}_{way}" for thing in ("bicycle", "hydrant", "mailbox", "news_boxes", "relay_box") for way in WAYS4),
    "bike_stand_across",
    "bike_stand_up",
    "post",
)
BIN_THINGS = (
    "bin_empty",
    "bin_half",
    "bin_full",
    *(f"bin_{kind}_{lay}" for kind in ("over", "trash") for lay in "abc"),
)
SHADOWS_OF_FOUR_WAYS = (
    "street_lamp",
    "signal",
    "walk",
    "hydrant",
    "mailbox",
    "relay_box",
    "news_boxes",
    "bicycle",
)
FIXTURE_SHADOWS = (
    *(f"{thing}_{way}" for thing in SHADOWS_OF_FOUR_WAYS for way in WAYS4),
    "post",
    "bike_stand_across",
    "bike_stand_up",
    "bin",
    "bin_over_a",
    "bin_over_b",
    "bin_over_c",
)
# The entries of `shadows.json` the fixtures have; the light for people on foot is `walk_light` there.
FIXTURE_KINDS = (
    "street_lamp",
    "signal",
    "walk_light",
    "hydrant",
    "mailbox",
    "relay_box",
    "news_boxes",
    "bicycle",
    "post",
    "bike_stand",
    "bin",
)


FRONTS = "azure-lynx-all-the-fronts-2026-12-19"
GROUND = "sandy-penguin-the-ground-2026-12-19"
FRONTS_AS_PICTURES = "sandy-penguin-the-fronts-as-pictures-2026-12-22"
LOBBY = "her-lobby-behind-the-door-2026-12-23"
MOVING_ROOMS = "busy-goose-something-moves-in-the-rooms-2026-12-22"
# The windows that stand so for what moves in them alone, by the frame each is:
# a plain curtain along the tub, an open sash.
MOVING_WINDOWS = (
    ("shadow_0", "window_lit_bathroom_washing"),
    ("shadow_dark", "window_dark_bathroom_washing"),
    ("mirrored_shadow_0", "window_lit_bathroom_washing_mirrored"),
    ("mirrored_shadow_dark", "window_dark_bathroom_washing_mirrored"),
    ("draft_00", "window_lit_bedroom_airing"),
    ("draft_dark", "window_dark_bedroom_airing"),
    ("mirrored_draft_00", "window_lit_bedroom_airing_mirrored"),
    ("mirrored_draft_dark", "window_dark_bedroom_airing_mirrored"),
    ("straight_film_shelves_still", "window_lit_living_shelves_film"),
    ("straight_film_shelves_dark", "window_dark_living_shelves_film"),
    ("straight_film_doorway_still", "window_lit_living_doorway_film"),
    ("straight_film_doorway_dark", "window_dark_living_doorway_film"),
)
# What `moving.py` renders for them: the shadow's frames are laid on one another, so all of them.
MOVING_FRAMES = tuple(
    f"{bars}{frame}"
    for bars in ("", "barred_")
    for frame in ("shadow", "mirrored_shadow", *(frame for frame, _window in MOVING_WINDOWS if "shadow" not in frame))
)
WINDOW_ROOMS = "sandy-penguin-rooms-behind-the-windows-2026-12-22"
CAGES = "curly-marten-cages-round-the-cooling-machines-2026-12-22"
BOARDED_DOORS = "polite-moose-boarded-house-doors-2026-12-22"
CARVED_STONE = "sandy-penguin-carved-stone-on-public-buildings-2026-12-22"
SIGNS = ("sprout", "two_birds", "closed_eye")
SHEETS = ("leader", "rules", "curfew", "uniform", "wanted", "wanted_crossed")
COVERED = ("dark_cat", "dark_flowers", "lit_blind", "lit_shutters")
# The other light of those covered windows, and the shutters and the drawn curtains in the dark, as the same model as
# their lit pictures.
MORE_COVERED = ("dark_blind", "dark_shutters", "dark_drawn", "lit_cat", "lit_drawn", "lit_flowers")
# What one sees of the four rooms through their windows, each room both ways round.
VIEWS = (
    *(f"kitchen_{seen}" for seen in ("table", "refrigerator", "stove")),
    *(f"bathroom_{seen}" for seen in ("towels", "mirror", "shower")),
    *(f"living_{seen}" for seen in ("shelves", "doorway", "lamp", "books")),
    *(f"bedroom_{seen}" for seen in ("drawers", "bed")),
)
TALL_VIEWS = ("living_shelves", "living_doorway", "bedroom_drawers", "bedroom_bed")
MORE_WINDOWS = (
    *(f"window_{room}{bars}" for room in MORE_COVERED for bars in ("", "_bars")),
    *(
        f"window_{light}_{view}{way}{bars}"
        for view in VIEWS
        for way in ("", "_mirrored")
        for light in ("lit", "dark")
        for bars in ("", "_bars")
    ),
    *(f"window_tall_{light}_{view}" for view in TALL_VIEWS for light in ("lit", "dark")),
)
# The windows with a cooling machine, bare for an upper floor and in each cage of a ground floor, and the machine that
# goes through the wall.
COOLED = (
    *(f"window_{light}_cooler{end}" for light in ("dark", "lit") for end in ("", "_box", "_mesh", "_belly")),
    *(f"wall_cooler{cage}{burnt}" for cage in ("", "_caged") for burnt in ("", "_burnt")),
)
FRONT_SHOPS = (
    *(f"shop_{kind}{how}" for kind in ("bread", "grocer", "cafe", "pharmacy", "signs") for how in ("", "_board")),
    *(f"shop_{kind}_{how}" for kind in ("bread", "grocer", "cafe", "pharmacy", "signs") for how in ("shut", "boarded")),
    "shop_burnt",
)
FRONT_PARTS = (
    "bricks",
    *(f"door_{which}" for which in ("green", "black", "blue", "steel", "burnt")),
    "portico",
    *(f"window_{room}{bars}" for room in COVERED for bars in ("", "_bars")),
    *(f"window_{which}" for which in ("sealed", "tall_burnt")),
    *(f"window_burnt{end}" for end in ("", "_bars", "_top")),
    *(f"escape_{which}" for which in ("a", "b", "landing_a", "landing_b")),
    *(f"{strip}{end}" for strip in ("plinth", "pipe", "pipe_on") for end in ("", "_burnt")),
    *(f"{strip}{end}" for strip in ("course", "cornice") for end in ("", "_burnt_a", "_burnt_b")),
    *(f"poster_{sheet}" for sheet in SHEETS),
    *(f"sign_{sign}_{pair}_wall" for sign in SIGNS for pair in range(4)),
)
HER_FRONT = (
    *(f"her_garden_{side}" for side in ("west", "east")),
    *(f"her_door_{state}" for state in ("shut", "open", "sealed", "sealed_open")),
)
# What has a light in it but the windows, which have dark pictures of their own: each with its lamps off is NAME_dark.
UNLIT_SHOPS = tuple(name for name in FRONT_SHOPS if not name.endswith(("_shut", "_boarded", "_burnt")))
UNLIT_DOORS = tuple(f"door_{which}" for which in ("green", "black", "blue", "steel"))
UNLIT_HERS = tuple(name for name in HER_FRONT if name.startswith("her_door_"))
FRONT_REST = (
    *("window_burnt_top_bars", "window_tall_burnt_top", "portico_burnt", "portico_burnt_top", "edge"),
    *("window_boarded", "window_broken", "window_broken_bars"),
    *(f"poster_{sheet}_torn_{tear}" for sheet in SHEETS for tear in "abc"),
    *(f"sign_{sign}_{pair}_{on}" for on in ("shutter", "boards") for sign in SIGNS for pair in range(4)),
    *(f"sign_{sign}_{pair}_paper" for sign in (*SIGNS, "small_sprout") for pair in range(4)),
)
CARVED = (  # what is carved on the public buildings, each whole and burnt
    *(f"over_portico_{which}{end}" for which in ("ox", "eagle", "wreaths") for end in ("", "_burnt")),
    *(
        f"notched_{piece}{end}"
        for piece in ("side_west", "side_east", "back", "corner_west", "corner_east")
        for end in ("", "_burnt")
    ),
    *("notched", "notched_burnt_a", "notched_burnt_b"),
    *(f"{which}{end}" for which in ("head_visor", "head_ribbed", "lion") for end in ("", "_burnt")),
    *(f"gargoyle_{way}{end}" for way in ("west", "east") for end in ("", "_burnt")),
    *(f"{which}{end}" for which in ("pier", "pier_foot") for end in ("", "_burnt")),
)
FRONT_PRINTS = ("--today", "{work}/fronts-today")  # the game's drawings a sheet and a sign are printed with


def _named(folder: str, names: Sequence[str], into: str) -> tuple[Take, ...]:
    return tuple(Take(f"{folder}/{name}.png", into) for name in names)


STONE_FRONTS = "pebbly-sparrow-stone-fronts-2026-12-22"
STONE_PARTS = tuple(  # the stone of the public buildings' fronts, each whole and burnt
    f"{name}{end}"
    for name in (
        *("stone_wall", "base", "stone_ledge", "balustrade", "quoins_west", "quoins_east"),
        *("surround_round", "surround_pointed", "surround_garland", "relief_horns", "relief_roundel"),
        *("relief_horns_small", "relief_roundel_small"),
        *("entrance_vase", "entrance_framed", "entrance_face"),
    )
    for end in ("", "_burnt")
)

# The events' vehicles at real size: each model's own scripts, and one script of the record that lays what they wrote
# out under the game's names. `VehicleKit` (`game/crates/rows/src/vehicle_kit.rs`) is the game's table of them.
REAL_SIZE = "golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23"
UNMARKED_VAN = "brisk-toad-unmarked-van-real-size-2026-12-21"
ARMY_TRUCK = "brisk-toad-army-truck-real-size-2026-12-21"
RIOT_VAN = "brisk-toad-riot-van-real-size-2026-12-21"
LONG_VAN = "golden-pelican-a-van-fills-its-sidewalk-2026-12-19"
BOXY_TRUCK = "busy-marten-boxy-delivery-truck-real-size-2026-12-21"
MAIL_TRUCK = "brisk-toad-a-mail-truck-2026-12-19"
MOVING_VAN = "brisk-toad-moving-vans-real-size-2026-12-21"
ICE_CREAM = "rosy-kestrel-ice-cream-truck-real-size-2026-12-21"
SELLER = "rosy-kestrel-the-seller-does-something-2026-12-21"
REPAIR_VAN = "quiet-bunny-sewer-repair-van-real-size-2026-12-21"
CREWS = "quiet-bunny-cable-and-power-crews-2026-12-23"
WORKER = "silver-alpaca-the-worker-goes-up-and-down-2026-12-21"
BACKING_TRUCK = "brisk-toad-backing-truck-real-size-2026-12-21"
STANDING = "art-real-size-standing-scenes-2026-12-15"
MOVING_VEHICLES = "art-real-size-moving-vehicles-2026-12-15"
AT_REAL_SIZE = ("--size", "1.9")
DOORS = "brisk-toad-the-doors-open-2026-12-22"
FIRE_TRUCK = "brisk-toad-a-larger-fire-truck-2026-12-21"
FIRE_TRUCK_LAMPS = "lilac-lemur-the-larger-trucks-lamps-2026-12-23"
FIRE_TRUCK_INSTALL = "golden-pelican-the-fire-truck-at-real-size-2026-12-24"
# The ways a wheel is seen turning, which are rendered again at its two later steps.
TURNING = ("east", "south-east", "south-west", "west", "north-west", "north-east")


def _collect(vehicle: str, *args: str, into: str = "") -> Python:
    out = _out(f"real-{into or vehicle}")
    return Python(_record(REAL_SIZE, "collect.py"), ("--vehicle", vehicle, *out, *args))


def _doors(vehicle: str) -> tuple[Step, ...]:
    """The pictures of one van's doors: rendered open and on their way, and cut into what is laid over the shut van."""
    renders = f"{{work}}/doors-{vehicle}"
    return (
        Blender(_record(DOORS, "doors.py"), ("--vehicle", vehicle, "--out", f"{renders}/{vehicle}")),
        Python(
            _record(DOORS, "patches.py"),
            ("--renders", renders, *_out(f"patches-{vehicle}")),
            ("numpy==2.3.5",),
        ),
    )


def _fire_truck_doors() -> tuple[Step, ...]:
    """The fire truck's front doors open, its seats empty and with two men in them: a door opens on a street that runs
    along or up, and who sits in front is seen aslant as well."""
    script, renders = _record(DOORS, "doors.py"), "{work}/doors-fire_truck"
    aslant = ("--step", "0", *(word for way in TURNING if "-" in way for word in ("--view", way)))
    looks = (("fire_truck", ()), ("fire_truck_manned", ("--seated",)))
    return (
        *(
            Blender(script, ("--vehicle", "fire_truck", *seated, "--out", f"{renders}/{look}", *views))
            for look, seated in looks
            for views in ((), aslant)
        ),
        Python(_record(DOORS, "patches.py"), ("--renders", renders, *_out("patches-fire_truck")), ("numpy==2.3.5",)),
    )


def _turning(vehicle: str, record: str) -> tuple[Step, ...]:
    """A vehicle that drives: its pictures, and its wheels again at their two later steps."""
    script = _record(record, f"{vehicle}.py")
    views = tuple(word for way in TURNING for word in ("--view", way))
    later = (Blender(script, (*_out(f"{vehicle}-{n}"), "--step", str(n), *views)) for n in (1, 2))
    return (Blender(script, _out(vehicle)), *later)


def _later_steps(vehicle: str) -> tuple[str, ...]:
    return tuple(word for n in (1, 2) for word in ("--step", f"{n}={{work}}/{vehicle}-{n}"))


def _real_size(family: str, holds: str, name: str, steps: tuple[Step, ...], also: tuple[str, ...] = ()) -> Family:
    """One vehicle at real size: `name` is what its pictures are named by, `also` what else `collect.py` lays beside
    them under that name's prefix."""
    made = f"real-{name}"
    return Family(
        family,
        holds,
        steps,
        (
            Take(f"{made}/event-vehicles/{name}_*", "event-vehicles"),
            Take(f"{made}/long-shadows/{name}_*.png", "long-shadows"),
        ),
        (f"event-vehicles/{name}_*", f"long-shadows/{name}_*.png"),
        tuple(Entry(f"{made}/shadows.json", each, each) for each in (name, *also)),
    )


def _parked(family: str, holds: str, name: str, script: str) -> Family:
    """A vehicle that only stands: its model's one script, and no overlay."""
    steps = (Blender(script, _out(name)), _collect(name, "--models", f"{{work}}/{name}"))
    return _real_size(family, holds, name, steps)


WRECK_KINDS = ("shut", "hood", "trunk", "rusted")
BURNT = Family(
    "burnt-out-cars",
    "the four burnt-out cars at real size",
    (
        Blender(
            _record(STANDING, "standing.py"),
            ("--vehicle", "burnt_out_cars", "--size", "1.9", *_out("wrecks")),
        ),
        _collect("burnt_out_cars", "--models", "{work}/wrecks"),
    ),
    (
        Take("real-burnt_out_cars/event-vehicles/burnt_out_car_*", "event-vehicles"),
        Take("real-burnt_out_cars/long-shadows/burnt_out_car_*.png", "long-shadows"),
    ),
    ("event-vehicles/burnt_out_car_*", "long-shadows/burnt_out_car_*.png"),
    tuple(
        Entry("real-burnt_out_cars/shadows.json", f"burnt_out_car_{kind}", f"burnt_out_car_{kind}")
        for kind in WRECK_KINDS
    ),
)

REAL_SIZE_FAMILIES = (
    _real_size(
        "unmarked-van",
        "the unmarked van at real size, its wheels, doors and long shadows",
        "unmarked_van",
        (
            *_turning("unmarked_van", UNMARKED_VAN),
            *_doors("unmarked_van"),
            _collect(
                "unmarked_van",
                *("--models", "{work}/unmarked_van", *_later_steps("unmarked_van")),
                *("--doors", "{work}/patches-unmarked_van"),
            ),
        ),
    ),
    _real_size(
        "army-truck",
        "the army truck at real size, its wheels and long shadows",
        "army_truck",
        (
            *_turning("army_truck", ARMY_TRUCK),
            _collect("army_truck", "--models", "{work}/army_truck", *_later_steps("army_truck")),
        ),
    ),
    _real_size(
        "riot-van",
        "the riot van at real size, its doors and long shadows",
        "riot_van",
        (
            Blender(_record(RIOT_VAN, "riot_van.py"), _out("riot_van")),
            *_doors("riot_van"),
            _collect("riot_van", "--models", "{work}/riot_van", "--doors", "{work}/patches-riot_van"),
        ),
    ),
    _parked("delivery-van", "the delivery van at real size", "delivery_van", _record(LONG_VAN, "long_van.py")),
    _parked("boxy-truck", "the boxy delivery truck at real size", "boxy_truck", _record(BOXY_TRUCK, "boxy_truck.py")),
    _parked("mail-truck", "the parked mail truck at real size", "mail_truck", _record(MAIL_TRUCK, "mail_truck.py")),
    _parked("moving-van", "the moving van at real size", "moving_van", _record(MOVING_VAN, "moving_van.py")),
    _real_size(
        "ice-cream-truck",
        "the ice cream truck at real size and its seller (the seller's render takes about half an hour)",
        "ice_cream_truck",
        (
            Blender(_record(ICE_CREAM, "ice_cream_truck.py"), _out("ice_cream_truck")),
            Blender(_record(SELLER, "seller.py"), _out("seller")),
            _collect("ice_cream_truck", "--models", "{work}/ice_cream_truck", "--seller-renders", "{work}/seller"),
        ),
    ),
    _real_size(
        "repair-van",
        "the three crews' repair vans at real size, their workers and the cones (the renders take over two hours)",
        "repair_van",
        (
            Blender(_record(REPAIR_VAN, "repair_van.py"), _out("repair")),
            Blender(_record(WORKER, "worker.py"), _out("worker")),
            Blender(
                _record(WORKER, "worker.py"),
                (*_out("worker"), "--shadow", "--step", "still", "--step", "gone", "--step", "top"),
            ),
            Blender(_record(WORKER, "cones.py"), _out("cones")),
            _collect(
                "repair_van",
                *("--models", "{work}/repair/repair_van", "--models", "{work}/repair/repair_van_ahead"),
                *("--worker-renders", "{work}/worker"),
            ),
            _collect("repair_van_cones", "--models", "{work}/cones/repair_van_cones", into="repair_van"),
            # The cable crew and the power crew, on the sewer crew's ground, camera and light.
            Blender(_record(CREWS, "crews.py"), _out("crews")),
            Blender(_record(CREWS, "crews.py"), (*_out("crews"), "--shadow")),
            Python(
                _record(CREWS, "pictures.py"),
                ("collect", "--renders", "{work}/crews", *_out("real-repair_van")),
                ("numpy==2.3.5",),
            ),
        ),
        also=("repair_van_cones", "repair_van_cable", "repair_van_power"),
    ),
    _parked(
        "backing-truck",
        "the truck that backs across a sidewalk, at real size",
        "backing_truck",
        _record(BACKING_TRUCK, "backing_truck.py"),
    ),
    BURNT,
)

BLOCKERS = "sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23"
PLACE_PEOPLE = "curly-walrus-the-guests-the-waiter-and-the-seller-move-2026-12-24"
TABLES_AND_STALL = "sandy-penguin-the-market-stall-and-the-restaurant-2026-12-23"
WATER_MAIN = "curly-walrus-the-main-washes-out-the-street-2026-12-24"
FILLED_PLACES = (
    *(f"tables_{side}" for side in ("upper", "lower", "left", "right")),
    *(f"stall_{way}" for way in ("east", "west", "north", "south")),
)
WHOLE_STREET = "curly-walrus-what-shuts-a-whole-street-2026-12-23"
CLOSED_STREET = (
    *(f"barrier_{way}_{end}" for way in ("across", "up") for end in ("far", "near")),
    *(f"roadworks_{way}" for way in ("across", "up")),
)
CRANE_AND_FENCE = "curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24"
WORKS_FENCE = ("up", "across", "icon")
FAMILIES: tuple[Family, ...] = (
    Family(
        "crowd-walkers",
        "the crowd's pedestrian, and its long shadows",
        # One script renders both: the record's own model, walk and shadows, asked for the game's 32 pictures to a walk.
        # The other renders the small motion of somebody who stands, from the same model.
        (
            Blender(_record("leafy-stork-crowd-walks-in-32-2026-12-21", "render.py"), _out("walkers")),
            Blender(_record("jolly-penguin-walkers-who-stand-2026-12-22", "stands.py"), _out("stands")),
        ),
        (
            Take("walkers/pictures/walker_*.png", "crowd-walkers"),
            Take("walkers/shadows/walker_*.png", "long-shadows"),
            Take("stands/walker_*_stand_*.png", "crowd-walkers"),
        ),
        ("crowd-walkers/*.png", "long-shadows/walker_*.png"),
        (Entry("walkers/shadows/shadows.json", "walker", "walker"),),
    ),
    Family(
        "park-people",
        "who sits, stands and plays in a park, and their long shadows",
        (
            Blender(
                _record("jolly-penguin-the-parks-people-move-2026-12-19", "people.py"),
                (*_out("park-renders"), "--game", "{work}/park-art"),
            ),
        ),
        # The script renders a bench of its own as well, which the game does not draw: its benches are "park-benches".
        (
            Take("park-art/park-people/[chs]*.png", "park-people"),
            Take("park-art/park-people/places.json", "park-people"),
            Take("park-art/long-shadows/park_[cs]*.png", "long-shadows"),
        ),
        ("park-people/*", "long-shadows/park_[cs]*.png"),
    ),
    Family(
        "park-swings",
        "the child on the playground's swing, who pushes it, the seat they move, and their long shadows",
        (Blender(_record("pebbly-raven-a-child-swings-2026-12-25", "swinging.py"), _out("park-swings"), card=True),),
        (
            Take("park-swings/art/park-swings/*", "park-swings"),
            Take("park-swings/art/long-shadows/swings_*.png", "long-shadows"),
        ),
        ("park-swings/*", "long-shadows/swings_*.png"),
    ),
    Family(
        "park-benches",
        "the park bench from four sides, who sits on it from three, and their long shadows",
        (
            Blender(
                _record("dappled-gecko-benches-as-pictures-2026-12-22", "benches.py"),
                (*_out("benches"), "--game", "{work}/benches-art"),
                card=True,
            ),
        ),
        (
            Take("benches-art/park-benches/*", "park-benches"),
            Take("benches-art/long-shadows/bench_*.png", "long-shadows"),
        ),
        ("park-benches/*", "long-shadows/bench_*.png"),
    ),
    _figure(
        "policeman",
        "the policeman on foot, and his long shadows",
        "quiet-puffin-policeman-in-game-2026-12-14",
        # The jog he leaves a roadblock at.
        also=(Blender(_record(ROADBLOCKS, "policeman_jog.py"), _out("policeman-jog")),),
        takes=(
            Take("policeman-jog/policeman/jog_*.png", "policeman"),
            Take("policeman-jog/long-shadows/policeman_jog_*.png", "long-shadows"),
        ),
    ),
    Family(
        "barrier-kit",
        "what the police and the army put across a street, and a checkpoint's booths and boom",
        (Blender(_record(ARMY_AND_BOOM, "render_kit.py"), _out("barrier-kit"), card=True),),
        (Take("barrier-kit/*.png", "barrier-kit"),),
        ("barrier-kit/*.png",),
    ),
    Family(
        "park-things",
        "what stands and lies in a park: hedge, lamp, beds, fountains, statue, playground, trees, pond, gravel",
        (
            Blender(_record(PARK_THINGS, "render.py"), _out("park-models"), card=True),
            # The swings again, with brighter chains, over those of the step before.
            Blender(_record(PLAYGROUND, "make_swing.py"), _out("park-models"), card=True),
            # The larger sandbox over the small one, and its front plank.
            Blender(_record(PLAYGROUND, "make_sandbox.py"), _out("park-models"), card=True),
            Blender(_record(PARK_THINGS, "gravel.py"), _out("park-gravel"), card=True),
            Python(
                _record(PARK_THINGS, "family.py"),
                ("--things", "{work}/park-models", "--gravel", "{work}/park-gravel", *_out("park-things-art")),
                ("numpy==2.3.5", "pillow==13.0.0"),
            ),
        ),
        (
            Take("park-things-art/park-things/*", "park-things"),
            Take("park-things-art/long-shadows/in_park_*.png", "long-shadows"),
        ),
        ("park-things/*", "long-shadows/in_park_*.png"),
    ),
    Family(
        "garbage",
        "the garbage sacks and heaps with their long shadows, and the litter",
        (
            # Rendered on the processor, which gives the same bytes each time; the card differs in some pixels.
            Blender(_record(GARBAGE, "trash.py"), (*_out("garbage"), "--samples", "16")),
            Python(
                _record(GARBAGE, "finish.py"),
                ("--renders", "{work}/garbage", *_out("garbage-art")),
                ("numpy==2.3.5", "pillow==13.0.0"),
            ),
        ),
        (
            Take("garbage-art/trash/*.png", "garbage"),
            Take("garbage-art/long-shadows/*.png", "garbage", ((r"\.png$", "_shadow.png"),)),
        ),
        ("garbage/*",),
    ),
    Family(
        "policeman-carrying",
        "the policeman carrying the barrier's poles, and the arm that drops them",
        (
            Blender(_record(POLES, "carrying.py"), _out("carrying")),
            Python(_record(POLES, "cut.py"), ("--men", "{work}/carrying", *_out("carrying-cut"))),
        ),
        (Take("carrying-cut/*.png", "policeman-carrying"),),
        ("policeman-carrying/*.png",),
        tables=(Table("carrying-cut/hands.json", "assets/cordon_hands.json"),),
    ),
    _figure("guard", "the guard, and his long shadows", "quiet-puffin-guard-in-game-2026-12-15"),
    _figure("robber", "the robber, and his long shadows", "quiet-puffin-robber-in-game-2026-12-15"),
    Family(
        "shouter",
        "the old man who walks up and down ranting, and his long shadows",
        (Blender(_record("curly-walrus-the-old-man-who-rants-2026-12-24", "render.py"), _out("shouter")),),
        (
            Take("shouter/shouter/*.png", "shouter"),
            Take("shouter/long-shadows/shouter_*.png", "long-shadows"),
        ),
        ("shouter/*.png", "long-shadows/shouter_*.png"),
    ),
    Family(
        "leaf-blower",
        "the man with the leaf blower, the air out of it, and his long shadows",
        (
            Blender(_record(LEAF_BLOWER, "render.py"), (*_out("leaf-blower"), "--only", "sweeper")),
            Blender(_record("jolly-wombat-the-air-out-of-the-blower-2026-12-25", "air.py"), _out("leaf-blower-air")),
        ),
        (
            Take("leaf-blower/sweeper/*.png", "sweeper"),
            Take("leaf-blower-air/sweeper/*.png", "sweeper"),
            Take("leaf-blower/long-shadows/sweeper_*.png", "long-shadows"),
        ),
        ("sweeper/*.png", "long-shadows/sweeper_*.png"),
    ),
    # One script makes all four.
    _dog("dog-walker", "the man who walks his dog, and the long shadows"),
    _dog("walked-dog", "the dog he walks, and the long shadows"),
    _dog("loose-dog", "the dog that runs loose, dragging its leash, and the long shadows"),
    _dog("charging-dog", "the dog that comes at her, and the long shadows"),
    _parent("mother", "the mother pushing the stroller"),
    _parent("father", "the father pushing the stroller"),
    _parent("stroller", "the stroller alone"),
    _parent_carrying("mother"),
    _parent_carrying("father"),
    Family(
        "crowd-car",
        "the crowd's car in body, trim and wheels, and its long shadows",
        (Blender(CROWD_CARS, ("--vehicle", "car", *_out("car"))),),
        (
            Take("car/car_*.png", "crowd-car", (FIRST_WHEELS,)),
            Take("car/shadow/car_*.png", "long-shadows"),
        ),
        ("crowd-car/*.png", "long-shadows/car_*.png"),
        (Entry("car/report.json", "shadow", "car"),),
    ),
    Family(
        "crowd-taxi",
        "the taxi among the crowd's cars (its wheels and shadows are the crowd car's)",
        (Blender(CROWD_CARS, ("--vehicle", "taxi", *_out("taxi"))),),
        (Take("taxi/taxi_*_body.png", "crowd-taxi"), Take("taxi/taxi_*_trim.png", "crowd-taxi")),
        ("crowd-taxi/*.png",),
    ),
    _real_size(
        "police-car",
        "the police car at real size, its wheels, lamps while they shine, doors and long shadows",
        "police_car",
        (
            Blender(_record(MOVING_VEHICLES, "render.py"), ("--vehicle", "police_car", *_out("police"), *AT_REAL_SIZE)),
            Blender(_record(FLASHING, "police_lamps.py"), (*_out("police-lamps"), *AT_REAL_SIZE)),
            Python(
                _record(FLASHING, "cut_lamps.py"),
                (
                    "--renders",
                    "{work}/police-lamps",
                    "--vehicle",
                    "police_car",
                    *_out("police-lamps-cut"),
                    *AT_REAL_SIZE,
                ),
                ("numpy==2.3.5",),
            ),
            *_doors("police_car"),
            Python(
                _record("golden-pelican-the-police-car-at-real-size-2026-12-23", "collect_police.py"),
                (
                    *("--models", "{work}/police", "--lamps", "{work}/police-lamps-cut"),
                    *("--doors", "{work}/patches-police_car", *_out("real-police_car")),
                ),
            ),
        ),
    ),
    _real_size(
        "fire-truck",
        "the fire truck at real size, its wheels, lamps while they shine, front doors, seated men and long shadows",
        "fire_truck",
        (
            *_turning("fire_truck", FIRE_TRUCK),
            # It finds Blender on the PATH alone, and also renders the truck with half as many lamps, which the game
            # does not use.
            Shell(_record(FIRE_TRUCK_LAMPS, "render.sh"), ("{work}/fire-truck-lamps",)),
            *_fire_truck_doors(),
            Python(
                _record(FIRE_TRUCK_INSTALL, "collect_fire_truck.py"),
                (
                    *("--models", "{work}/fire_truck", *_later_steps("fire_truck")),
                    *("--lamps", "{work}/fire-truck-lamps/cuts/4"),
                    *("--doors", "{work}/patches-fire_truck", *_out("real-fire_truck")),
                ),
            ),
        ),
    ),
    Family(
        "street-fixtures",
        "lamps, lights, hydrant, mailboxes, boxes, bicycle stand and bins, and their long shadows",
        (
            Blender(_record(FURNITURE, "make.py"), (*_out("furniture"), "--only", *FURNITURE_THINGS), card=True),
            Blender(
                _record(CURBSIDE, "render.py"),
                ("--evidence", EVIDENCE, *_out("curbside"), "--only", *CURB_THINGS),
                card=True,
            ),
            Blender(_record(BINS, "bins.py"), (*_out("bins"), "--only", *BIN_THINGS), card=True),
            Blender(
                _record("spotted-moose-the-fixtures-as-pictures-2026-12-19", "shadows.py"), _out("fixture-shadows")
            ),
        ),
        (
            *_named("furniture", FURNITURE_THINGS, "street-fixtures"),
            *_named("curbside", CURB_THINGS, "street-fixtures"),
            *_named("bins", BIN_THINGS, "street-fixtures"),
            *_named("fixture-shadows", FIXTURE_SHADOWS, "long-shadows"),
        ),
        ("street-fixtures/*.png", *(f"long-shadows/{name}.png" for name in FIXTURE_SHADOWS)),
        tuple(Entry("fixture-shadows/shadows_fixtures.json", kind, kind) for kind in FIXTURE_KINDS),
    ),
    Family(
        "ground",
        "the ground: streets, alleys, squares, her steps, a park's paths and a playground's floor",
        (
            Blender(_record(GROUND, "make.py"), _out("ground-pieces"), card=True),
            # Her steps alone are of the ground, so of her home's front one version with its door shut is enough.
            Blender(
                _record(GROUND, "make_front.py"),
                (*_out("ground-pieces"), "--only", "stone-fence", "--doors", "shut"),
            ),
            Blender(
                _record("sandy-penguin-the-ground-in-the-game-2026-12-22", "make_alley.py"),
                _out("ground-alley"),
                card=True,
            ),
            Blender(
                _record("sandy-penguin-the-ground-in-the-game-2026-12-22", "make_paths.py"),
                _out("ground-paths"),
                card=True,
            ),
            Blender(_record(PLAYGROUND, "make_play.py"), (*_out("ground-play"), "--only", *PLAY_FLOORS), card=True),
            Python(
                _record("sandy-penguin-the-ground-in-the-game-2026-12-22", "family.py"),
                (
                    *("--pieces", "{work}/ground-pieces", "--alley", "{work}/ground-alley"),
                    *("--paths", "{work}/ground-paths", *_out("ground")),
                ),
            ),
        ),
        (Take("ground/*.png", "ground"), Take("ground-play/play_*.png", "ground")),
        ("ground/*.png",),
    ),
    Family(
        "city-edge",
        "the tunnel, the bridge, the mountainside, the sea wall with its rail and lantern, the fence",
        (
            Blender(
                _record("curly-walrus-the-tunnel-and-the-bridge-2026-12-24", "render.py"), _out("city-edge"), card=True
            ),
        ),
        (Take("city-edge/*.png", "city-edge"),),
        ("city-edge/*.png",),
    ),
    Family(
        "house-fronts",
        "the houses' fronts part by part: doors, windows, shops, stone, escapes, her front, sheets, signs, carving",
        (
            Shell(
                "tools/svg-preview.sh",
                (
                    *("--scale", "4", "--out", "{work}/fronts-today", "art/events/posters/*.svg"),
                    *("art/graffiti/*_wall_*.svg", "art/graffiti/sprout_truck_*.svg"),
                ),
            ),
            Blender(
                _record(FRONTS, "make.py"),
                (*_out("fronts-shops"), "--samples", "96", "--only", *FRONT_SHOPS),
                card=True,
            ),
            Blender(
                _record(FRONTS, "make.py"),
                (*_out("fronts-parts"), *FRONT_PRINTS, "--only", *FRONT_PARTS),
                card=True,
            ),
            Blender(_record(FRONTS_AS_PICTURES, "missing.py"), (*_out("fronts-rest"), *FRONT_PRINTS), card=True),
            Blender(_record(WINDOW_ROOMS, "rooms.py"), _out("fronts-rooms"), card=True),
            Blender(
                _record(MOVING_ROOMS, "moving.py"),
                (*_out("fronts-moving"), "--only", *MOVING_FRAMES),
                card=True,
            ),
            Blender(_record(CAGES, "cages.py"), _out("fronts-cooled"), card=True),
            Blender(
                _record(FRONTS_AS_PICTURES, "unlit.py"),
                (*_out("fronts-unlit-shops"), "--samples", "96", "--only", *UNLIT_SHOPS),
                card=True,
            ),
            Blender(
                _record(FRONTS_AS_PICTURES, "unlit.py"),
                (*_out("fronts-unlit-doors"), "--only", *UNLIT_DOORS),
                card=True,
            ),
            Blender(_record(BOARDED_DOORS, "boarded.py"), _out("fronts-boarded-doors"), card=True),
            # Her gardens alone are taken, so one state of the door is enough. The door comes from the lobby's script.
            Blender(
                _record(GROUND, "make_front.py"),
                (*_out("fronts-hers"), "--only", "stone-fence", "--doors", "shut"),
            ),
            Blender(_record(LOBBY, "her_door.py"), _out("fronts-hers")),
            Python(
                _record(FRONTS_AS_PICTURES, "gardens_shadow.py"),
                ("--front", "{work}/fronts-hers/front.json", *_out("fronts-hers")),
            ),
            Blender(_record(FRONTS_AS_PICTURES, "places.py"), ("--hers", "{work}/fronts-hers", *_out("fronts-places"))),
            Blender(_record(STONE_FRONTS, "stone.py"), _out("fronts-stone"), card=True),
            Blender(_record(CARVED_STONE, "carved.py"), _out("fronts-carved"), card=True),
        ),
        (
            *_named("fronts-shops", FRONT_SHOPS, "house-fronts"),
            *_named("fronts-parts", FRONT_PARTS, "house-fronts"),
            *_named("fronts-rest", FRONT_REST, "house-fronts"),
            *_named("fronts-rooms", MORE_WINDOWS, "house-fronts"),
            *(
                Take(f"fronts-moving/{frame}.png", "house-fronts", ((rf"^{frame}$", window),))
                for frame, window in (
                    *MOVING_WINDOWS,
                    *((f"barred_{frame}", f"{window}_bars") for frame, window in MOVING_WINDOWS),
                )
            ),
            *_named("fronts-cooled", COOLED, "house-fronts"),
            *_named("fronts-hers", (*HER_FRONT, "her_gardens_shadow"), "house-fronts"),
            *_named("fronts-unlit-shops", [f"{name}_dark" for name in UNLIT_SHOPS], "house-fronts"),
            *_named("fronts-unlit-doors", [f"{name}_dark" for name in UNLIT_DOORS], "house-fronts"),
            *_named("fronts-hers", [f"{name}_dark" for name in UNLIT_HERS], "house-fronts"),
            *_named("fronts-boarded-doors", [f"{name}_boarded" for name in UNLIT_DOORS], "house-fronts"),
            *_named("fronts-carved", CARVED, "house-fronts"),
            Take("fronts-carved/places_carved.json", "house-fronts"),
            # Where each part stands, from its model: what the tests of `rows::city_kit` hold the game's table to.
            Take("fronts-places/places.json", "house-fronts"),
            *_named("fronts-stone", STONE_PARTS, "house-fronts"),
            Take("fronts-stone/places_stone.json", "house-fronts"),
        ),
        ("house-fronts/*",),
    ),
    Family(
        "moving-rooms",
        "what moves behind the houses' windows: of each frame the part of the window that changes",
        (
            Blender(_record(MOVING_ROOMS, "moving.py"), _out("moving-frames"), card=True),
            Python(_record(MOVING_ROOMS, "cut.py"), ("--frames", "{work}/moving-frames", *_out("moving-rooms"))),
        ),
        (Take("moving-rooms/*.png", "moving-rooms"),),
        ("moving-rooms/*.png",),
    ),
    Family(
        "escape-rooms",
        "the escape's two hallways and two stairwells, the fire on its stairs and what it lights",
        (
            # The rooms the fire lights were rendered with more rays of light than the others.
            *(
                Blender(
                    _record(ESCAPE_ROOMS, "render.py"),
                    (*_out("escape-rooms-rendered"), "--room", room, "--samples", samples),
                    card=True,
                )
                for room, samples in (
                    ("hallway", "24"),
                    ("hallway-top", "24"),
                    ("stairwell", "24"),
                    ("hallway-burning", "32"),
                    ("stairwell-burning", "32"),
                )
            ),
            *(_burn(scene) for scene in ("big", "small", "smoke")),
            Python(
                _record(ESCAPE_ROOMS, "burning.py"),
                ("--seen", "{work}/fire-seen", "--rooms", "{work}/escape-rooms-rendered", *_out("escape-rooms-fire")),
                ("numpy==2.3.5", "pillow==13.0.0"),
            ),
            Python(
                _record(ESCAPE_ROOMS, "install.py"),
                (
                    *("--rooms", "{work}/escape-rooms-rendered"),
                    *("--fire", "{work}/escape-rooms-fire"),
                    *_out("escape-rooms"),
                ),
                ("numpy==2.3.5", "pillow==13.0.0"),
            ),
        ),
        (Take("escape-rooms/*.png", "escape-rooms"),),
        ("escape-rooms/*.png",),
    ),
    Family(
        "escape-basement",
        "the escape's basement: its room, the steam of its three grates, the rat that sits there and the one that runs",
        (
            Blender(_record(ESCAPE_BASEMENT, "shoot.py"), _out("escape-basement-room"), card=True),
            *(
                Blender(
                    _record(ESCAPE_BASEMENT, "moving.py"),
                    (*_out("escape-basement-moving"), "--samples", "48", "--only", what),
                    card=True,
                )
                for what in ("rat", "run", "wait", "steam")
            ),
            Python(
                _record(ESCAPE_BASEMENT, "install.py"),
                (
                    *("--room", "{work}/escape-basement-room"),
                    *("--moving", "{work}/escape-basement-moving"),
                    *_out("escape-basement"),
                ),
                ("numpy==2.3.5", "pillow==13.0.0"),
            ),
        ),
        (Take("escape-basement/*.png", "escape-basement"),),
        ("escape-basement/*.png",),
    ),
    Family(
        "front-fire",
        "the fire in the houses' fronts, by opening: the burning building's own simulated fire at their size",
        (
            *(_burn(scene) for scene in ("big", "small", "roof", "smoke")),
            Python(_record(FIRE, "drawn.py"), (*_out("fire-drawn-svg"), *FIRE_DRAWINGS)),
            Shell(
                "tools/svg-preview.sh",
                ("--scale", "7", "--out", "{work}/fire-patch", "{work}/fire-drawn-svg/roof_patch.svg"),
            ),
            Blender(_record(FRONT_FIRE, "openings.py"), _out("front-fire-openings"), card=True),
            Python(
                _record(FRONT_FIRE, "loops.py"),
                (
                    *("--seen", "{work}/fire-seen"),
                    *("--openings", "{work}/front-fire-openings"),
                    *("--patch", "{work}/fire-patch/roof_patch@7x.png"),
                    *_out("front-fire"),
                ),
                ("numpy==2.3.5",),
            ),
            # The same fire in a public building's stone: windows with no frame of their own, and three doorways.
            Blender(_record(STONE_FRONTS, "doorways.py"), _out("front-fire-doorways"), card=True),
            Python(
                _record(STONE_FRONTS, "fire.py"),
                (
                    *("--seen", "{work}/fire-seen"),
                    *("--openings", "{work}/front-fire-openings"),
                    *("--doorways", "{work}/front-fire-doorways"),
                    *_out("front-fire-stone"),
                ),
                ("numpy==2.3.5",),
            ),
        ),
        # Where each loop lies on what burns: what the tests of `rows::kit_fire` hold the game's table to.
        (
            *(Take(f"{made}/*.png", "front-fire") for made in ("front-fire", "front-fire-stone")),
            Take("front-fire/places.json", "front-fire"),
            Take("front-fire-stone/places_stone.json", "front-fire"),
        ),
        ("front-fire/*",),
    ),
    Family(
        "burning-building",
        "the smoke along a burning building's wall (Blender simulates it, the SVG preview draws its still parts)",
        (
            *(_burn(scene) for scene in ("big", "small", "roof", "smoke")),
            _fire("pixels.py", "--seen", "{work}/fire-seen", *_out("fire-simulated")),
            Python(_record(FIRE, "drawn.py"), (*_out("fire-drawn-svg"), *FIRE_DRAWINGS)),
            _preview("fire-drawn", "{work}/fire-drawn-svg/*.svg"),
            Python(_record(FIRE, "parts.py"), (*_out("fire-parts-svg"), *FIRE_DRAWINGS)),
            _preview("fire-parts", "{work}/fire-parts-svg/*.svg"),
            _fire("rooms.py", "--seen", "{work}/fire-seen", "--parts", "{work}/fire-parts", *_out("fire-rooms")),
            _fire(
                "merged.py",
                *("--seen", "{work}/fire-seen"),
                *("--drawn", "{work}/fire-drawn"),
                *("--simulated", "{work}/fire-simulated"),
                *("--parts", "{work}/fire-parts"),
                *("--rooms", "{work}/fire-rooms"),
                *_out("fire-merged"),
            ),
        ),
        # The windows, the roof, the door and the shop it also writes fit fronts of a tile a bay: the game's are
        # `front-fire`'s.
        (Take("fire-merged/smoke_*@1x.png", "burning-building", ((r"@1x\.png$", ".png"),)),),
        ("burning-building/*.png",),
    ),
    *REAL_SIZE_FAMILIES,
    Family(
        "sidewalk-fillings",
        "what fills a sidewalk: restaurant's tables, market stall, dumpster, scaffolding, the dug-up one",
        (
            Blender(_record(BLOCKERS, "render.py"), _out("blockers"), card=True),
            Blender(_record(TABLES_AND_STALL, "places.py"), _out("tables-and-stall")),
        ),
        (
            Take("blockers/d*.png", "sidewalk-fillings", (("^dumpster_across_chute", "dumpster_below_a_window"),)),
            Take(
                "blockers/scaffold_*.png",
                "sidewalk-fillings",
                (("^scaffold_across", "scaffolding"), ("^scaffold_", "scaffolding_")),
            ),
            # The places without anybody, whose people are `sidewalk-people`'s, and two with everybody at rest.
            *(
                Take(
                    f"tables-and-stall/{place}{part}.png",
                    "sidewalk-fillings",
                    (("^tables", "restaurant"), ("_empty", "")),
                )
                for place in FILLED_PLACES
                for part in ("_empty", "_shadow")
            ),
            Take("tables-and-stall/tables_upper.png", "sidewalk-fillings", (("^tables_upper", "restaurant_whole"),)),
            Take("tables-and-stall/stall_west.png", "sidewalk-fillings", (("^stall_west", "stall_whole"),)),
        ),
        tuple(
            f"sidewalk-fillings/{thing}_*.png" for thing in ("dug_up", "dumpster", "restaurant", "scaffolding", "stall")
        ),
    ),
    Family(
        "street-fillings",
        "what stands and lies across a closed street: its barriers with the sign, and the road dug up",
        (
            Blender(
                _record(WHOLE_STREET, "render.py"),
                (*_out("whole-street"), "--samples", "16", "--only", *CLOSED_STREET),
                card=True,
            ),
        ),
        _named(
            "whole-street", [f"{name}{part}" for name in CLOSED_STREET for part in ("", "_shadow")], "street-fillings"
        ),
        ("street-fillings/barrier_*.png", "street-fillings/roadworks_*.png"),
    ),
    Family(
        "crane",
        "the crane that shuts a street, and the water tank that swings on its hook, 84 pictures in 255 colors",
        (
            Blender(
                _record(CRANE_AND_FENCE, "render.py"),
                (*_out("crane"), "--samples", "16", "--only", "crane_across", "crane_load"),
                card=True,
            ),
            Python(
                _record(CRANE_AND_FENCE, "colors.py"),
                ("--pictures", "{work}/crane", *_out("crane-in-colors")),
                ("numpy==2.3.5", "pillow==12.0.0", "scipy==1.16.3"),
            ),
        ),
        (
            *_named("crane", ("crane_across", "crane_across_shadow"), "street-fillings"),
            Take("crane-in-colors/crane_load_[0-9]*.png", "crane-load", (("^crane_", ""),)),
            Take("crane-in-colors/crane_load_shadow_*.png", "crane-load", (("^crane_load_", ""),)),
        ),
        ("street-fillings/crane_*.png", "crane-load/*.png"),
    ),
    Family(
        "works-fence",
        "the fence round street works on a pedestrian street, and the panel that stands for it in a thought",
        (
            Blender(
                _record(CRANE_AND_FENCE, "render.py"),
                (*_out("works-fence"), "--samples", "16", "--only", *(f"works_fence_{of}" for of in WORKS_FENCE)),
                card=True,
            ),
        ),
        # The panel's own shadow, `works_fence_icon_shadow`, stands nowhere.
        tuple(
            Take(f"works-fence/works_fence_{of}.png", "works-fence", (("^works_fence_", ""),))
            for of in ("[ua]*", "icon")
        ),
        ("works-fence/*.png",),
    ),
    Family(
        "sidewalk-people",
        "the guests and the waiter at the restaurant's tables and the market stall's seller, a picture a step",
        (Blender(_record(PLACE_PEOPLE, "moves.py"), _out("sidewalk-people")),),
        (
            Take("sidewalk-people/restaurant_*.png", "sidewalk-fillings/people"),
            Take("sidewalk-people/stall_*.png", "sidewalk-fillings/people"),
        ),
        ("sidewalk-fillings/people/*.png",),
    ),
    # The digger's pictures come out as installed to the pixel. The installed ones of the man who looks on (`_looks_`)
    # differ from his render in about 120 pixels each, grain and a few strays: the same man in the same pose.
    Family(
        "dug-up-sidewalk-crew",
        "the two at work in a dug-up sidewalk, a picture for every 50 ms that differs; about an hour and a half",
        (
            Blender(
                _record(BLOCKERS, "crew_render.py"),
                (*_out("dug-up-crew"), "--samples", "12", "--site", "dug_up_across", "dug_up_up"),
                card=True,
            ),
        ),
        (
            Take(
                "dug-up-crew/crew/dug_up_*.png", "sidewalk-fillings/crew", ((r"_(\d\d)((_shadow)?\.png)$", r"_0\1\2"),)
            ),
        ),
        ("sidewalk-fillings/crew/*.png",),
    ),
    # Two scripts: the cars with what lies on the road and the steam, and the four people round them.
    Family(
        "car-crash",
        "the car crash: its two cars, the road round them, their steam, and the four people beside them",
        (
            Blender(_record(CAR_CRASH, "render.py"), (*_out("crash"), "--samples", "16"), card=True),
            Blender(_record(CAR_CRASH, "people.py"), (*_out("crash-people"), "--at", "real")),
        ),
        (
            *(
                Take(f"crash/crash_{which}.png", "car-crash", CRASH_CARS)
                for which in ("up", "across", "*_road", "up_shadow", "across_shadow", "*_steam_??")
            ),
            Take("crash-people/*.png", "car-crash/people", CRASH_PEOPLE),
            Take("crash-people/shadow/*.png", "car-crash/people", (*CRASH_PEOPLE, (r"\.png$", "_shadow.png"))),
        ),
        ("car-crash/*.png", "car-crash/people/*.png"),
    ),
    # The colors are picked over all the pictures of a loop together, so a render whose grain differs moves many
    # pixels by a step or two.
    Family(
        "burst-water-main",
        "the burst water main: its water, 48 pictures in 255 colors for each of the four kinds of street, the holes "
        "and the rows of barricades; about an hour",
        (
            Blender(_record(WATER_MAIN, "render.py"), (*_out("water-main"), "--samples", "8"), card=True),
            Python(
                _record(WATER_MAIN, "colors.py"),
                ("--pictures", "{work}/water-main", *_out("water-main-in-colors")),
                ("numpy==2.3.5", "pillow==12.0.0", "scipy==1.16.3"),
            ),
        ),
        (Take("water-main-in-colors/*.png", "burst-water-main"),),
        ("burst-water-main/*.png",),
    ),
    Family(
        "house-falls",
        "the fallen house fronts: heaps, gaps and open fronts, each as its bricks and the rest; about an hour",
        (
            Blender(
                _record(HOUSE_FALLS, "make.py"),
                (*_out("falls"), "--samples", "16", "--only", *FALLEN_FRONTS),
                card=True,
            ),
            Python(
                _record(HOUSE_FALLS, "layers.py"),
                ("--renders", "{work}/falls", *_out("falls-in-layers")),
                ("numpy==2.3.5", "pillow==12.0.0"),
            ),
        ),
        (Take("falls-in-layers/*.png", "house-falls"),),
        ("house-falls/*.png",),
    ),
)

# Models in the records that have no picture in the game, so there is nothing to render them into. Not a full list.
NOT_IN_GAME = "the larger fire truck, the mail truck that drives with its driver, the crashed cars and the firefighters"


def _expanded(arg: str) -> list[str]:
    """An argument with a `*` in its file name as the files it names, in order; any other as it is."""
    if "*" not in arg:
        return [arg]
    path = ROOT / arg
    return sorted(str(found) for found in path.parent.glob(path.name))


class Failed(Exception):
    """A step that did not succeed, or did not write what a family takes from it."""


class Runner:
    """Runs the steps of one call, each once, into one scratch folder."""

    def __init__(self, work: Path, blender: str, card: bool) -> None:
        self.work, self.blender, self.card = work, blender, card
        self.done: dict[Step, str] = {}

    def command(self, step: Step) -> list[str]:
        args: list[str] = []
        for arg in step.args:
            filled = arg.replace("{work}", str(self.work))
            args += _expanded(filled)
        if isinstance(step, Blender):
            if self.card and step.card:
                args.append("--card")
            ahead = ["--background", "--factory-startup", "--python-exit-code", "1", "--python"]
            return [self.blender, *ahead, step.script, "--", *args]
        if isinstance(step, Python):
            if step.packages:
                wanted = [word for package in step.packages for word in ("--with", package)]
                return ["uv", "run", *wanted, "python", step.script, *args]
            return [sys.executable, step.script, *args]
        return [step.script, *args]

    def run(self, step: Step) -> None:
        if step in self.done:
            if self.done[step]:
                raise Failed(self.done[step])
            return
        log = self.work / "log" / f"{len(self.done):02d}-{Path(step.script).stem}.log"
        log.parent.mkdir(parents=True, exist_ok=True)
        started = time.monotonic()
        print(f"  {Path(step.script).parent.name}/{Path(step.script).name} ...", flush=True)
        with log.open("wb") as handle:
            environment = {**os.environ, "PYTHONDONTWRITEBYTECODE": "1"}
            status = subprocess.run(
                self.command(step), cwd=ROOT, stdout=handle, stderr=subprocess.STDOUT, env=environment, check=False
            ).returncode
        print(f"    {time.monotonic() - started:.0f} s", flush=True)
        self.done[step] = ""
        if status != 0:
            tail = "\n".join(log.read_text(encoding="utf-8", errors="replace").splitlines()[-15:])
            self.done[step] = f"{step.script} exited {status} (log: {log})\n{tail}"
            raise Failed(self.done[step])


def _tables(made: Path) -> Path:
    """The folder beside a family's gathered pictures with its tables, laid out as the repository is."""
    return made.with_name(f"{made.name}.tables")


def gather(family: Family, work: Path) -> tuple[Path, dict[str, object], list[str]]:
    """The family's pictures, copied under their game names into a folder laid out as `art/illustrated/`, its entries
    of `shadows.json`, and what of either the steps did not write whole."""
    made = work / "made" / family.name
    shutil.rmtree(made, ignore_errors=True)
    shutil.rmtree(_tables(made), ignore_errors=True)
    made.mkdir(parents=True)
    missing: list[str] = []
    for take in family.takes:
        found = sorted(path for path in work.glob(take.source) if path.is_file())
        if not found:
            missing.append(f"nothing matches {take.source}")
        for path in found:
            name = path.name
            for pattern, replacement in take.rename:
                name = re.sub(pattern, replacement, name)
            if path.suffix == ".png" and not whole(path):
                missing.append(f"{take.into}/{name}: cut short or no picture")
                continue
            (made / take.into).mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, made / take.into / name)
    entries: dict[str, object] = {}
    for entry in family.entries:
        try:
            entries[entry.as_key] = json.loads((work / entry.source).read_text(encoding="utf-8"))[entry.key]
        except OSError, ValueError, KeyError:
            missing.append(f"{SHADOWS_JSON}: the entry {entry.as_key}, from {entry.source}")
    for table in family.tables:
        if not (work / table.source).is_file():
            missing.append(f"{table.path}, from {table.source}")
            continue
        (_tables(made) / table.path).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(work / table.source, _tables(made) / table.path)
    return made, entries, missing


def whole(picture: Path) -> bool:
    """Whether a picture reads to its end."""
    try:
        with Image.open(picture) as opened:
            opened.load()
    except OSError, SyntaxError, ValueError:
        return False
    return True


def apart(made: Path, kept: Path) -> tuple[str, bool]:
    """How two files that are not the same bytes differ, or nothing where their content is the same, and whether that
    is no more than a renderer's noise."""
    if made.suffix != ".png":
        same = json.loads(made.read_text(encoding="utf-8")) == json.loads(kept.read_text(encoding="utf-8"))
        return "" if same else "other values", False
    with Image.open(made) as a, Image.open(kept) as b:
        if a.size != b.size:
            return f"{a.size[0]}x{a.size[1]} where {b.size[0]}x{b.size[1]} is installed", False
        channels = ImageChops.difference(a.convert("RGBA"), b.convert("RGBA")).split()
    most = channels[0]
    for channel in channels[1:]:
        most = ImageChops.lighter(most, channel)
    levels = most.histogram()
    count = sum(levels[1:])
    if not count:
        return "", False
    furthest = max(level for level, n in enumerate(levels) if n)
    noise = count <= NOISE_PIXELS and furthest <= NOISE_LEVELS
    return f"{count} pixels, by at most {furthest} of 255", noise


@dataclass
class Comparison:
    """What a family's render is against what is installed. Every name is relative to `art/illustrated/`. What differs
    by `noise` alone counts as the same."""

    files: int
    other_bytes: list[str]
    changed: list[tuple[str, str]]
    new: list[str]
    not_made: list[str]
    entries: list[str]
    tables: list[str]
    noise: list[tuple[str, str]]

    def same(self) -> bool:
        return not (self.other_bytes or self.changed or self.new or self.not_made or self.entries or self.tables)


def installed(family: Family, art: Path) -> set[str]:
    return {
        path.relative_to(art).as_posix()
        for pattern in family.owns
        for path in art.glob(pattern)
        if path.is_file() and path.suffix != ".import"
    }


def compare(family: Family, made: Path, entries: dict[str, object], art: Path) -> Comparison:
    names = sorted(path.relative_to(made).as_posix() for path in made.rglob("*") if path.is_file())
    result = Comparison(len(names), [], [], [], sorted(installed(family, art) - set(names)), [], [], [])
    for name in names:
        if not (art / name).is_file():
            result.new.append(name)
        elif not filecmp.cmp(made / name, art / name, shallow=False):
            how, noise = apart(made / name, art / name)
            if noise:
                result.noise.append((name, how))
            elif how:
                result.changed.append((name, how))
            else:
                result.other_bytes.append(name)
    if entries:
        kept = json.loads((art / SHADOWS_JSON).read_text(encoding="utf-8"))
        result.entries = [key for key, value in entries.items() if kept.get(key) != value]
    for table in family.tables:
        here = art.parent.parent / table.path
        if not here.is_file() or not filecmp.cmp(_tables(made) / table.path, here, shallow=False):
            result.tables.append(table.path)
    return result


def report(comparison: Comparison) -> None:
    others = (comparison.changed, comparison.new, comparison.other_bytes, comparison.noise)
    same = comparison.files - sum(len(names) for names in others)
    print(f"  {comparison.files} files rendered, {same} byte for byte what is installed")
    for words, names in (
        ("the same pixels in other bytes", comparison.other_bytes),
        ("differ by a renderer's noise, which counts as the same", [f"{n}: {how}" for n, how in comparison.noise]),
        ("differ", [f"{name}: {how}" for name, how in comparison.changed]),
        ("rendered and not installed", comparison.new),
        ("installed and not rendered", comparison.not_made),
        (f"entries of {SHADOWS_JSON} that differ", comparison.entries),
        ("tables that differ", comparison.tables),
    ):
        if names:
            print(f"  {len(names)} {words}:")
            for name in names[:12]:
                print(f"    {name}")
            if len(names) > 12:
                print(f"    ... and {len(names) - 12} more")


def install(comparison: Comparison, made: Path, entries: dict[str, object], art: Path) -> int:
    """Puts what differs into the game, and hands back how many. A file whose content is the installed one's, or
    that is a renderer's noise away from it, is left as it is, and nothing is deleted."""
    names = [name for name, _how in comparison.changed] + comparison.new
    for name in names:
        (art / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(made / name, art / name)
    if comparison.entries:
        kept = json.loads((art / SHADOWS_JSON).read_text(encoding="utf-8"))
        kept.update({key: entries[key] for key in comparison.entries})
        (art / SHADOWS_JSON).write_text(json.dumps(kept, indent=1) + "\n", encoding="utf-8")
    for table in comparison.tables:
        shutil.copyfile(_tables(made) / table, art.parent.parent / table)
    return len(names) + len(comparison.entries) + len(comparison.tables)


def listing() -> str:
    lines = ["The modelled families, and the scripts under docs/evidence/ that make them:"]
    for family in FAMILIES:
        lines.append(f"  {family.name:<17} {family.holds}")
        scripts = dict.fromkeys(step.script.removeprefix(f"{EVIDENCE}/") for step in family.steps)
        lines += [f"  {'':<17}   {script}" for script in scripts]
    lines.append(f"Models with no picture in the game have no family. Not a full list of them: {NOT_IN_GAME}.")
    return "\n".join(lines)


def parser() -> argparse.ArgumentParser:
    made = argparse.ArgumentParser(
        prog="tools/render-models.sh",
        description="Renders modelled families again from their models, installs the pictures into art/illustrated/ "
        "and bakes the sheets. With no name it lists the families.",
        epilog="Blender is BLENDER from the environment, else `blender` on the PATH. --check exits 1 where anything "
        "differs.\n"
        f"A picture that differs in at most {NOISE_PIXELS} pixels, each by at most {NOISE_LEVELS} of 255, is a "
        "renderer's noise in every family: it is\nnamed, counts as the same and stays as installed.\n"
        "example: tools/render-models.sh --check policeman street-fixtures",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        allow_abbrev=False,
    )
    made.add_argument("names", nargs="*", metavar="NAME", help="families to render (none: list them)")
    made.add_argument("--all", action="store_true", help="every family")
    made.add_argument("--check", action="store_true", help="compare with what is installed; install and bake nothing")
    made.add_argument("--no-bake", action="store_true", help="install without baking the sheets")
    made.add_argument(
        "--no-card",
        action="store_true",
        help="render the street fixtures, the house fronts and the fronts behind their fire on the processor, not the "
        "graphics card (CUDA) they were made on",
    )
    made.add_argument(
        "--scratch",
        type=Path,
        metavar="DIR",
        help="work in a new folder of this run under DIR and keep it (default: a temporary folder)",
    )
    return made


def chosen(names: Sequence[str], every: bool) -> list[Family]:
    """The families asked for, in the table's order. Raises `ValueError` for what it does not know."""
    known = [family.name for family in FAMILIES]
    unknown = [name for name in names if name not in known]
    if unknown:
        raise ValueError(f"no such family: {', '.join(unknown)} (the families: {', '.join(known)})")
    if every and names:
        raise ValueError("--all takes no names")
    return [family for family in FAMILIES if every or family.name in names]


def headroom(work: Path, count: int) -> bool:
    """The disk preflight every tool that writes a batch runs (`tools/lib_disk_headroom.sh`)."""
    script = 'source tools/lib_disk_headroom.sh; headroom_preflight tools/render-models.sh "$1" "" "model-render:$2"'
    return subprocess.run(["bash", "-c", script, "bash", str(work), str(count)], cwd=ROOT, check=False).returncode == 0


def main(argv: Sequence[str] | None = None) -> int:
    options_parser = parser()
    options = options_parser.parse_args(argv)
    try:
        families = chosen(options.names, options.all)
    except ValueError as error:
        options_parser.error(str(error))
    if not families:
        if options.check or options.no_bake or options.no_card or options.scratch:
            options_parser.error("a flag needs a family's name or --all")
        print(listing())
        return 0
    blender = shutil.which(os.environ.get("BLENDER") or "blender")
    if blender is None:
        print("render-models: no Blender: put `blender` on the PATH or set BLENDER", file=sys.stderr)
        return 127
    blender = str(Path(blender).absolute())
    missing = sorted({s.script for f in families for s in f.steps if not (ROOT / s.script).is_file()})
    if missing:
        print(
            "render-models: not in this checkout (a sparse one: `git sparse-checkout add docs/evidence`):"
            "\n  " + "\n  ".join(missing),
            file=sys.stderr,
        )
        return 1

    work = (options.scratch or Path(tempfile.mkdtemp(prefix="render-models-"))).resolve()
    try:
        return render(work, families, blender, options)
    except BaseException:
        # A call that is stopped removes the folder it made for itself. A failed render keeps it
        # (`render` returns for that one), since its message names it for whoever looks.
        if options.scratch is None:
            shutil.rmtree(work, ignore_errors=True)
        raise


def render(work: Path, families: Sequence[Family], blender: str, options: argparse.Namespace) -> int:
    """Renders `families` in `work`, compares and installs them; the exit status."""
    work.mkdir(parents=True, exist_ok=True)
    if not headroom(work, len(families)):
        if options.scratch is None:
            shutil.rmtree(work)
        return 1
    if options.scratch is not None:
        # A folder of this call's own: what an earlier call left beside it is never taken for this one's.
        work = Path(tempfile.mkdtemp(prefix="run-", dir=work))
    runner = Runner(work, blender, card=not options.no_card)
    art = ROOT / ART
    failed: list[str] = []
    differing: list[str] = []
    for family in families:
        print(f"{family.name}:", flush=True)
        why = ""
        try:
            for step in family.steps:
                runner.run(step)
        except Failed as raised:
            why = str(raised)
        made, entries, missing = gather(family, work)
        comparison = compare(family, made, entries, art)
        missing += comparison.not_made
        if why or missing:
            failed.append(family.name)
            print(f"  FAILED: {why or 'rendered in part'}", file=sys.stderr)
            if missing:
                print(f"  not rendered ({len(missing)}), nothing of this family is installed:", file=sys.stderr)
                print("\n".join(f"    {name}" for name in missing), file=sys.stderr)
            continue
        report(comparison)
        if not comparison.same():
            differing.append(family.name)
        if not options.check:
            print(f"  installed {install(comparison, made, entries, art)}")
            if comparison.new:
                print("  a new picture needs its line in assets/atlases/membership.json")

    status = 1 if failed else 0
    if failed:
        print(f"FAILED: {', '.join(failed)} (scratch kept: {work})", file=sys.stderr)
    if options.check:
        compared = len(families) - len(failed)
        if compared:
            print(f"differ from what is installed: {', '.join(differing) or 'none'} ({compared} compared)")
        if failed:
            print(f"not compared: {', '.join(failed)}")
        status = status or (1 if differing else 0)
    elif failed:
        print("nothing is baked")
    elif not options.no_bake:
        status = subprocess.run(["tools/bake-atlases.sh"], cwd=ROOT, check=False).returncode
    if options.scratch is None and not failed:
        shutil.rmtree(work)
    return status


if __name__ == "__main__":
    # A TERM or a hangup ends the call through `SystemExit`, so `main` removes its scratch folder.
    for stop in (signal.SIGTERM, signal.SIGHUP):
        signal.signal(stop, lambda number, _frame: sys.exit(128 + number))
    sys.exit(main())
