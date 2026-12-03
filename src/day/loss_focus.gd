class_name LossFocus
extends RefCounted
## **What a lost day's beat marks, and what it takes away** (`LossHold`): the one thing that caused
## the loss keeps a halo at full strength even if it was faint, drawn neutral white so that its own
## picture (`LossCauseCopy`) is the only colour on screen; every other halo, every caret (the
## cause's too), her exclamation mark and the screen-edge badge come down. When no one thing caused
## the loss (`cause` null) all of them come down and nothing is marked.
##
## It is the cue vocabulary's own cues, taken away and not added to: the halo stays the soft rim
## traced from the thing's own silhouette that `EntityHalo` draws, never sized to anything, and no
## new picture is drawn. Everything is put back by `restore()`, which `LossHold` calls when the
## beat ends, so the cues are as they were under the summary.

## The cause's halo colour: neutral white, so the cause's own picture is the only colour on screen.
const FALLBACK_COLOUR := Color.WHITE

var _sources: Array[ExcitementSource]
var _cause: ExcitementSource
var _begun := false
## Whether the cause had no halo of its own and one was lit for it.
var _lit_one := false
var _stroller: Stroller
var _edge: CanvasLayer
var _edge_was_up := false
var _copy: LossCauseCopy = null

## `sources` is every source in the world, `cause` the one among them that caused the loss, or null;
## `stroller` is she, whose exclamation mark comes down with the carets, and `edge` the layer of the
## screen-edge badges, hidden for the beat.
func _init(sources: Array[ExcitementSource], cause: ExcitementSource, stroller: Stroller = null,
		edge: CanvasLayer = null) -> void:
	_sources = sources
	_cause = cause
	_stroller = stroller
	_edge = edge

## Takes every halo but the cause's, every caret, her exclamation mark and the edge badges down, and
## lights the cause's halo in full, white.
func clear() -> void:
	if _begun:
		return
	_begun = true
	if _stroller:
		_stroller.mute_alert(true)
	if _edge:
		_edge_was_up = _edge.visible
		_edge.visible = false
	for source in _sources:
		if is_instance_valid(source.body()):
			source.mute_caret(true)
			if source != _cause:
				var halo := _halo_of(source)
				if halo:
					halo.dim_to(0.0)
	_light_the_cause()

## Puts every halo, caret, her exclamation mark and the edge badges back as they were.
func restore() -> void:
	if not _begun:
		return
	_begun = false
	if is_instance_valid(_copy):
		_copy.free()
	_copy = null
	if _stroller:
		_stroller.mute_alert(false)
	if _edge:
		_edge.visible = _edge_was_up
	for source in _sources:
		if is_instance_valid(source.body()):
			source.mute_caret(false)
			var halo := _halo_of(source)
			if halo:
				halo.dim_to(1.0)
	if _cause and _halo_of(_cause):
		_halo_of(_cause).unpin()
		if _lit_one:
			_cause.rim().set_strength(0.0, FALLBACK_COLOUR)

func _light_the_cause() -> void:
	if _cause == null or _cause.rim() == null:
		return
	if _halo_of(_cause) == null:
		_cause.rim().set_strength(EntityHalo.MAX_ALPHA, FALLBACK_COLOUR)
		_lit_one = true
	var halo := _halo_of(_cause)
	if halo:
		halo.pin_full(FALLBACK_COLOUR)
		_copy = LossCauseCopy.new(halo, halo.global_position)

## The cause's own picture in colour, a layer for the beat to show over the grey, or null when none
## caused the loss. Made by `clear()`; the beat frees it.
func cause_copy() -> LossCauseCopy:
	return _copy

static func _halo_of(source: ExcitementSource) -> EntityHalo:
	var rim := source.rim()
	return rim.held_halo() if rim else null
