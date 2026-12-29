"""The chosen warning at the screen's edge with its yellow sign flashing, as a short clip: the badge stays as it is.

Run at the repository's root after `edge.py`, as `uv run python <this folder>/flashing.py`: it takes the same still with the
sign (`edge-d-across.webp`) and without it (`edge-b-across.webp`) in turn. On 0.5 s, off 0.3 s: 1.25 flashes a second, well
under the three a second above which flashing may harm somebody.
"""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).parent
frames = []
for letter in "db":
    whole = Image.open(HERE / f"edge-{letter}-across.webp").convert("RGB")
    frames.append(whole.crop((110, 0, 1156, whole.height // 3)))
frames[0].save(
    HERE / "edge-d-flashing.clip.webp",
    save_all=True,
    append_images=frames[1:],
    duration=[500, 300],
    loop=0,
    quality=80,
    method=6,
)
