"""Where everything of the crash stands, what its people do and when: what the scripts beside this file share.

Plain numbers, read by `cars.py` and `people.py` inside Blender and by `compose.py` outside of it. A place is in the
game's pixels from the event's own spot, x to the right and y down the screen, and is where somebody's feet are.

There are two layouts. "today" is the crash at the size the cars have today on today's streets, and is what the names at
the top of this file hold. "real" is the cars at their real size beside people, on the streets planned for them (the
size study's Q, pull request #2338): a sidewalk of 64 everywhere, a road of 96 on a street that runs up the picture and of
64 on one that runs across. `at()` puts a layout's names in their place, and `LAYOUTS` holds both.
"""

# The two streets: one that runs north to south, whose crash lies across the screen, and one that runs east to west.
STREETS = ("north-south", "east-west")
# The middle of the wreck, which lies between today's two solid bodies.
WRECK = {"north-south": (-8.0, 0.0), "east-west": (0.0, -1.0)}
# Today's two solid bodies (`EventCatalogue._car_accident_parts()`): blue's, red's, and their radius.
BODIES = {"north-south": ((-22.1, 0.0), (5.8, 0.0)), "east-west": ((0.0, -11.5), (0.0, 9.6))}
BODY = 14.0

# How the cars lie: each turned by so many degrees out of its lane, so far back along the street from the middle of the
# wreck and so far to its own side of it, in the model's pixels.
TURNED, ALONG, ASIDE = 20.0, 11.0, 14.0
# Where a car is pointed at, in the model's pixels from the middle of the wreck: along, aside, up.
POINTED_AT = {"red": (2.0, -8.0, 9.0), "blue": (4.0, 12.0, 11.0)}

# Who stands where. The two drivers stand on the road at the end of the wreck, face to face.
PLACES = {
    "north-south": {
        "red driver": (26.0, -21.0),
        "blue driver": (-1.0, -23.0),
        "phone": (-79.0, -2.0),
        "mouth": (79.0, -2.0),
    },
    "east-west": {"red driver": (59.0, 13.0), "blue driver": (32.0, 11.0), "phone": (0.0, 92.0), "mouth": (0.0, -54.0)},
}
# How wide the road is, and each sidewalk, on each street; and how large the cars are, 1 being their size on the street
# today. The people keep their size.
ROAD = {"north-south": 64.0, "east-west": 64.0}
SIDEWALK = 64.0
CARS = 1.0
# How far the steam is moved across the picture and up from where `cars.py` heaps it, in the model's pixels at today's
# size, so that it rises behind the red car's hood wherever the hood is.
STEAM = {"north-south": (0.0, 0.0), "east-west": (0.0, 0.0)}

# Which view each is drawn in, and whether it is mirrored: the red car's driver faces west, the blue one's east.
SEEN = {
    "north-south": {
        "red driver": ("side", True),
        "blue driver": ("side", False),
        "phone": ("front_diagonal", False),
        "mouth": ("front_diagonal", True),
    },
    "east-west": {
        "red driver": ("side", True),
        "blue driver": ("side", False),
        "phone": ("back", False),
        "mouth": ("front", False),
    },
}

# One round of the argument: what the red car's driver does, what the blue one's does, and for how many milliseconds.
ARGUMENT = [
    # "You drove into my car!"
    ("points at the other car", "listens", 550),
    ("pulls the hand back", "listens", 200),
    ("points at the other car", "shakes his head, one way", 350),
    ("pulls the hand back", "shakes his head, the other way", 250),
    ("points at the other car", "shakes his head, one way", 350),
    ("points at his own car", "shakes his head, the other way", 300),
    ("points at his own car", "listens", 800),
    ("drops his arms", "listens", 150),
    ("throws his arms up", "listens", 750),
    ("drops his arms", "his hands half out", 200),
    # "Me? You did not look!"
    ("folds his arms", "spreads his hands", 800),
    ("folds his arms", "a hand on his chest", 750),
    ("folds his arms", "his hands half out", 200),
    ("folds his arms", "points at the red car", 500),
    ("shakes his head", "points at the red car", 500),
    ("folds his arms", "points at the red car", 250),
    ("folds his arms", "points at the other man", 550),
    # Both at once.
    ("drops his arms", "points at the other man", 200),
    ("throws his arms up", "points at the other man", 350),
    ("throws his arms up", "shakes his head, one way", 300),
    ("throws his arms up", "shakes his head, the other way", 250),
    ("drops his arms", "shakes his head, one way", 200),
    ("folds his arms", "listens", 500),
    ("shakes his head", "listens", 350),
    ("pulls the hand back", "listens", 200),
]
# What the two who look on do, each in a round of its own that lasts as long as the argument's.
LOOKING_ON = {
    "phone": [
        ("holds the phone up", 2600),
        ("follows to the left", 1500),
        ("holds the phone up", 1700),
        ("follows to the right", 1800),
        ("holds the phone up", 900),
        ("looks at the picture", 1300),
    ],
    "mouth": [
        ("a hand to the mouth", 2300),
        ("shakes the head, one way", 450),
        ("a hand to the mouth", 250),
        ("shakes the head, the other way", 450),
        ("shakes the head, one way", 450),
        ("a hand to the mouth", 2600),
        ("a hand to the cheek", 2000),
        ("a hand to the mouth", 1300),
    ],
}

LAYOUTS = {
    "today": {
        name: globals()[name]
        for name in (
            "WRECK",
            "BODIES",
            "TURNED",
            "ALONG",
            "ASIDE",
            "POINTED_AT",
            "PLACES",
            "ROAD",
            "SIDEWALK",
            "CARS",
            "STEAM",
        )
    },
    # At real size the wreck lies by the ground the cars stand on, and nothing else: that ground has to shut the road and
    # stay off the sidewalks. Two cars side by side in their lanes take 93 of a road of 96, so they lie nearly straight,
    # nose to nose, their left halves crushed into each other. There are no solid bodies of today's to keep.
    "real": {
        "WRECK": {"north-south": (0.0, 0.0), "east-west": (0.0, 0.0)},
        "BODIES": {"north-south": (), "east-west": ()},
        "TURNED": 9.0,
        "ALONG": 15.0,
        "ASIDE": 8.5,
        "POINTED_AT": {"red": (2.0, -6.0, 9.0), "blue": (4.0, 8.0, 11.0)},
        "PLACES": {
            "north-south": {
                "red driver": (24.0, -62.0),
                "blue driver": (-3.0, -64.0),
                "phone": (-95.0, -2.0),
                "mouth": (95.0, -2.0),
            },
            "east-west": {
                "red driver": (92.0, 14.0),
                "blue driver": (65.0, 12.0),
                "phone": (0.0, 92.0),
                "mouth": (0.0, -54.0),
            },
        },
        "ROAD": {"north-south": 96.0, "east-west": 64.0},
        "SIDEWALK": 64.0,
        "CARS": 1.9,
        "STEAM": {"north-south": (5.0, -3.0), "east-west": (-1.5, 0.0)},
    },
}


def at(name):
    """Puts the names of a layout in their place, for the scripts that read them from this module."""
    globals().update(LAYOUTS[name])
