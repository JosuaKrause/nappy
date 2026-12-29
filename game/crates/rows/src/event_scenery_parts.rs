//! Where the still and the moving parts of a figure lie on its whole picture, each part a span of the drawing's own
//! painter order. They were cut by `tools/split-scenes.py`, which is kept at the tag `last-godot` with the other tools of
//! the game made with Godot: a figure drawn anew has its parts cut and written here again.
//!
//! Replaces `src/events/data/event_scenery_parts.gd`.

/// One picture of a figure drawn in parts: its name, where it lies on the whole and how big it is in px, and whether it
/// moves.
pub type SceneryPart = (&'static str, i32, i32, i32, i32, bool);

pub const LAYERS: &[(&str, &[SceneryPart])] = &[
    (
        "busker_back",
        &[
            ("busker_back_static_0", 0, 2, 29, 42, false),
            ("busker_back_motion_1", 6, 12, 12, 19, true),
            ("busker_back_static_2", 8, 0, 16, 16, false),
        ],
    ),
    (
        "busker_back_diagonal",
        &[
            ("busker_back_diagonal_static_0", 0, 1, 30, 43, false),
            ("busker_back_diagonal_motion_1", 6, 12, 12, 19, true),
            ("busker_back_diagonal_static_2", 8, 0, 17, 16, false),
        ],
    ),
    (
        "busker_front",
        &[
            ("busker_front_static_0", 0, 2, 29, 42, false),
            ("busker_front_motion_1", 8, 12, 14, 15, true),
            ("busker_front_static_2", 8, 0, 16, 26, false),
        ],
    ),
    (
        "busker_front_diagonal",
        &[
            ("busker_front_diagonal_static_0", 0, 1, 30, 43, false),
            ("busker_front_diagonal_motion_1", 8, 12, 15, 17, true),
            ("busker_front_diagonal_static_2", 8, 0, 18, 27, false),
        ],
    ),
    (
        "busker_side",
        &[
            ("busker_side_static_0", 0, 2, 30, 42, false),
            ("busker_side_motion_1", 12, 12, 14, 16, true),
            ("busker_side_static_2", 9, 0, 17, 27, false),
        ],
    ),
    (
        "poster_crew_back",
        &[
            ("poster_crew_back_static_0", 0, 28, 26, 16, false),
            ("poster_crew_back_motion_1", 18, 0, 12, 22, true),
            ("poster_crew_back_static_2", 6, 11, 18, 22, false),
            ("poster_crew_back_motion_3", 2, 0, 12, 33, true),
            ("poster_crew_back_static_4", 7, 0, 16, 16, false),
        ],
    ),
];
