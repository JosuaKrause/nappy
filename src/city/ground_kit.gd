class_name GroundKit
extends RefCounted
## **The pictures the ground is laid from**, the family `art/illustrated/ground/`: each picture's name and size, and the
## number it goes by as a source of the ground's tile set. The pictures are cut from the models of
## `docs/evidence/sandy-penguin-the-ground-2026-12-19/`; where each one lies is `GroundPaving`'s.
##
## A floor is the picture of a ground source of its own (`assets/ground_tileset.tres` names it) and is laid by its place
## in the city. Everything else lies on a floor and leaves it clear round itself: a strip repeats along its street, a thing
## lies once.
##
## Data only: it names pictures, and no place in the city.

## Where the family is among the baked regions.
const FOLDER := "illustrated/ground/"
## The first number of the family's own sources, past every number a floor has.
const FIRST_SOURCE := 100
## Every picture of the family that lies on a floor, by its name, with its size.
const _SIZES := {
	&"alley_drain": Vector2i(32, 32),
	&"alley_gutter_across": Vector2i(64, 12),
	&"alley_gutter_up": Vector2i(12, 64),
	&"alley_mouth_e": Vector2i(10, 64),
	&"alley_mouth_n": Vector2i(64, 10),
	&"alley_mouth_s": Vector2i(64, 10),
	&"alley_mouth_w": Vector2i(10, 64),
	&"broken_a": Vector2i(32, 32),
	&"broken_b": Vector2i(32, 32),
	&"broken_c": Vector2i(32, 32),
	&"broken_d": Vector2i(32, 32),
	&"broken_e": Vector2i(32, 32),
	&"broken_f": Vector2i(32, 32),
	&"corner_main_ne": Vector2i(80, 72),
	&"corner_main_nw": Vector2i(80, 72),
	&"corner_main_se": Vector2i(80, 72),
	&"corner_main_sw": Vector2i(80, 72),
	&"corner_ne": Vector2i(80, 72),
	&"corner_nw": Vector2i(80, 72),
	&"corner_se": Vector2i(80, 72),
	&"corner_sw": Vector2i(80, 72),
	&"cracked_a": Vector2i(32, 32),
	&"cracked_b": Vector2i(32, 32),
	&"cracked_c": Vector2i(32, 32),
	&"cracked_d": Vector2i(32, 32),
	&"cracked_e": Vector2i(32, 32),
	&"cracked_f": Vector2i(32, 32),
	&"crossing_across_a": Vector2i(80, 96),
	&"crossing_across_b": Vector2i(80, 96),
	&"crossing_main_e": Vector2i(8, 96),
	&"crossing_main_n": Vector2i(128, 8),
	&"crossing_main_s": Vector2i(128, 8),
	&"crossing_main_w": Vector2i(8, 96),
	&"crossing_up_a": Vector2i(120, 72),
	&"crossing_up_b": Vector2i(120, 72),
	&"curb_e": Vector2i(8, 64),
	&"curb_main_e": Vector2i(8, 64),
	&"curb_main_w": Vector2i(8, 64),
	&"curb_n": Vector2i(64, 8),
	&"curb_s": Vector2i(64, 8),
	&"curb_w": Vector2i(8, 64),
	&"drain_e": Vector2i(16, 32),
	&"drain_n": Vector2i(32, 16),
	&"drain_s": Vector2i(32, 16),
	&"drain_w": Vector2i(16, 32),
	&"gutter_e": Vector2i(8, 128),
	&"gutter_n": Vector2i(128, 8),
	&"gutter_s": Vector2i(128, 8),
	&"gutter_w": Vector2i(8, 128),
	&"hairline_a": Vector2i(32, 32),
	&"hairline_b": Vector2i(32, 32),
	&"hairline_c": Vector2i(32, 32),
	&"hairline_d": Vector2i(32, 32),
	&"hairline_e": Vector2i(32, 32),
	&"hairline_f": Vector2i(32, 32),
	&"her_steps": Vector2i(64, 64),
	&"lawn_edge_e": Vector2i(6, 64),
	&"lawn_edge_n": Vector2i(64, 6),
	&"lawn_edge_s": Vector2i(64, 6),
	&"lawn_edge_w": Vector2i(6, 64),
	&"lid": Vector2i(32, 32),
	&"line_across": Vector2i(64, 12),
	&"line_main": Vector2i(12, 64),
	&"line_up": Vector2i(12, 64),
	&"mouth_e": Vector2i(8, 42),
	&"mouth_n": Vector2i(40, 8),
	&"mouth_s": Vector2i(40, 8),
	&"mouth_w": Vector2i(8, 42),
	&"patch_a": Vector2i(64, 32),
	&"patch_b": Vector2i(96, 32),
	&"patch_c": Vector2i(32, 64),
	&"path_across": Vector2i(128, 42),
	&"path_across_104_n": Vector2i(152, 146),
	&"path_across_104_s": Vector2i(152, 146),
	&"path_across_24_n": Vector2i(72, 66),
	&"path_across_24_s": Vector2i(72, 66),
	&"path_across_56_n": Vector2i(112, 98),
	&"path_across_56_s": Vector2i(112, 98),
	&"path_up": Vector2i(40, 128),
	&"path_up_104_e": Vector2i(144, 152),
	&"path_up_104_w": Vector2i(144, 152),
	&"path_up_24_e": Vector2i(64, 72),
	&"path_up_24_w": Vector2i(64, 72),
	&"path_up_56_e": Vector2i(96, 112),
	&"path_up_56_w": Vector2i(96, 112),
	&"plate": Vector2i(32, 32),
	&"play_edge_e": Vector2i(5, 64),
	&"play_edge_n": Vector2i(64, 5),
	&"play_edge_s": Vector2i(64, 5),
	&"play_edge_w": Vector2i(5, 64),
	&"play_shape_3x3": Vector2i(96, 96),
	&"play_shape_7x4": Vector2i(224, 128),
	&"play_tile_light": Vector2i(16, 11),
	&"ramp_e": Vector2i(80, 72),
	&"ramp_main_e": Vector2i(80, 72),
	&"ramp_main_w": Vector2i(80, 72),
	&"ramp_n": Vector2i(80, 72),
	&"ramp_s": Vector2i(80, 72),
	&"ramp_w": Vector2i(80, 72),
	&"round_large": Vector2i(176, 128),
	&"round_large_e": Vector2i(36, 66),
	&"round_large_n": Vector2i(64, 27),
	&"round_large_s": Vector2i(64, 27),
	&"round_large_w": Vector2i(36, 66),
	&"round_middle": Vector2i(136, 100),
	&"round_middle_e": Vector2i(42, 66),
	&"round_middle_n": Vector2i(64, 29),
	&"round_middle_s": Vector2i(64, 29),
	&"round_middle_w": Vector2i(42, 66),
	&"round_small": Vector2i(100, 72),
	&"round_small_e": Vector2i(54, 66),
	&"round_small_n": Vector2i(64, 32),
	&"round_small_s": Vector2i(64, 32),
	&"round_small_w": Vector2i(54, 66),
	&"seam_a": Vector2i(32, 64),
	&"seam_b": Vector2i(32, 64),
	&"stop_east": Vector2i(8, 41),
	&"stop_north": Vector2i(54, 8),
	&"stop_south": Vector2i(54, 8),
	&"stop_west": Vector2i(8, 41),
	&"valve": Vector2i(32, 32),
}
## **The curbs a route may tint, with the part of each that takes the yellow**: the three px along the road, in the
## picture's own px. The rest of the stone keeps its color, so the yellow is as wide as on a stone three px wide.
const _TINTED := {
	&"curb_n": Rect2i(0, 0, 64, 3), &"curb_s": Rect2i(0, 2, 64, 3), &"curb_w": Rect2i(0, 0, 3, 64),
	&"curb_e": Rect2i(5, 0, 3, 64), &"curb_main_w": Rect2i(0, 0, 3, 64), &"curb_main_e": Rect2i(5, 0, 3, 64),
}

## The names of the pictures, in the order of their sources.
static func names() -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(_SIZES.keys())
	return found

## The source of picture `picture`.
static func source_of(picture: StringName) -> int:
	return FIRST_SOURCE + _SIZES.keys().find(picture)

## How big picture `picture` is, in px.
static func size_of(picture: StringName) -> Vector2:
	return Vector2(_SIZES[picture] as Vector2i)

## The part of curb `picture` that takes the route's yellow.
static func tinted_part(picture: StringName) -> Rect2i:
	return _TINTED[picture]

## The source of `picture` with the route's yellow on it: a source of its own for a curb, and the picture's plain one
## for everything a route does not tint.
static func tinted_source_of(picture: StringName) -> int:
	var at := _TINTED.keys().find(picture)
	return source_of(picture) if at < 0 else FIRST_SOURCE + _SIZES.size() + at
