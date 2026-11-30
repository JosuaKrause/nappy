"""Look sheet of the thought bubble's pictures and signs fitted by the bubble's rule, at 4 times the
bubble's size, from the baked pages of a checkout (run from the repository root after
tools/bake-atlases.sh). A Python re-statement of the fit rule of ThoughtBubble, not a capture of
the game: it is for judging the pictures and signs as files before the game code lays them.

  uv run python look-sheet.py OUT.png [OUT_NEW_VS_OLD.png]
"""
import json
import sys
from PIL import Image, ImageChops

Z = 4
FRAME_W, FRAME_H = 66, 46
PAPER_CENTRE = (33, 18)  # in the frame
ALONE = (34, 20)
BESIDE = (28, 20)
SEAT, GAP = 14, 2
LEAST = 0.4
INK = (0x22, 0x1F, 0x28)

reg = json.load(open('assets/atlases/baked/regions.json'))['regions']
pages = {}


def region(name):
    r = reg[name]
    if r['group'] not in pages:
        pages[r['group']] = Image.open(f"assets/atlases/baked/{r['group']}.png").convert('RGBA')
    x, y, w, h = r['rect']
    return pages[r['group']].crop((x, y, x + w, y + h))


def tinted(img, rgb):
    r, g, b, a = img.split()
    r = r.point(lambda v: v * rgb[0] // 255)
    g = g.point(lambda v: v * rgb[1] // 255)
    b = b.point(lambda v: v * rgb[2] // 255)
    return Image.merge('RGBA', (r, g, b, a))


def picture(layers, size):
    """layers: (image, (x, y), tint or None), back to front, on a canvas of size."""
    pic = Image.new('RGBA', size, (0, 0, 0, 0))
    for img, at, tint in layers:
        img = tinted(img, tint) if tint else img
        pic.alpha_composite(img, at)
    return pic


def fit(pic, box):
    w, h = pic.size
    scale = min(1.0, min(box[1] / h, max(box[0] / w, LEAST)))
    kept = min(w, box[0] / scale)
    x0 = (w - kept) / 2
    pic = pic.crop((int(round(x0)), 0, int(round(x0 + kept)), h))
    return pic, scale


def cell(pic, sign=None, frame_name='ui/thought_bubble', box=None, twice=False):
    frame = region(frame_name)
    fw, fh = frame.size
    out = Image.new('RGBA', (fw * Z, fh * Z), (0, 0, 0, 0))
    out.alpha_composite(frame.resize((fw * Z, fh * Z), Image.BILINEAR))
    cx, cy = (fw // 2, 18) if frame_name == 'ui/thought_bubble' else (28, 18)
    if box is None:
        box = BESIDE if sign else ALONE
    pic, scale = fit(pic, box)
    shown = pic.resize((max(1, round(pic.size[0] * scale * Z)), max(1, round(pic.size[1] * scale * Z))), Image.BILINEAR)
    if twice:
        shown = Image.alpha_composite(shown, shown)
    if sign is None:
        out.alpha_composite(shown, (int(cx * Z - shown.size[0] / 2), int(cy * Z - shown.size[1] / 2)))
    else:
        sw = round(pic.size[0] * scale * Z)
        group = sw + (GAP + SEAT) * Z
        left = cx * Z - group / 2
        out.alpha_composite(shown, (int(left), int(cy * Z - shown.size[1] / 2)))
        sg = sign.resize((sign.size[0] * Z, sign.size[1] * Z), Image.BILINEAR)
        seat_c = left + sw + (GAP + SEAT / 2) * Z
        out.alpha_composite(sg, (int(seat_c - sg.size[0] / 2), int(cy * Z - sg.size[1] / 2)))
    return out, scale


def sheet(cells, path, cols=5):
    from PIL import ImageDraw
    cw, ch = FRAME_W * Z + 20, FRAME_H * Z + 34
    rows = (len(cells) + cols - 1) // cols
    img = Image.new('RGBA', (cols * cw, rows * ch), (120, 120, 110, 255))
    d = ImageDraw.Draw(img)
    for i, (label, c, scale) in enumerate(cells):
        x, y = (i % cols) * cw + 10, (i // cols) * ch + 4
        img.alpha_composite(c, (x, y))
        d.text((x, y + c.size[1] + 2), f'{label} @{scale:.2f}', fill=(255, 255, 255, 255))
    img.convert('RGB').save(path)


def named(*parts):
    return picture([(region(n), (0, 0), None) for n in parts], region(parts[0]).size)


def closure():
    panel, sign = region('closures/barrier_across'), region('closures/sign_closed')
    pw, ph = panel.size
    foot = max(ph, sign.size[1] - 2)
    layers = [(panel, (pw * i, foot - ph), None) for i in range(3)]
    layers.append((sign, (pw + (pw - sign.size[0]) // 2, foot + 2 - sign.size[1]), None))
    return picture(layers, (pw * 3, foot + 2))


question, noise = region('ui/hint_sign_question'), region('ui/hint_sign_noise')
mark = region('props/chalk_mark')
mark_tight = mark.crop((3, 3, 29, 29))  # the drawing's bounds (4..28) and a pixel of margin

cells = []
for label, pic, sign in [
    ('tree, alone', named('props/tree_a'), None),
    ('barrier + sign, alone', closure(), None),
    ('hut, alone', named('checkpoints/hut_south'), None),
    ('scaffolding, alone', named('events/scaffolding'), None),
    ('skip, alone', named('events/skip'), None),
    ('pigeon + noise', named('events/pigeon'), noise),
    ('delivery van + noise', named('events/delivery_van'), noise),
    ('skip + noise', named('events/skip'), noise),
    ('moving van + noise', named('events/moving_van'), noise),
    ('leaf blower + noise', named('events/leaf_blower'), noise),
    ('cyclist + noise', named('events/cyclist'), noise),
    ('dog walker + noise', named('events/person'), noise),
    ('chalk mark (ink) + ?', picture([(mark, (0, 0), INK)], mark.size), question),
    ('chalk mark (ink, 26x26 around the drawing) + ?', picture([(mark_tight, (0, 0), INK)], mark_tight.size), question),
    ('chalk mark (ink laid twice, 26x26) + ?', picture([(mark_tight, (0, 0), INK)], mark_tight.size), question),
]:
    c, scale = cell(pic, sign, twice='twice' in label or 'laid twice' in label)
    cells.append((label, c, scale))
# The alternative the design names: chalk white with an ink edge (a dilated ink copy under the mark).
edge = Image.new('RGBA', mark_tight.size, (0, 0, 0, 0))
ink = tinted(mark_tight, INK)
alpha = ink.split()[3].point(lambda v: 255 if v > 0 else 0)
from PIL import ImageFilter
grown = alpha.filter(ImageFilter.MaxFilter(3))
edge.paste(Image.merge('RGBA', (Image.new('L', mark_tight.size, INK[0]), Image.new('L', mark_tight.size, INK[1]),
                                Image.new('L', mark_tight.size, INK[2]), grown)))
white = mark_tight.copy()
white.putalpha(white.split()[3].point(lambda v: 255 if v > 0 else 0))
edge.alpha_composite(white)
c, scale = cell(edge, question)
cells.append(('chalk white, ink edge (rough: the alternative) + ?', c, scale))
sheet(cells, sys.argv[1])

if len(sys.argv) > 2:
    # The wider frame against the old one: a wide barrier beside a sign.
    cmp_cells = []
    for label, pic in [('skip', named('events/skip')), ('moving van', named('events/moving_van')),
                       ('delivery van', named('events/delivery_van'))]:
        c, scale = cell(pic, noise)
        cmp_cells.append((f'{label} + noise, 66x46 frame, 28 px', c, scale))
        old_pic, old_scale = fit(pic, (18, 20))
        cmp_cells.append((f'{label} + noise, paper kept 34 wide: 18 px', cell(pic, noise, box=(18, 20))[0], old_scale))
    sheet(cmp_cells, sys.argv[2], cols=2)
