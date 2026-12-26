class_name EventLooks
extends RefCounted
## Which look draws a row: the family its picture (`LookSpec.picture()`) belongs to. The one place a
## row's picture picks a class, as `EventBehaviours.compose()` is the one place its data picks its
## behaviours.

## The look that draws `event`, a live one of a row drawn as `look`: the family its picture belongs
## to, handed the event, the look part, the body part (`body`), the drawer it paints through,
## whether nothing of it is drawn (`skip_draw`, `--skip events`) and the box its drawing is
## gated by (`drawn_view`), none of which changes under it, and the roadblock's the
## barrier post its guards stand at (`barrier_post`, none for a row with no post), and the ground
## the event covered (`trail`, which the schoolchildren and the policeman chasing the robber stand
## along; none for a row whose
## look trails nothing along its heading), whose roadblocks stand on the day (`force`) and whether
## guardsmen stand at them (`guards_walk`, `EventSurroundings.guards_walk_the_city()`).
static func for_row(event: EventInstance, look: LookSpec, body: BodySpec,
		drawer: EventDrawer, skip_draw: bool, drawn_view: DrawnView, barrier_post: EventBarrierPost, trail: EventTrail,
		force := BarrierKit.Force.POLICE, guards_walk := false) -> EventLook:
	match look.picture():
		EventDef.Look.CAT, EventDef.Look.MOUSE, EventDef.Look.YELLER, EventDef.Look.NEIGHBOR, \
				EventDef.Look.BUSKER, \
				EventDef.Look.CYCLIST, \
				EventDef.Look.CHATTING_MOTHER, EventDef.Look.POSTER_CREW, \
				EventDef.Look.POSTER_CREW_SQUARE, EventDef.Look.IMPACT_CRATER, \
				EventDef.Look.LANE_CRATER, EventDef.Look.LOUDSPEAKER_MAST, \
				EventDef.Look.SCHOOLCHILDREN, EventDef.Look.STREET_CHASE, EventDef.Look.FOOD_CART:
			return FigureLook.new(event, look, body, drawer, skip_draw, drawn_view, trail)
		EventDef.Look.RAT:
			return RatLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.STEAM:
			return SteamLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.DOG_WALKER:
			return DogWalkerLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.LOOSE_DOG:
			return LooseDogLook.new(event, look, body, drawer, skip_draw, drawn_view, trail)
		EventDef.Look.CHARGING_DOG:
			return ChargingDogLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.LEAF_BLOWER:
			return LeafBlowerLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.DELIVERY_VAN, EventDef.Look.FIRE_ENGINE, EventDef.Look.ICE_CREAM_VAN, \
				EventDef.Look.LORRY, EventDef.Look.POLICE_CAR, EventDef.Look.UNMARKED_VAN, \
				EventDef.Look.RIOT_VAN, EventDef.Look.ARMY_TRUCK, EventDef.Look.MOVING_VAN, \
				EventDef.Look.BURNT_OUT_CAR, EventDef.Look.REPAIR_VAN:
			return EventVehicleLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.ROBBER, EventDef.Look.ROBBER_GIVING_CHASE, EventDef.Look.MASKED_PURSUER, \
				EventDef.Look.DOOR_GUARD, EventDef.Look.VAN_GUARD_GIVING_CHASE, \
				EventDef.Look.GUARDSMAN_GIVING_CHASE, EventDef.Look.POLICEMAN_GIVING_CHASE:
			return PursuerLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.BIRDS, EventDef.Look.SQUIRRELS:
			return FlockLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.BARRICADE, \
				EventDef.Look.COLLAPSED_FRONTAGE, \
				EventDef.Look.FALLEN_TREE, EventDef.Look.WORKS_FENCE:
			return SpreadLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.CAR_ACCIDENT:
			return CrashLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.CAFE, EventDef.Look.SKIP, EventDef.Look.SCAFFOLDING, EventDef.Look.ROADWORKS, \
				EventDef.Look.STALL:
			return SidewalkFillingLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.BURST_MAIN:
			return StreetLoopLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.PROTEST, EventDef.Look.FIREFIGHT:
			return RankLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.ROADBLOCK, EventDef.Look.CLOSING_ROADBLOCK:
			return RoadblockLook.new(event, look, body, drawer, skip_draw, drawn_view,
					barrier_post, force, ModelledFigure.guard() if guards_walk else ModelledFigure.policeman())
		EventDef.Look.BURNING_BUILDING:
			return FireLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.CHECKPOINT_HUT:
			return CheckpointLook.new(event, look, body, drawer, skip_draw, drawn_view)
		EventDef.Look.CHECKPOINT_GATE:
			return BoomLook.new(event, look, body, drawer, skip_draw, drawn_view)
	# `NONE`; `BURNT_SHELL`, drawn on the building it stands against; and a look drawn only in its
	# badge (`LookSpec.drawn_only_in_its_badge()`, `EXPLOSION`).
	return EventLook.new(event, look, body, drawer, skip_draw, drawn_view)
