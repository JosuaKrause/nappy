"""Keeps one frame of a burst as evidence: the frame as it is (--full) or its middle (x 240..1040, y 60..620),
where the cloud over her, her thought and the teaching line stand. Usage: crop-still.py BURST_DIR FRAME OUT.png [--full]"""
import sys
from PIL import Image

burst, frame, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
image = Image.open('%s/frame-%04d.png' % (burst, frame)).convert('RGB')
if '--full' not in sys.argv:
    image = image.crop((240, 60, 1040, 620))
image.save(out, optimize=True)
