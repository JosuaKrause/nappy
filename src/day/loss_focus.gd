class_name LossFocus
extends RefCounted
## **What a lost day's beat marks, and what it takes away** (`LossHold`): the one thing that caused
## the loss keeps a halo at full strength even if it was faint, drawn neutral white so that its own
## picture (`LossCauseCopy`) is the only colour on screen; every other halo, every caret and her
## exclamation mark come down. When no one thing caused the loss (`cause` null) all of them come
## down and nothing is marked.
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
var _copy: LossCauseCopy = null

## `sources` is every source in the world, `cause` the one among them that caused the loss, or null;
## `stroller` is she, whose exclamation mark comes down with the carets.
func _init(sources: Array[ExcitementSource], cause: ExcitementSource, stroller: Stroller = null) -> void:
	_sources = sources
	_cause = cause
	_stroller = stroller

## Takes the other halos down to `1 - share` of themselves; the first call with a share above 0
## takes the other carets and her exclamation mark down and lights the cause's halo in full.
func clear_to(share: float) -> void:
	if share > 0.0 and not _begun:
		_begin()
	if not _begun:
		return
	for source in _sources:
		if source != _cause:
			var halo := _halo_of(source)
			if halo:
				halo.dim_to(1.0 - share)

## Puts every halo, caret and her exclamation mark back as it was.
func restore() -> void:
	if not _begun:
		return
	_begun = false
	if is_instance_valid(_copy):
		_copy.free()
	_copy = null
	if _stroller:
		_stroller.mute_alert(false)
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

func _begin() -> void:
	_begun = true
	if _stroller:
		_stroller.mute_alert(true)
	for source in _sources:
		if is_instance_valid(source.body()):
			source.mute_caret(true)
	if _cause == null or _cause.rim() == null:
		return
	if _halo_of(_cause) == null:
		_cause.rim().set_strength(EntityHalo.MAX_ALPHA, FALLBACK_COLOUR)
		_lit_one = true
	var halo := _halo_of(_cause)
	if halo:
		halo.pin_full(FALLBACK_COLOUR)
		_copy = LossCauseCopy.new(halo, _cause.body().global_position)

## The cause's own picture in colour, a layer for the beat to show over the grey, or null when none
## caused the loss. Made by the first `clear_to()`; the beat frees it.
func cause_copy() -> LossCauseCopy:
	return _copy

static func _halo_of(source: ExcitementSource) -> EntityHalo:
	var rim := source.rim()
	return rim.entity_halo() if rim else null
