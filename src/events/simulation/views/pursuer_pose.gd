class_name PursuerPose
extends RefCounted
## **What somebody who comes after her on foot is doing now** (`ModelledFigure.Pose`), read off his event: the
## one place it is chosen, for a man who is an event of his own (`PursuerLook`) and for the guard who sets off
## from his roadblock (`RoadblockLook`). Static and stateless.

## She has to read from the mouth of an alley which of the three he is, a man who waits, a man who has noticed
## her or a man who is coming, so his pose changes on the frame he notices her and again on the frame he goes
## (velvet-marten #699):
## - holding the passer-by he took, as he walks them back;
## - through his notice (`EventInstance.is_telegraphing()`), warning her where he stands, or coming at her
##   slowly where he walks through it (`PursuitSpec.walk_speed()`, the alley robber);
## - reaching for her, once he is within his lunge of her (`EventInstance.is_at_her()`);
## - standing while he does not move: waiting for her, and with her through a stop he has made of his catch
##   (`EventInstance.has_stopped_her()`) until he turns to walk back;
## - `leaving`, the gait he goes off at, once his chase is over;
## - running all the rest of the time.
static func of(event: EventInstance, leaving: ModelledFigure.Pose) -> ModelledFigure.Pose:
	if event.is_holding_someone():
		return ModelledFigure.Pose.HOLDING
	if event.is_telegraphing():
		return ModelledFigure.Pose.CREEPING if _walks_through_its_notice(event) \
				else ModelledFigure.Pose.ALERT
	if event.is_at_her():
		return ModelledFigure.Pose.LUNGING
	if event.is_waiting() or _stands_with_her(event) or not event.gait_is_moving():
		return ModelledFigure.Pose.STANDING
	return leaving if event.is_on_its_way_out() else ModelledFigure.Pose.RUNNING

## Whether he is walking at her through his notice now, rather than standing for it.
static func _walks_through_its_notice(event: EventInstance) -> bool:
	return event.gait_is_moving() and not event.is_standing_for_its_notice()

## Whether he has stopped her and is standing with her, not yet on his way back.
static func _stands_with_her(event: EventInstance) -> bool:
	return event.has_stopped_her() and not event.is_on_its_way_out()
