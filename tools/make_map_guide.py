"""Draws docs/briefs/world_map/guide.jpg: the old painted map (world_map_with_forges.png) with its pins and wrong names
taken off and today's names put where canon has them. It is a layout guide to upload with the Gemini prompt in
docs/briefs/2026-12-24-world-map-prompt.md, not finished art. Run: python3 tools/make_map_guide.py"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont

im = Image.open('world_map_with_forges.png').convert('RGB').crop((0, 0, 1024, 871))
mask = Image.new('L', im.size, 0)
m = ImageDraw.Draw(mask)
PINS = [(340, 250), (415, 218), (470, 255), (368, 150), (548, 199), (645, 268), (706, 292), (600, 303), (500, 187), (348, 289),
        (318, 373), (310, 392), (302, 432), (297, 533), (319, 500), (268, 392), (265, 468), (236, 437), (352, 503), (398, 424),
        (332, 350), (440, 468), (408, 563), (622, 323), (782, 372), (512, 512), (648, 492), (768, 512), (470, 452), (306, 361),
        (252, 367), (436, 440), (396, 589), (222, 503), (582, 480), (300, 791), (432, 88), (376, 458)]
for x, y in PINS:
    m.ellipse((x - 12, y - 12, x + 12, y + 12), fill=255)
for box in [(303, 327, 472, 354), (268, 387, 438, 414), (686, 253, 860, 283), (878, 314, 918, 334), (736, 480, 784, 500),
            (254, 345, 332, 366), (235, 450, 290, 469), (729, 340, 806, 379), (334, 434, 442, 496), (536, 510, 762, 540), (299, 240, 342, 259),
            (333, 407, 394, 426), (534, 153, 686, 186), (484, 253, 712, 283), (580, 288, 744, 338), (246, 398, 282, 422),
            (358, 565, 464, 608), (228, 770, 346, 834)]:
    m.rectangle(box, fill=255)
a = np.asarray(im).astype(float)
hole = np.asarray(mask) > 0
a[hole] = a[~hole].mean(0)
for _ in range(500):                                   # let the surrounding colours flow into the holes
    b = (np.roll(a, 1, 0) + np.roll(a, -1, 0) + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 4
    a[hole] = b[hole]
Z = 2
im = Image.fromarray(a.astype('uint8')).resize((1024 * Z, 871 * Z), Image.LANCZOS)
d = ImageDraw.Draw(im)
F = '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
INK, HALO, BLUE = (30, 20, 12), (250, 244, 228), (96, 150, 178)


def text(x, y, s, size=11, anchor='lm'):
    d.multiline_text((x * Z, y * Z), s, font=ImageFont.truetype(F, size * Z), fill=INK, anchor=anchor, align='center',
                     stroke_width=4, stroke_fill=HALO, spacing=4)


def dot(x, y, ruin=False):
    r = 3.2 * Z
    d.ellipse((x * Z - r, y * Z - r, x * Z + r, y * Z + r), fill=HALO if ruin else INK, outline=INK, width=3)


def line(pts, fill, w):
    d.line([(x * Z, y * Z) for x, y in pts], fill=fill, width=w, joint='curve')


# the drowned lake: old shoreline, then the water, then the bell tower
d.ellipse((498 * Z, 178 * Z, 596 * Z, 238 * Z), fill=(188, 176, 140), outline=INK, width=2)
d.ellipse((510 * Z, 186 * Z, 584 * Z, 230 * Z), fill=BLUE, outline=INK, width=3)
d.rectangle((544 * Z, 196 * Z, 550 * Z, 210 * Z), fill=HALO, outline=INK, width=2)
d.polygon([(542 * Z, 196 * Z), (552 * Z, 196 * Z), (547 * Z, 188 * Z)], fill=INK)
for i in range(9):                                      # the upper Scar: cliffs running north-east from the lake
    x, y = 604 + i * 7, 186 - i * 6
    line([(x, y), (x + 5, y - 4)], INK, 5)
    line([(x + 2, y - 2), (x + 5, y + 5)], INK, 2)
# Kindra's water: down from the southern mountains, held by the dam, then to Marrow
d.ellipse((470 * Z, 292 * Z, 496 * Z, 308 * Z), fill=BLUE, outline=INK, width=3)
line([(470, 288), (478, 302)], INK, 9)
line([(472, 292), (462, 276), (452, 258), (438, 240)], BLUE, 6)
# the rift: a long arm of water; the capital stands on both banks where it narrows
line([(322, 372), (316, 395), (306, 420), (301, 446), (298, 468)], INK, 34)
line([(322, 374), (316, 395), (306, 420), (301, 446), (298, 468)], BLUE, 27)
# the smugglers' way: the monsoon coast's south-east edge, over the mountains, to the southern river cities
line([(930, 640), (922, 610), (936, 585), (926, 560), (934, 530), (940, 508)], (120, 84, 50), 5)

# the monastery (Q370), and its paths from Kindra and to the capital
line([(456, 280), (436, 300), (412, 322)], (120, 84, 50), 5)
line([(400, 332), (372, 366), (344, 410), (316, 462)], (120, 84, 50), 5)
d.rectangle((397 * Z, 316 * Z, 417 * Z, 330 * Z), fill=HALO, outline=INK, width=3)
d.rectangle((403 * Z, 305 * Z, 410 * Z, 318 * Z), fill=HALO, outline=INK, width=3)
d.polygon([(401 * Z, 305 * Z), (412 * Z, 305 * Z), (406 * Z, 296 * Z)], fill=INK)
text(392, 322, 'the monastery', 11, 'rm')
for x, y, s, size in [(545, 158, 'THE DROWNED MARCH', 15), (800, 165, 'THE TAIGA', 14), (598, 268, 'THE HIGH PLATEAU', 15),
                      (690, 318, 'THE HERD LANDS', 12), (390, 470, 'THE\nASHLAND', 14), (412, 582, 'THE GLASS\nFLATS', 13),
                      (650, 525, 'THE SALT DESERT', 17), (530, 425, 'THE THROAT', 12), (545, 360, 'THE SHOULDER', 12), (290, 822, 'THE SCATTERED\nISLES', 14)]:
    text(x, y, s, size, 'mm')
line([(505, 432), (470, 472)], INK, 3)                  # the Throat is the one gap in the wall
line([(498, 366), (478, 392)], INK, 3)                  # the Shoulder is the wall itself
for x, y, s, side, ruin in [
        (340, 250, 'Vetch', 'r', 0), (335, 119, 'Halder', 'r', 0), (433, 234, 'Marrow', 'l', 0), (460, 274, 'Kindra', 'r', 0),
        (673, 146, 'Kolm (ruin)', 'l', 1), (706, 236, 'Ostrova', 'l', 0), (286, 471, 'Kaisareia', 'r', 0),
        (311, 471, '', 'l', 0), (254, 494, 'Anthe', 'r', 0), (214, 438, 'the stranded\nharbour (ruin)', 'l', 1),
        (297, 543, 'Thessala', 'l', 0), (236, 396, 'Nikaia', 'l', 0), (368, 434, 'Vashti', 'l', 0),
        (350, 502, 'Sardeis (ruin)', 'l', 1), (740, 490, 'Esselt', 'r', 0), (926, 324, 'Cyrgus', 'r', 0),
        (951, 386, 'Eresh', 'l', 0), (711, 757, 'Sindar', 'r', 0), (398, 776, 'Pelagos', 'l', 0)]:
    dot(x, y, bool(ruin))
    if s:
        text(x + (7 if side == 'l' else -7), y, s, 11, 'lm' if side == 'l' else 'rm')
im.save('docs/briefs/world_map/guide.jpg', quality=88)
