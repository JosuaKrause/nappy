class_name Rant
extends RefCounted
## **When the old man who shouts rants, and when he mutters**: a rant lasts `ModelledFigure.RANT_WALKS` of his walks and lies
## about the top of his noise's beat, so that what is heard of him is what is seen: his mouth and his raised hand.
##
## **He begins one only at the end of a walk**, where his muttering and his rant are in the same stance, so nothing of him
## jumps. Asked twice for the same ground it answers the same, for whoever draws him on more than one canvas.

## The part of a beat (`FieldSpec.into_a_beat()`) in which the end of a walk begins a rant: from a fifth of it, so that at his own
## pace, five walks to a beat, the rant's middle comes within a tenth of a beat of the top, to the top itself, so that a man
## who is slowed still finds the end of a walk in it.
const BEGINS_FROM := 0.2
const BEGINS_BEFORE := 0.5

## The walk he is in, counted from where he set out, and the one his last rant began with; -1 for none yet.
var _walk := -1
var _began := -1
var _rants := false

## What he does once he has covered `covered` px, `beat` into his noise's beat.
func pose_at(covered: float, beat: float) -> ModelledFigure.Pose:
	var walk := floori(covered / ModelledFigure.SHUFFLE_CYCLE)
	if walk != _walk:
		_walk = walk
		if not _rants or walk >= _began + ModelledFigure.RANT_WALKS or walk < _began:
			_rants = beat >= BEGINS_FROM and beat < BEGINS_BEFORE
			_began = walk
	return ModelledFigure.Pose.RANTING if _rants else ModelledFigure.Pose.WALKING

## The ground his pose has come to, for `ModelledFigure`: from where the rant began while he rants, all of it otherwise.
func ground_of_the_pose(covered: float) -> float:
	return covered - _began * ModelledFigure.SHUFFLE_CYCLE if _rants else covered
