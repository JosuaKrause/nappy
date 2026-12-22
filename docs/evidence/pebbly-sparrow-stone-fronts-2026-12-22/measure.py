"""Says how large the winged figure's ring and the horns' panel are on their house, in its windows and courses.

    uv run --with numpy==2.3.5 python measure.py

The points were read by eye off the photos of `docs/reference/` named here, in px. A window's four corners say how the
wall lies in the photo; the ring, laid flat by them, is measured in that window's width and height. The horns' photo
shows no whole window, so their panel is measured in courses of stone, and a course in the window of the first photo.
"""

import numpy as np

SQUARE = ((0, 0), (1, 0), (1, 1), (0, 1))
# For each photo: the corners of a window's hole in the wall, from the top left clockwise; points on the ring's edge.
RING = {
    "facade-stone-below-brick-above-01": (
        ((746, 440), (957, 422), (974, 717), (721, 707)),
        ((1011, 552), (1030, 500), (1060, 476), (1100, 464), (1150, 469), (1200, 497), (1230, 540), (1239, 570),
         (1230, 605), (1200, 634), (1150, 646), (1100, 640), (1050, 616), (1020, 582)),
    ),
    "ornament-roundel-relief-01": (
        ((263, 232), (374, 268), (404, 481), (279, 454)),
        ((106, 300), (110, 270), (125, 249), (150, 241), (175, 245), (200, 258), (225, 285), (240, 320), (242, 345),
         (232, 372), (215, 386), (190, 388), (165, 380), (140, 362), (120, 338)),
    ),
}  # fmt: skip
COURSES = ((960, 470), (965, 525), (968, 583), (970, 650))  # joints beside the window of the first photo
PANEL, PANELS_COURSES = (322, 210), (312, 470)  # the horns' panel, and the joints over and under a course beside it


def flat(corners):
    """What takes a point of the photo to the wall, where the window is one wide and one high."""
    rows = []
    for (x, y), (u, v) in zip(corners, SQUARE, strict=True):
        rows += [[x, y, 1, 0, 0, 0, -u * x, -u * y, -u], [0, 0, 0, x, y, 1, -v * x, -v * y, -v]]
    way = np.linalg.svd(np.array(rows, float))[2][-1].reshape(3, 3)

    def place(point):
        x, y, w = way @ np.array([*point, 1.0])
        return np.array([x / w, y / w])

    return place


def ellipse(points):
    """The middle and the width and height of the ellipse nearest to the points."""
    points = np.array(points)
    middle, wide = points.mean(axis=0), points.std()
    x, y = ((points - middle) / wide).T
    a, b, c, d, e, f = np.linalg.svd(np.c_[x * x, x * y, y * y, x, y, np.ones_like(x)])[2][-1]
    form = np.array([[a, b / 2], [b / 2, c]])
    at = np.linalg.solve(-2 * form, [d, e])
    return at * wide + middle, 2 * wide * np.sqrt(np.diag(np.linalg.inv(form)) * (at @ form @ at - f))


def main():
    for name, (window, ring) in RING.items():
        place = flat(window)
        at, size = ellipse([place(point) for point in ring])
        print(f"{name}: the ring is {size[0]:.2f} of a window wide and {size[1]:.2f} high, its middle at {at[1]:.2f}")
    place = flat(RING["facade-stone-below-brick-above-01"][0])
    course = float(np.diff([place(point)[1] for point in COURSES]).mean())
    ring = ellipse([place(point) for point in RING["facade-stone-below-brick-above-01"][1]])[1]
    wide, high = (side / (PANELS_COURSES[1] - PANELS_COURSES[0]) for side in PANEL)
    print(
        f"a course is {course:.2f} of a window high; the horns' panel is {wide:.1f} courses wide and {high:.1f} high,"
    )
    # The ring is round, so its two numbers say how a window's width and height compare.
    print(f"which is {wide * course * ring[0] / ring[1]:.2f} of a window's width and {high * course:.2f} of its height")


if __name__ == "__main__":
    main()
