"""Before/after crops of the thought bubble in play, at 2x, from the six full frames under in-play/,
each kept under the name of the telemetry run folder it came from.

usage: python -I in-play.py EVIDENCE_DIR OUT.png
"""
import sys
from PIL import Image, ImageDraw

FRAMES = {
    "lesson-before": "in-play/rig-054503-seed4242-v0.30.0-rc.11-136-gccd9f376e/still/quit-when-still.png",
    "lesson-after": "in-play/rig-054521-seed4242-v0.30.0-rc.11-142-gf42e5cee2/still/quit-when-still.png",
    "main-road-before": "in-play/rig-054419-seed4242-v0.30.0-rc.11-136-gccd9f376e/asked/burst-4514649-001/frame-0036.png",
    "main-road-after": "in-play/rig-054547-seed4242-v0.30.0-rc.11-142-gf42e5cee2/asked/burst-4544489-001/frame-0036.png",
    "signal-before": "in-play/rig-054433-seed4242-v0.30.0-rc.11-136-gccd9f376e/asked/burst-4526999-001/frame-0036.png",
    "signal-after": "in-play/rig-054533-seed4242-v0.30.0-rc.11-142-gf42e5cee2/asked/burst-4698022-001/frame-0036.png"
}
ROWS = [("lesson", (560, 140, 900, 420)), ("main-road", (380, 140, 720, 420)),
        ("signal", (470, 80, 810, 360))]
LABEL = 28
src, out = sys.argv[1], sys.argv[2]
w, h = 340 * 2, 280 * 2
sheet = Image.new("RGB", (w * 2 + 30, (h + LABEL) * len(ROWS) + LABEL), "white")
draw = ImageDraw.Draw(sheet)
draw.text((10, 6), "before (main, ccd9f376e)", fill="black")
draw.text((w + 20, 6), "after (this branch, f42e5cee2)", fill="black")
for i, (name, box) in enumerate(ROWS):
    y = LABEL + i * (h + LABEL)
    draw.text((10, y + 6), name, fill="black")
    for j, side in enumerate(("before", "after")):
        crop = Image.open(f"{src}/{FRAMES[name + '-' + side]}").convert("RGB").crop(box)
        sheet.paste(crop.resize((w, h), Image.NEAREST), (10 + j * (w + 10), y + LABEL))
sheet.save(out)
