"""The firefighters' arrival before a house with the new front, its windows burning with the new fire.

    uv run python arrival.py --loops DIR --street DIR --men DIR --out DIR [--still SECONDS]... [--sheet] [--clip NAME]...

Run from the root of the repository. It is `arrival.py` of `crisp-toad-the-larger-truck-arrives-2026-12-22`, run from there and
changed in nothing: the truck, the men, the hose, their ways and their shadows are its own, and so are the options but
`--loops`, what `loops.py` wrote. What differs is the street under them, whose house is the one of `beside.py`, laid over the
front the game drew, and `layout.json`, whose water reaches a window of that house. The clips show the street from the top of
the game's view, 133 pixels of the house: its ground floor and the floor over it.
"""

import functools
import importlib.util
import sys
from pathlib import Path

from PIL import Image

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import house as houses  # noqa: E402

spec = importlib.util.spec_from_file_location(
    "arrival", HERE.parent / "crisp-toad-the-larger-truck-arrives-2026-12-22" / "arrival.py"
)
arrival = importlib.util.module_from_spec(spec)
sys.modules["arrival"] = arrival
spec.loader.exec_module(arrival)

FOOT = (112, 133)  # the west end of the house's front, in pixels of the game's picture
HOUSE = houses.House(5, 3, ("shop_cafe", "window_lit_kitchen_bars", "door_green", "window_dark_cat_bars"), escape=2)
arrival.HERE = HERE  # its water is drawn for the `layout.json` of the folder it stands in
arrival.LAYOUT = arrival.json.loads((HERE / "layout.json").read_text(encoding="utf-8"))
arrival.VIEW = (95, 0, 555, 350)
arrival.CLIPS = {
    name: (first, last, arrival.VIEW if times == 1 else view, times, colors)
    for name, (first, last, view, times, colors) in arrival.CLIPS.items()
}


class Street(arrival.Street):
    """The game's pictures of the street with the new house where the game's stood."""

    def __init__(self, folder, fire):
        self.fire = fire
        super().__init__(folder)

    @functools.lru_cache(maxsize=16)  # noqa: B019
    def burning(self, step):
        page = HOUSE.still.copy()
        HOUSE.burning(page, self.fire, step)
        west, down = HOUSE.corner()
        page = page.crop((0, down - FOOT[1], page.width, page.height))
        return page.resize((page.width * arrival.ZOOM, page.height * arrival.ZOOM), Image.Resampling.NEAREST), FOOT[
            0
        ] - west

    def whole(self, number):
        made = super().whole(number).convert("RGBA")
        page, west = self.burning(number * 10 // arrival.FPS % houses.FRAMES)
        made.alpha_composite(page, (west * arrival.ZOOM, 0))
        return made.convert("RGB")


def main():
    at = sys.argv.index("--loops")
    fire = houses.Fire(Path(sys.argv[at + 1]))
    del sys.argv[at : at + 2]
    arrival.Street = functools.partial(Street, fire=fire)
    arrival.main()


if __name__ == "__main__":
    main()
