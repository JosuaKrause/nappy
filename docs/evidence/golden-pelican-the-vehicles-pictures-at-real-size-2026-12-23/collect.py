"""Lays one modelled vehicle's pictures out under the game's names, from what its model's scripts wrote.

    uv run python collect.py --vehicle NAME --out DIR --models DIR [--models DIR ...] [overlays]

`--models` is a folder holding pictures as the model's script writes them or as its record keeps them: `<model>_<way>.png`
(and `_body`, `_wheels`, `_wheels_N` for one that drives), `report.json` and `shadow/`. The pictures of a wheel's later
steps may lie in the same folder under `_wheels_1` and `_wheels_2`, or come from a render of their own with
`--step 1=DIR --step 2=DIR`.

Overlays, where the vehicle has them: `--doors` is the folder `patches.py` wrote, or its `patches.zip` with `doors.json`
beside it. `--seller` and `--worker` are a folder holding the small pictures and `measures.json` as `steps.py cut` writes
them; `--seller-renders` and `--worker-renders` are the whole renders, which are cut here by the same `steps.py`.

Under `--out` it writes `event-vehicles/` (the pictures, and `<name>_places.json` with each way's canvas, the empty rows
under what is drawn and the top left corner of each small picture), `long-shadows/` and `shadows.json` (each vehicle's
shadow canvas and ground point, added to what the file holds already).

One vehicle's shadows share one canvas and one ground point: where its renders differ in them, each is set on a canvas
large enough for all, with the ground points on one another.
"""

from __future__ import annotations

import argparse
import importlib.util
import json
import sys
import tempfile
import zipfile
from collections.abc import Sequence
from dataclasses import dataclass, field
from io import BytesIO
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
SELLER = EVIDENCE / "rosy-kestrel-the-seller-does-something-2026-12-21" / "steps.py"
WORKER = EVIDENCE / "silver-alpaca-the-worker-goes-up-and-down-2026-12-21" / "steps.py"

EIGHT = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
STREETS = ("east", "south", "west", "north")
# The two pictures a wheel goes through after its first, and the ways it is seen from an end, where it has one only.
STEPS = (1, 2)
END_ON = ("south", "north")


@dataclass(frozen=True)
class Vehicle:
    """A vehicle whose pictures are a model's own: the ways the game can head it, and whether it drives, which is a
    body and its wheels apart where one that only parks is its one picture."""

    ways: tuple[str, ...]
    drives: bool = False


PLAIN: dict[str, Vehicle] = {
    "unmarked_van": Vehicle(EIGHT, drives=True),
    "army_truck": Vehicle(EIGHT, drives=True),
    "riot_van": Vehicle(STREETS),
    "delivery_van": Vehicle(STREETS),
    "boxy_truck": Vehicle(STREETS),
    "mail_truck": Vehicle(STREETS),
    "moving_van": Vehicle(STREETS),
    "ice_cream_truck": Vehicle(STREETS),
    "backing_truck": Vehicle(("east", "west")),
    "repair_van_cones": Vehicle(STREETS),
}

# Each burnt-out car's two pictures, as the headings they show: its side, then one of its ends, as `burnt_out_cars.py`
# turns it (`KINDS`): 90 degrees from heading east is heading north, the rear nearest the viewer. A test in
# `tools/test_render_models.py` holds the installed end pictures to those turns.
WRECKS = {
    "shut": ("east", "north"),
    "hood": ("east", "south"),
    "trunk": ("west", "north"),
    "rusted": ("west", "south"),
}


@dataclass
class Made:
    """One vehicle's pictures on their way out: the files by their game names, each way's shadow with its ground
    point, and the corner of every small picture."""

    name: str
    pictures: dict[str, Image.Image] = field(default_factory=dict)
    shadows: dict[str, tuple[Image.Image, tuple[int, int]]] = field(default_factory=dict)
    bodies: dict[str, list[Image.Image]] = field(default_factory=dict)
    overlays: dict[str, tuple[int, int]] = field(default_factory=dict)

    def picture(self, way: str, suffix: str, image: Image.Image) -> None:
        """A picture of the vehicle itself, which counts for its way's canvas and empty rows."""
        self.pictures[f"{self.name}_{way}{suffix}"] = image
        self.bodies.setdefault(way, []).append(image)

    def overlay(self, way: str, what: str, image: Image.Image, corner: Sequence[int]) -> None:
        """A small picture laid on the vehicle's, its top left corner counted from the vehicle's."""
        self.pictures[f"{self.name}_{way}_{what}"] = image
        self.overlays[f"{way}_{what}"] = (corner[0], corner[1])


class Sources:
    """The folders `--models` names, asked for a file by its name inside them."""

    def __init__(self, folders: Sequence[Path]) -> None:
        self.folders = [folder.resolve() for folder in folders]

    def find(self, name: str) -> Path:
        for folder in self.folders:
            if (folder / name).is_file():
                return folder / name
        raise SystemExit(f"collect.py: no {name} in {', '.join(map(str, self.folders))}")

    def picture(self, name: str) -> Image.Image:
        return opened(self.find(name))

    def shadow(self, name: str, key: str) -> tuple[Image.Image, tuple[int, int]]:
        """The long shadow `shadow/<name>.png` and its ground point, as the report beside the folder has it: under
        `key` where one report covers several things, or the folder's one where `key` is empty."""
        found = self.find(f"shadow/{name}.png")
        report = json.loads((found.parent.parent / "report.json").read_text(encoding="utf-8"))["shadow"]
        anchor = (report[key] if key else report)["anchor"]
        return opened(found), (anchor[0], anchor[1])


def opened(path: Path) -> Image.Image:
    with Image.open(path) as picture:
        return picture.convert("RGBA")


def plain(name: str, sources: Sources, steps: dict[int, Sources]) -> Made:
    """A vehicle whose pictures are its model's own."""
    made, vehicle = Made(name), PLAIN[name]
    for way in vehicle.ways:
        if not vehicle.drives:
            made.picture(way, "", sources.picture(f"{name}_{way}.png"))
        else:
            made.picture(way, "", sources.picture(f"{name}_{way}_body.png"))
            made.picture(way, "_wheels", sources.picture(f"{name}_{way}_wheels.png"))
            for step in () if way in END_ON else STEPS:
                rolled = (
                    steps[step].picture(f"{name}_{way}_wheels.png")
                    if step in steps
                    else sources.picture(f"{name}_{way}_wheels_{step}.png")
                )
                made.picture(way, f"_wheels_{step}", rolled)
        made.shadows[way] = sources.shadow(f"{name}_{way}", "")
    return made


def wrecks(sources: Sources) -> list[Made]:
    """The four burnt-out cars, each with its side and one of its ends."""
    cars = []
    for kind, ways in WRECKS.items():
        made = Made(f"burnt_out_car_{kind}")
        for way, word in zip(ways, ("burnt_out_car", "burnt_out_car_vertical"), strict=True):
            made.picture(way, "", sources.picture(f"{word}_{kind}.png"))
            made.shadows[way] = sources.shadow(f"{word}_{kind}", f"{word}_{kind}")
        cars.append(made)
    return cars


def cut_by(script: Path, renders: Path, folder: Path, **options: object) -> None:
    """Cuts the small pictures out of the whole renders with the record's own `steps.py`, into `folder`."""
    spec = importlib.util.spec_from_file_location("record_steps", script)
    assert spec is not None and spec.loader is not None
    steps = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = steps
    spec.loader.exec_module(steps)
    steps.FOLDER = folder
    folder.mkdir(parents=True, exist_ok=True)
    steps.cut(argparse.Namespace(renders=renders.resolve(), **options))


def places_of(folder: Path) -> dict[str, list[int]]:
    """The corner of each view's small pictures, as `steps.py cut` wrote it into `measures.json`."""
    measures = json.loads((folder / "measures.json").read_text(encoding="utf-8"))
    key = next(key for key in measures if key.startswith("where a small picture's top left corner"))
    return {view: place["at"] for view, place in measures[key].items()}


def seller(made: Made, folder: Path) -> None:
    """The one who sells in the window, a small picture each step: beside the window from the side, and from an end
    only the arm that comes out on either side. Only the headings the truck parks in are taken."""
    for view, corner in places_of(folder).items():
        way, _, side = view.partition("_")
        if way not in PLAIN[made.name].ways:
            continue
        for path in sorted((folder / "seller").glob(f"seller_{view}_*.png")):
            step = path.stem.removeprefix(f"seller_{view}_")
            # The pictures of one side of an end view also match the way's own name.
            if not side and step.startswith(("left_", "right_")):
                continue
            what = "_".join(part for part in ("seller", side, step) if part)
            made.overlay(way, what, opened(path), corner)


def repair_van(sources: Sources, folder: Path) -> Made:
    """The repair van with nobody in the hole, and the man who goes up and down in it, one small picture each step.
    Heading down the screen the site stands in front of the nose."""
    made = Made("repair_van")
    corners = places_of(folder)
    for way in STREETS:
        view = "south_ahead" if way == "south" else way
        model = "repair_van_ahead" if way == "south" else "repair_van"
        made.picture(way, "", opened(folder / "empty" / f"{view}.png"))
        for path in sorted((folder / "worker").glob(f"{view}_*.png")):
            made.overlay(way, f"worker_{path.stem.removeprefix(f'{view}_')}", opened(path), corners[view])
        made.shadows[way] = sources.shadow(f"{model}_{way}", "")
    return made


def doors(made: Made, given: Path) -> None:
    """The vehicle's doors, open or on their way, as `patches.py` cuts them: from its folder, or from its zip with
    `doors.json` beside it."""
    beside = given.parent if given.suffix == ".zip" else given
    places = json.loads((beside / "doors.json").read_text(encoding="utf-8"))[made.name]
    archive = zipfile.ZipFile(given) if given.suffix == ".zip" else None
    for way, by_door in places.items():
        for door, (x, y, _wide, _high) in by_door.items():
            for n in range(1, 10):
                entry = f"{made.name}/{made.name}_{way}_{door}_{n}.png"
                if archive is not None and entry in archive.namelist():
                    picture = Image.open(BytesIO(archive.read(entry))).convert("RGBA")
                elif archive is None and (given / entry).is_file():
                    picture = opened(given / entry)
                else:
                    break
                made.overlay(way, f"door_{door}_{n}", picture, (x, y))


def empty_rows(pictures: Sequence[Image.Image]) -> int:
    """The rows under the lowest drawn one, over all the pictures of one way."""
    boxes = [picture.getchannel("A").getbbox() for picture in pictures]
    return pictures[0].height - max(box[3] for box in boxes if box is not None)


def one_canvas(
    shadows: dict[str, tuple[Image.Image, tuple[int, int]]],
) -> tuple[dict[str, Image.Image], tuple[int, int], tuple[int, int]]:
    """Every way's shadow on one canvas with one ground point, the pictures untouched where they agree already."""
    left = max(anchor[0] for _picture, anchor in shadows.values())
    top = max(anchor[1] for _picture, anchor in shadows.values())
    wide = left + max(picture.width - anchor[0] for picture, anchor in shadows.values())
    high = top + max(picture.height - anchor[1] for picture, anchor in shadows.values())
    set_on = {}
    for way, (picture, anchor) in shadows.items():
        if picture.size == (wide, high) and anchor == (left, top):
            set_on[way] = picture
            continue
        canvas = Image.new("RGBA", (wide, high))
        canvas.paste(picture, (left - anchor[0], top - anchor[1]))
        set_on[way] = canvas
    return set_on, (wide, high), (left, top)


def write(made: Made, out: Path) -> None:
    vehicles, shadows = out / "event-vehicles", out / "long-shadows"
    vehicles.mkdir(parents=True, exist_ok=True)
    shadows.mkdir(parents=True, exist_ok=True)
    for name, picture in made.pictures.items():
        picture.save(vehicles / f"{name}.png", optimize=True)
    set_on, canvas, anchor = one_canvas(made.shadows)
    for way, picture in set_on.items():
        picture.save(shadows / f"{made.name}_{way}.png", optimize=True)
    places = {
        "canvas": {way: list(pictures[0].size) for way, pictures in made.bodies.items()},
        "empty rows": {way: empty_rows(pictures) for way, pictures in made.bodies.items()},
        "overlays": {what: list(corner) for what, corner in sorted(made.overlays.items())},
    }
    (vehicles / f"{made.name}_places.json").write_text(json.dumps(places, indent=1) + "\n", encoding="utf-8")
    written = out / "shadows.json"
    entries = json.loads(written.read_text(encoding="utf-8")) if written.is_file() else {}
    entries[made.name] = {"canvas": list(canvas), "anchor": list(anchor), "pictures": len(set_on)}
    written.write_text(json.dumps(entries, indent=1) + "\n", encoding="utf-8")
    print(f"{made.name}: {len(made.pictures)} pictures, {len(set_on)} shadows")


def stepped(given: str) -> tuple[int, Path]:
    number, _, folder = given.partition("=")
    if number not in {str(step) for step in STEPS} or not folder:
        raise argparse.ArgumentTypeError(f"wants 1=DIR or 2=DIR, not {given!r}")
    return int(number), Path(folder)


def parser() -> argparse.ArgumentParser:
    made = argparse.ArgumentParser(
        prog="collect.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter, allow_abbrev=False
    )
    made.add_argument("--vehicle", required=True, choices=(*PLAIN, "repair_van", "burnt_out_cars"), help="which")
    made.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    made.add_argument("--models", type=Path, action="append", default=[], help="a folder of its model's pictures")
    made.add_argument("--step", type=stepped, action="append", default=[], help="N=DIR: its wheels at step N")
    made.add_argument("--doors", type=Path, help="the doors: the folder of `patches.py`, or its zip")
    made.add_argument("--seller", type=Path, help="the folder of the cut seller")
    made.add_argument("--seller-renders", type=Path, help="the whole renders of the seller, to cut here")
    made.add_argument("--worker", type=Path, help="the folder of the cut worker")
    made.add_argument("--worker-renders", type=Path, help="the whole renders of the worker, to cut here")
    return made


def main(argv: Sequence[str] | None = None) -> int:
    options = parser().parse_args(argv)
    sources = Sources(options.models)
    steps = {number: Sources([folder]) for number, folder in options.step}
    with tempfile.TemporaryDirectory(prefix="collect-") as scratch:
        if options.vehicle == "burnt_out_cars":
            cars = wrecks(sources)
        elif options.vehicle == "repair_van":
            folder = options.worker
            if options.worker_renders:
                folder = Path(scratch)
                cut_by(WORKER, options.worker_renders, folder, view=None)
            if folder is None:
                parser().error("the repair van wants --worker or --worker-renders")
            cars = [repair_van(sources, folder.resolve())]
        else:
            made = plain(options.vehicle, sources, steps)
            if options.doors:
                doors(made, options.doors.resolve())
            if options.vehicle == "ice_cream_truck":
                folder = options.seller
                if options.seller_renders:
                    folder = Path(scratch)
                    cut_by(SELLER, options.seller_renders, folder)
                if folder is None:
                    parser().error("the ice cream truck wants --seller or --seller-renders")
                seller(made, folder.resolve())
            cars = [made]
        for made in cars:
            write(made, options.out.resolve())
    return 0


if __name__ == "__main__":
    sys.exit(main())
