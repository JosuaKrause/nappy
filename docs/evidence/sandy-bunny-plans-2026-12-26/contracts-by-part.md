# The contracts each part is handed, by name

Made by `design-probes/contracts_by_part.py` from `opus-probes/cut.py` over `main` at d408e086c. A class named under a
contract crate is one the part names there today. **Still to be met** are the classes of other parts it names today:
each has to become, before the part's builder starts, what its mark says. *trait*: the part holds or is handed the
object, so it gets a trait in `ports` with a fake. *made*: the part makes the object, so the making moves to the root
or its result becomes a value in `facts`. *moved*: only a function or a number of the class is wanted, which moves
down into a contract. The contracts' authors add the name of the function, value or trait that meets each (stage 0).

## city-making (2 scripts, 1249 lines)

- `base`: CitySizes, GameEnums, StreetLattice, Tuning
- `rows`: ResistanceSteps
- `facts`: BlockLayout, BlockPlan, CityMap, CityState, CrowdLanes, ParkLayout, StreetNetwork, TutorialGround
- **still to be met, trait:** ClosurePlanner (closures-and-regions), RouteTree (routes)
- **still to be met, made:** TutorialRoute (routes)
- **still to be met, moved:** RegionPlanner (closures-and-regions)

## city-dressing (14 scripts, 1566 lines)

- `base`: GameEnums, GroundShape, Palette, RectBuckets, SeededOrder, StreetLattice, StreetSection, StreetSide, TileGrid, Tuning
- `rows`: CityKit, CoolingMachines, DaySpec, Fixture, FixtureKinds, RoomMoves, SidewalkStance, TreePictures, WindowRooms
- `facts`: CityMap, CrowdLanes, EventPlan, Mover, ResistanceRunState, ShutGround, StandingPiece, StreetNetwork, TrafficSignals, TutorialGround
- **still to be met, made:** TutorialWalks (routes)

## routes (4 scripts, 1706 lines)

- `base`: GameEnums, Tuning
- `rows`: DaySpec, TutorialLessons
- `facts`: CalmEdge, CityMap, Corridor, Mover, ReachabilityGrid, RouteSource, StreetNetwork, Tile, TutorialGround
- **still to be met, trait:** ClosurePlanner (closures-and-regions)
- **still to be met, moved:** SealPlanner (seals)

## closures-and-regions (5 scripts, 860 lines)

- `base`: FrontPlaces, GameEnums, GroundShape, MarbleBag, RunTrace, Tuning
- `rows`: DaySpec, EventCatalogue, EventDef, Fixture, ResistanceSteps
- `facts`: BlockLayout, CalmEdge, CityMap, EventPlan, GateState, ParkClosure, ReachabilityGrid, RegionPlan, RoadClosure, RouteSource, StreetNetwork, StreetSpread, Tile
- **still to be met, trait:** RouteTree (routes)
- **still to be met, moved:** CityGenerator (city-making), SealPlanner (seals), TutorialRoute (routes)

## seals (1 scripts, 1049 lines)

- `base`: FrontPlaces, GameEnums, GroundShape, StreetLattice, Tuning
- `rows`: Aftermath, BodySpec, DaySpec, EventCatalogue, EventDef, EventDraft, Fixture, SidewalkFilling, TutorialLessons
- `facts`: BodyStance, CityMap, EventPlan, HeldStreets, RouteCells, RouteSource, ShutGround, StreetNetwork, StreetSpread, Tile
- **still to be met, trait:** FireStreets (closures-and-regions), FixtureGroundRule (street-judge), TutorialRoute (routes)
- **still to be met, moved:** PlanBuilder (street-judge), RowGround (street-judge)

## street-judge (26 scripts, 2255 lines)

- `base`: GameEnums, GroundShape, RectBuckets, Tuning
- `rows`: BodySpec, EventDef, RouteSpec, SidewalkFilling, SidewalkStance
- `facts`: BodyStance, CityMap, Corridor, CrowdLanes, DrawnBoxes, EventPlan, Mover, ParkFurniture, RouteSource, ShutGround, StreetNetwork, WorldMap
- `ports`: PlacementView
- **still to be met, trait:** FireStreets (closures-and-regions), RoadsToAFront (dawn-phases), RuleAsk (dawn-phases), SteppedWork (dawn-draws)
- **still to be met, moved:** ClosurePlanner (closures-and-regions), EventScheduler (dawn-phases)

## escape-building (7 scripts, 1528 lines)

- `base`: CityExit, Palette, Tuning, UnshortenedGround
- `rows`: EventCatalogue
- `facts`: CityMap, EventPlan, InteriorTile, Mover, ReachabilityGrid, RouteCells, RouteSource, StreetNetwork, Tile, WorldMap
- `ports`: ReleaseLatch
- `paint`: AtlasLibrary, AtlasTable, DrawLayer, WorldContext
- **still to be met, trait:** Navigator (finding-the-way)
- **still to be met, moved:** SealPlanner (seals)

## finding-the-way (8 scripts, 1154 lines)

- `base`: HerGround, Offscreen, StreetLane, StreetSection, Tuning, VehicleFootprint, VehicleTouch
- `facts`: CityMap, DrivenWay, EventPlan, Mover, ShutGround, TrafficSignals, WorldMap
- `ports`: HerCrossing, VisibleView
- **still to be met, moved:** EventScheduler (dawn-phases)

## her (7 scripts, 1029 lines)

- `base`: DrawnStep, EightDirection, FrameTiming, GameEnums, GroundShape, HerGround, Palette, Tuning, UnshortenedGround
- `facts`: WorldMap
- `ports`: EventBus, ExcitementSource, ViewFocus, VisibleView
- `paint`: AtlasLibrary, DrawLayer, GroundShadow, Sprites, WorldContext
- **still to be met, trait:** ParentFigure (figures), PushingFigure (figures)
- **still to be met, made:** CarryingFigure (figures)

## events-sent-to-her (12 scripts, 2658 lines)

- `base`: GameEnums, MarbleBag, Offscreen, RunTrace, StreetLattice, StreetSection, TileGrid, Tuning, VehicleFootprint
- `rows`: DaySpec, EventCatalogue, EventDef, TutorialLessons
- `facts`: CityMap, Corridor, CrowdLanes, EventPlan, EventSave, Location, LocationFit, Mover, ThroughRoads, WorldMap
- `ports`: EventReports, JunctionBoxes, VisibleView, Warning, WarningBoard
- **still to be met, trait:** CalmAreas (dawn-phases), DayLocations (dawn-draws), DayReach (dawn-draws), DayUnits (dawn-draws), EventInstance (an-event), EventSpawner (the-event-manager), EventStreaming (the-event-manager), EventWorld (the-event-manager), FireStreets (closures-and-regions), LocationGround (dawn-draws), Navigator (finding-the-way), PlacementUnit (dawn-draws), PlanBoxes (street-judge), PlanBuilder (street-judge), RouteTree (routes), RowGround (street-judge), SpawnSiting (finding-the-way), TutorialRoute (routes), UnitDraw (dawn-draws), WayOn (events-that-drive-or-leave)
- **still to be met, made:** AskedAgain (an-event), RuledLocationGround (dawn-draws), StreetInvalidation (street-judge)
- **still to be met, moved:** CheckpointController (the-event-manager), DawnDraw (dawn-phases), DawnMasts (dawn-phases), DoorClearanceRule (street-judge), EventFootprints (picture-tables), EventScheduler (dawn-phases), GiveWay (finding-the-way), LeadGrowth (her), MastSites (dawn-phases), Stroller (her), WayConfirmation (dawn-phases)

## the-event-manager (12 scripts, 2290 lines)

- `base`: FrameTiming, GameEnums, MarbleBag, Offscreen, PursuitSpec, RunTrace, ShutLanes, StreetLattice, Tuning, VehicleFootprint
- `rows`: CityKit, DaySpec, EventCatalogue, EventDef, EventSceneryParts, KitFire, ResistanceSteps
- `facts`: BodyStance, CityMap, Corridor, EventPlan, EventSave, GateState, HeldStreets, Location, Mover, PosterState, RegionPlan, ResistanceRunState, RouteSource, RunState, ThroughRoads, TrafficSignals, WorldMap
- `ports`: CrosswalkWish, DayStreets, DoorHolds, EventBus, EventReports, ExcitementSources, PassersBy, ReleaseLatch, ScreenCover, ViewFocus, VisibleView, Warning, WarningBoard, WhereSheIs
- `paint`: AtlasLibrary, ModelledFigure, SceneryDrawer, SceneryLayer, WorldContext
- **still to be met, trait:** AskedAgain (an-event), Building (houses), CalmAreas (dawn-phases), CityFronts (houses), DayLocations (dawn-draws), EncounterWatch (events-sent-to-her), EventExcitement (an-event), EventInstance (an-event), EventSurroundings (an-event), EventsAhead (events-sent-to-her), FinalePlanner (escape-building), Graffiti (city-dressing), InteriorMapPlan (escape-building), MastSites (dawn-phases), Navigator (finding-the-way), PendingWarning (events-sent-to-her), PlacementUnit (dawn-draws), PlanBuilder (street-judge), PlansWithinReach (events-sent-to-her), RoadToAStop (events-sent-to-her), RoadsToAFront (dawn-phases), RouteTree (routes), RowGround (street-judge), SetOffWatch (events-sent-to-her), SitingMaker (events-sent-to-her), SpawnSiting (finding-the-way), Stroller (her), UnitDraw (dawn-draws), WalkEvents (events-sent-to-her), WayOn (events-that-drive-or-leave)
- **still to be met, made:** BuildingFire (looks-of-vehicles-and-barriers), DawnContext (dawn-phases), DayReach (dawn-draws), EventDirector (events-sent-to-her), EventScheduler (dawn-phases), PlacementPictures (picture-tables)
- **still to be met, moved:** BuildingPlan (escape-building), Crowd (crowd-keeper), EventFootprints (picture-tables), EventPictures (picture-tables), PosterArt (street-things), ResistanceDirector (resistance), SealPlanner (seals), StreetInvalidation (street-judge)

## resistance (8 scripts, 2981 lines)

- `base`: FrameTiming, GameEnums, RunTrace, Tuning
- `rows`: EventCatalogue, EventDef, ResistanceSteps, VehicleKit, VehicleSpec
- `facts`: ChalkMarks, CityMap, CityState, CrowdLanes, EventPlan, Location, Mover, Playground, RegionPlan, RunState
- `ports`: DayStreets, EventBus, PlacementView, VisibleView, WayIn
- `paint`: AtlasLibrary, DrawLayer, SceneryDrawer, WorldContext
- **still to be met, trait:** CityFronts (houses), DayReach (dawn-draws), EventInstance (an-event), EventManager (the-event-manager), FixtureGroundRule (street-judge), KeptWalkField (the-cordon), Navigator (finding-the-way), ParkCordon (the-cordon), ParkCordonGround (the-cordon), PendingWarning (events-sent-to-her), PlanBuilder (street-judge), SpawnSiting (finding-the-way), Stroller (her), WalkEvents (events-sent-to-her), WalkField (finding-the-way)
- **still to be met, made:** WayConfirmation (dawn-phases)
- **still to be met, moved:** Building (houses), CarriedPoles (the-cordon), City (street-things), CityGenerator (city-making), ClosurePlanner (closures-and-regions), DawnMasts (dawn-phases), EventDirector (events-sent-to-her), EventFootprints (picture-tables), EventScheduler (dawn-phases), MarkReach (dawn-phases), MastSites (dawn-phases), NarrowTargetPool (closures-and-regions), RuledRoadblockGround (dawn-phases), UnitDraw (dawn-draws)

## the-cordon (11 scripts, 1750 lines)

- `base`: DrawnStep, EightDirection, GameEnums, GroundShape, Palette, RunTrace, Tuning
- `rows`: EventCatalogue
- `facts`: CityMap, MoveProposal, Mover, ParkClosure
- `ports`: EventBus
- `paint`: AtlasLibrary, AtlasTable, DrawLayer, GroundShadow, ModelledFigure, SceneryDrawer, Sprites, WorldContext
- **still to be met, trait:** DroppingArm (resistance), EventInstance (an-event), EventManager (the-event-manager), HandPlaces (resistance), Navigator (finding-the-way), ParkFigure (park-people), ParkPersonLook (park-people), SpawnSiting (finding-the-way)
- **still to be met, made:** WalkerFigure (figures)
- **still to be met, moved:** ClosurePlanner (closures-and-regions), EventFootprints (picture-tables), ParkPeople (park-people), Stroller (her), WalkFieldRepair (finding-the-way)

## figures (10 scripts, 737 lines)

- `base`: DrawnStep, EightDirection, FrameTiming, GroundShape, Palette, RollingWheels, StreetLattice, Stride, Tuning, UnshortenedGround, VehicleFootprint
- `rows`: BarrierKit, CarCrash, SidewalkFilling
- `facts`: CrowdLanes
- `ports`: CameraWay
- `paint`: AtlasLibrary, AtlasTable, DrawLayer, GroundShadow, SceneryDrawer, Sprites
- **still to be met, trait:** CrowdAgent (crowd-keeper), HintPicture (hints), HintSign (hints), LanePlaces (walkers), LaneRun (walkers)
- **still to be met, moved:** CarStrategy (cars), GiveWay (finding-the-way), ParkPersonClock (park-people)

## atlas-and-ground (9 scripts, 1264 lines)

- `base`: FrameTiming, GameEnums, Palette, StreetLattice, StreetSection, TileGrid, Tuning
- `rows`: GroundKit
- `facts`: BlockLayout, CityMap, ParkPaths, Playground
- `paint`: AtlasLibrary, AtlasTable, RectCut, SceneryDrawer, SceneryResidence
- **still to be met, trait:** BuildingShadows (shadows), CityDecals (street-things), GroundTiles (city-dressing), SeaWallSplash (water-and-edge), SouthWaterTile (water-and-edge)

## water-and-edge (7 scripts, 507 lines)

- `base`: Palette, TileGrid, Tuning
- `rows`: ParkThings
- `paint`: AtlasLibrary, AtlasTable, DrawLayer, RectCut, SceneryDrawer, ScenerySprite
- **still to be met, trait:** LampLight (street-things), LampShine (houses)

## houses (9 scripts, 2415 lines)

- `base`: FrameTiming, FrontGrid, FrontPlaces, GameEnums, GroundShape, Palette, RunTrace, StreetLattice, Tuning
- `rows`: CityKit, DaySpec, EventCatalogue, KitFire, RoomMoves
- `facts`: CityMap, CityState, EventPlan, PosterState, RouteSource, RunState
- `paint`: AtlasLibrary, AtlasTable, DrawLayer, FrontDrawer, RoofDrawer, SceneryDrawer, SceneryLayer, SceneryResidence, ScenerySprite, ShadowDrawer, Sprites, WorldContext
- **still to be met, trait:** City (street-things), GraffitiLook (city-dressing), RoofShadows (shadows), SceneryGround (atlas-and-ground), ShadeArea (shadows), StreetLamps (the-event-manager), WindowDeal (city-dressing)
- **still to be met, moved:** GraffitiPlaces (city-dressing), PosterArt (street-things)

## shadows (3 scripts, 524 lines)

- `base`: FrameTiming, TileGrid, Tuning
- `paint`: ShadowDrawer
- **still to be met, trait:** RoofSilhouettes (houses)

## street-things (14 scripts, 1988 lines)

- `base`: FrameTiming, FrontGrid, GameEnums, GroundShape, Palette, RunTrace, TileGrid, Tuning
- `rows`: CityKit, CraneLoad, DaySpec, EventCatalogue, Fixture, FixtureKinds, RoomMoves, StreetFilling, TreePictures
- `facts`: BlockLayout, CityMap, CityState, EventPlan, ParkClosure, ParkFurniture, PosterState, RegionPlan, RoadClosure, RoadDugUp, RouteSource, RunState, Tile, TrafficSignals
- `ports`: DayStreets, DrawnView
- `paint`: AtlasLibrary, AtlasTable, DrawLayer, Footprint, FrontDrawer, GroundShadow, RoofDrawer, SceneryDrawer, SceneryLayer, SceneryResidence, ScenerySprite, ShadowDrawer, Sprites
- **still to be met, trait:** Building (houses), BuildingShadows (shadows), CityDressing (houses), CityEdge (water-and-edge), CityFronts (houses), GarbageSacks (city-dressing), GroundRecipe (atlas-and-ground), LampShine (houses), Litter (city-dressing), Navigator (finding-the-way), ParkFigure (park-people), ParkThing (park-people), PublicFront (houses), RoofShadows (shadows), RoomRunner (houses), SceneryGround (atlas-and-ground), SceneryResidency (atlas-and-ground), StreetLamps (the-event-manager), TutorialRoute (routes), TutorialWalks (routes)
- **still to be met, made:** GroundLayers (atlas-and-ground), QuayLantern (water-and-edge), QuayRail (water-and-edge), RoofSilhouettes (houses), RouteTree (routes), TakenGround (city-dressing)
- **still to be met, moved:** ClosurePlanner (closures-and-regions), FireStreets (closures-and-regions), GroundPaving (atlas-and-ground), GroundTiles (city-dressing), ParkPeople (park-people), ParkTrees (park-people), RegionPlanner (closures-and-regions), TrashKit (city-dressing)

## park-people (7 scripts, 896 lines)

- `base`: GameEnums, GroundShape, Palette, Tuning
- `rows`: ParkBin, ParkSeat, ParkThings, TreePictures
- `facts`: BlockLayout, CityMap, ParkFurniture, ParkLayout, ParkPaths, Playground, Tile
- `ports`: DrawnView
- `paint`: AtlasLibrary, AtlasTable, GroundShadow, SceneryDrawer, ScenerySprite, Sprites
- **still to be met, trait:** FountainWater (water-and-edge), LampLight (street-things)
- **still to be met, moved:** ClosurePlanner (closures-and-regions), FixtureSprite (street-things), Prop (street-things)

## saves-and-counts (4 scripts, 584 lines)

- `base`: BuildInfo, GameEnums, RunTrace
- `rows`: DaySpec, ResistanceSteps, RunConfig
- `facts`: RunState
- `ports`: EventBus
- **still to be met, trait:** RunFlow (day-flow), TutorialRoute (routes)

## the-run-log (6 scripts, 1132 lines)

- `base`: BuildInfo, CityExit, GameEnums, RunTrace, Tuning
- `rows`: DaySpec, RunConfig
- `facts`: CityMap, CityState, Corridor, EventPlan, RoadClosure, RunState, Tile, WorldMap
- `ports`: DayStreets, EdgeBadges, EventBus, ExcitementSources
- **still to be met, trait:** Baby (her), BurstRecorder (frame-figures), DayController (day-flow), DayWorld (day-flow), EventInstance (an-event), EventManager (the-event-manager), EventSources (the-event-manager), FrameWatch (frame-figures), ResistanceDirector (resistance), RouteTree (routes), RunFlow (day-flow), Stroller (her), TelemetryPictureWriter (frame-figures), TelemetryScreen (frame-figures)
- **still to be met, made:** TelemetryShots (frame-figures), TelemetryViewportScreen (frame-figures)

## frame-figures (20 scripts, 2025 lines)

- `base`: BuildInfo, FrameTiming, GameEnums, GroundShape, Palette, RunTrace, Tuning, VehicleFootprint
- `rows`: ChargerTiming, DaySpec, RunConfig
- `facts`: CityMap, RunHeader, RunState, WorldMap
- `ports`: CrowdTiming, DayStreets, Sitting
- `paint`: DrawLayer, SceneryLayer
- **still to be met, trait:** Baby (her), Building (houses), CityDecals (street-things), CityEdge (water-and-edge), ClosureMarker (street-things), ContactPoint (resistance), Crowd (crowd-keeper), CrowdAgent (crowd-keeper), DayController (day-flow), EventInstance (an-event), EventManager (the-event-manager), FixtureSprite (street-things), ParkFenceMarker (street-things), ParkFigure (park-people), Prop (street-things), RouteTree (routes), RunSession (the-run-log), SceneryGround (atlas-and-ground), SceneryWater (atlas-and-ground), StreetFillingSprite (street-things), Stroller (her), TrafficLight (street-things)
- **still to be met, moved:** EventsAhead (events-sent-to-her), SceneryResidency (atlas-and-ground), TelemetryMap (the-run-log)

## controls (8 scripts, 611 lines)

- `base`: FrameTiming, Palette
- `rows`: RunConfig
- `ports`: ScreenCover
- `paint`: AtlasLibrary
- **still to be met, moved:** HelpText (screens), Stroller (her)

## the-game (2 scripts, 1723 lines)

- `base`: BuildInfo, CityExit, FrameTiming, GameEnums, RunTrace, StreetLattice, Tuning
- `rows`: BarrierKit, CarCrash, DaySpec, EventCatalogue, RunConfig, SidewalkFilling, SidewalkPeople, SiteCrew, Texts
- `facts`: AttemptSpendState, CityMap, DayEnd, RunFacts, RunState, TrafficSignals, WorldMap
- `ports`: CameraView, CrowdTiming, CrowdView, DayStreets, DrawnView, EventBus, ExcitementSource, ExcitementSources, Sitting, SummaryModel
- `paint`: AtlasLibrary, DrawLayer, EntityHalo, SceneryDrawer, WorldContext
- **still to be met, trait:** Baby (her), BlastLight (screens), Building (houses), BuildingWalker (rigs), CameraHandover (her), City (street-things), CityDressing (houses), ControlsMode (controls), Crowd (crowd-keeper), DangerEdge (screens), DayController (day-flow), DayDirector (day-flow), DayWorld (day-flow), DayWorldSource (day-flow), DebugReadout (frame-figures), DevRig (rigs), DoorOpening (day-flow), DoorStepOut (day-flow), DoorstepHold (day-flow), EscapeWalkIn (day-flow), EventManager (the-event-manager), EventSurroundings (an-event), ExcitementHalo (screens), FrameRecord (frame-figures), FrameRecorder (frame-figures), GameSave (saves-and-counts), HandPlaces (resistance), HintWatcher (hints), InteriorScene (escape-building), LossDrain (day-flow), LossFocus (day-flow), LossHold (day-flow), LossReason (screens), MorningFade (day-flow), Navigator (finding-the-way), OpeningShot (day-flow), PauseScreen (screens), ResistanceDirector (resistance), ReturnWindow (controls), RigLock (rigs), RouteRig (rigs), RunFlow (day-flow), RunSession (the-run-log), SaveIndicator (screens), SceneryGround (atlas-and-ground), ScreenOrientation (controls), SoftArrival (controls), Stroller (her), Telemetry (the-run-log), TitleScreen (screens), TouchControls (controls), TutorialRoute (routes), VisitCounter (saves-and-counts), WorldSimulation (day-flow)
- **still to be met, made:** BackToRouteWatcher (hints), Blackout (the-event-manager), BriefPresser (rigs), BurstRecorder (frame-figures), ChalkMarkWatcher (hints), CrossStreetWatcher (hints), FrameRecordTiming (frame-figures), FrameTrace (frame-figures), GoatCounterOutbox (saves-and-counts), GoatCounterPlatform (saves-and-counts), Graffiti (city-dressing), GraffitiPlaces (city-dressing), HeadHomeWatcher (hints), HintPictures (hints), HintSigns (hints), HintWatch (hints), MorningFadeClock (day-flow), NearestCrossing (hints), PosterWalls (the-event-manager), SceneRecipeRuntime (scene-recipes), ScreenCrowdView (screens), SeenThingWatcher (hints), SeenThings (hints), ShutStreets (hints), StillWatch (rigs), StrollerViewFocus (her), TelemetryViewportScreen (frame-figures), ThoughtBubble (figures), TrailerText (rigs), TurnBackWatcher (hints), TurnHereWatcher (hints), TutorialWalks (routes), UseZebraWatcher (hints), WalkThroughHutWatcher (hints), WayBack (hints), WayToParkWatcher (hints), WayToRoute (hints), ZoomOutCamera (rigs)
- **still to be met, moved:** AutoScreenshot (rigs), BuildingPlan (escape-building), BuildingRooms (escape-building), CarriedPoles (the-cordon), CityGenerator (city-making), EventSpawner (the-event-manager), FinalePlanner (escape-building), LampShine (houses), QuitOption (screens), ResistanceHappenings (resistance), SeaWallSplash (water-and-edge), SouthWaterTile (water-and-edge), SteamGrates (looks-of-vehicles-and-barriers), TouchInput (controls), TrashKit (city-dressing), WebDisplay (controls), day_summary (screens), hud (screens)

## walkers (14 scripts, 2670 lines)

- `base`: GameEnums, GroundShape, StreetLattice, StreetSection, Tuning
- `facts`: CityMap, CrowdLanes, HeldStreets, MoveProposal, Mover, RoadShare, SeparationPass, StreetNetwork, Tile, TrafficSignals
- `ports`: CrowdTiming, CrowdView, HerOnTheStreet
- **still to be met, trait:** CarEntryHold (cars), CarTurn (cars), CrowdPockets (crowd-keeper), GapInTheTraffic (cars), PeopleOnTheRoad (cars), TrafficIndex (cars), WayPastHer (finding-the-way)
- **still to be met, made:** CarStrategy (cars)
- **still to be met, moved:** GiveWay (finding-the-way)

## cars (10 scripts, 1498 lines)

- `base`: GroundShape, HerGround, StreetLattice, StreetSection, Tuning, UnshortenedGround, VehicleFootprint, VehicleTouch
- `facts`: CrowdLanes, DrivenWay, Mover, RoadShare, Tile, TrafficSignals
- `ports`: HerCrossing, HerOnTheStreet
- **still to be met, trait:** CrowdAgent (crowd-keeper), HeldGround (walkers), LaneMover (walkers), LaneStrategy (walkers), TutorialRoute (routes), WalkOver (walkers), WayPastHer (finding-the-way)
- **still to be met, made:** LaneBerth (finding-the-way)
- **still to be met, moved:** CityEdge (water-and-edge), ClearGround (walkers), GiveWay (finding-the-way)

## an-event (15 scripts, 2144 lines)

- `base`: Field, FrameTiming, GroundRule, GroundShape, PursuitSpec, RunTrace, Tuning, VehicleFootprint
- `rows`: BarrierKit, BodySpec, DaySpec, EventCatalogue, EventDef, FlockSpec, HoldSpec, NoticeSpec, RouteSpec, ThoughtSpec, WarningSpec
- `facts`: BodyStance, CityMap, EventSave, GateState, MoveProposal, Mover, StandingPiece, TrafficSignals, WhereItStands, WorldMap
- `ports`: Bump, DoorHolds, DrawnView, EventReports, ExcitementSource, PassersBy, VehicleDoor, VisibleView, Warning, WayIn, WhereSheIs
- `paint`: AtlasLibrary, DrawLayer, EntityHalo, Overhangs, SourceRim, WorldContext
- **still to be met, trait:** BuildingFacade (houses), ChaseWay (finding-the-way), CityFronts (houses), EventBarrierPost (events-that-chase), EventCarDriving (events-that-drive-or-leave), EventDeparture (events-that-drive-or-leave), EventDrawer (picture-tables), EventFlock (events-that-chase), EventGrab (events-that-chase), EventInvestigation (events-that-chase), EventLook (looks-of-people-and-animals), EventOfficer (events-that-chase), EventPursuit (events-that-chase), EventRouteWalk (events-that-drive-or-leave), EventSpawner (the-event-manager), Navigator (finding-the-way), RoadblockLook (looks-of-vehicles-and-barriers), SpreadLook (looks-of-people-and-animals), ThoughtPicture (looks-of-people-and-animals), WayOn (events-that-drive-or-leave)
- **still to be met, made:** EventLooks (picture-tables)
- **still to be met, moved:** Crowd (crowd-keeper), EventFootprints (picture-tables), EventPictures (picture-tables), FigureLook (looks-of-people-and-animals), LaneMover (walkers)

## events-that-chase (9 scripts, 974 lines)

- `base`: PursuitSpec, RunTrace, TileGrid, Tuning, UnshortenedGround
- `rows`: EventDef, FieldSpec, FlockSpec, LookSpec, PasserBy, RouteSpec, TakeSpec
- `facts`: Mover, WorldMap
- `ports`: DoorHolds, EventReports, PassersBy, WhereSheIs
- **still to be met, trait:** ChaseWay (finding-the-way), EventBehaviour (an-event), EventCarDriving (events-that-drive-or-leave), EventDeparture (events-that-drive-or-leave), EventInstance (an-event), EventRouteWalk (events-that-drive-or-leave), Navigator (finding-the-way), WalkerDoorHold (walkers)
- **still to be met, moved:** EventFootprints (picture-tables), LongTurn (cars), WalkerStrategy (walkers)

## events-that-drive-or-leave (5 scripts, 1162 lines)

- `base`: Tuning, VehicleFootprint, VehicleTouch
- `rows`: EventDef, RouteSpec
- `facts`: CityMap, CrowdLanes, DrivenWay, MoveProposal, Mover, RoadShare, ThroughRoads, TrafficSignals, WorldMap
- `ports`: DoorHolds, JunctionBoxes, WayIn, WhereSheIs
- **still to be met, trait:** EventBarrierPost (events-that-chase), EventBehaviour (an-event), EventBump (an-event), EventDoorQueue (events-that-chase), EventInstance (an-event), EventInvestigation (events-that-chase), EventOfficer (events-that-chase), LongTurn (cars), Navigator (finding-the-way), TrailingBack (events-that-chase), WayPastHer (finding-the-way)
- **still to be met, made:** LaneBerth (finding-the-way)
- **still to be met, moved:** CarStrategy (cars), CarTurn (cars), GiveWay (finding-the-way), Stroller (her)

## looks-of-vehicles-and-barriers (12 scripts, 1345 lines)

- `base`: EightDirection, GroundShape, RollingWheels, Tuning, VehicleFootprint
- `rows`: BarrierKit, BodySpec, CarCrash, CityKit, EventDef, KitFire, LookSpec, PlacePerson, StreetLoop, VehicleKit
- `facts`: BodyStance
- `ports`: DrawnView
- `paint`: AtlasLibrary, AtlasTable, DrawLayer, EntityHalo, GroundShadow, ModelledFigure, Sprites, WorldContext
- **still to be met, trait:** BuildingFacade (houses), EventBarrierPost (events-that-chase), EventDrawer (picture-tables), EventInstance (an-event), EventLook (looks-of-people-and-animals), HouseFront (houses), RoadblockPieces (dawn-phases), SpreadLook (looks-of-people-and-animals), VehicleLamps (looks-of-people-and-animals)
- **still to be met, made:** PursuerPose (picture-tables)
- **still to be met, moved:** BuildingRooms (escape-building), EventFootprints (picture-tables), EventPictures (picture-tables), LampShine (houses)

## picture-tables (7 scripts, 1136 lines)

- `base`: Palette, VehicleFootprint
- `rows`: BarrierKit, BodySpec, CarCrash, EventDef, LookSpec, PlacePerson, SidewalkFilling, SidewalkPeople, SiteCrew, StreetLoop, VehicleKit
- `facts`: BodyStance, DrawnBoxes, EventPlan, WorldMap
- `ports`: DrawnView
- `paint`: AtlasLibrary, AtlasTable, EntityHalo, Footprint, FrontDrawer, GroundShadow, ModelledFigure, SceneryDrawer, Sprites
- **still to be met, trait:** EventBarrierPost (events-that-chase), EventInstance (an-event), EventLook (looks-of-people-and-animals), EventScenery (the-event-manager), EventTrail (an-event), HouseFront (houses), ModelledVehicle (looks-of-vehicles-and-barriers), ThoughtPicture (looks-of-people-and-animals)
- **still to be met, made:** BoomLook (looks-of-vehicles-and-barriers), ChargingDogLook (looks-of-people-and-animals), CheckpointLook (looks-of-vehicles-and-barriers), CrashLook (looks-of-vehicles-and-barriers), DogWalkerLook (looks-of-people-and-animals), EventVehicleLook (looks-of-vehicles-and-barriers), FigureLook (looks-of-people-and-animals), FireLook (looks-of-vehicles-and-barriers), FlockLook (looks-of-people-and-animals), LeafBlowerLook (looks-of-people-and-animals), LooseDogLook (looks-of-people-and-animals), PursuerLook (looks-of-people-and-animals), RankLook (looks-of-people-and-animals), RoadblockLook (looks-of-vehicles-and-barriers), SidewalkFillingLook (looks-of-vehicles-and-barriers), SpreadLook (looks-of-people-and-animals), StreetLoopLook (looks-of-vehicles-and-barriers)

## dawn-draws (15 scripts, 1650 lines)

- `base`: GameEnums, RectBuckets, StreetLattice
- `rows`: EventDef, PlacementDensity, PlacementGround
- `facts`: CityMap, Corridor, EventPlan, Location, LocationFit, LocationOffer, Mover, ReachabilityFlood, ReachabilityGrid, StreetNetwork
- `ports`: PlacementView
- **still to be met, trait:** RoomAsk (street-judge), RowGround (street-judge), StreetInvalidation (street-judge), ViewBag (dawn-phases)
- **still to be met, moved:** EventScheduler (dawn-phases), GarbageSacks (city-dressing)

## scene-recipes (6 scripts, 2790 lines)

- `base`: FrontGrid, GameEnums, PursuitSpec, RunTrace, StreetLattice, Tuning
- `rows`: DaySpec, EventCatalogue, EventDef, Fixture, ResistanceSteps, RunConfig, TreePictures
- `facts`: BlockLayout, BlockPlan, CityMap, CityState, Corridor, CrowdLanes, EventPlan, HeldStreets, ReachabilityGrid, RegionPlan, RoadClosure, RunState, StreetNetwork
- `ports`: VisibleView
- **still to be met, trait:** AuthoredScene (day-flow), Baby (her), Building (houses), CalmAreas (dawn-phases), ContactPoint (resistance), DayLocations (dawn-draws), DayWorld (day-flow), EventInstance (an-event), FinalePlanner (escape-building), PlanBuilder (street-judge), Prop (street-things), ResistanceDirector (resistance), RouteTree (routes), RowGround (street-judge), Stroller (her), TouchControls (controls), WalkPlan (rigs), ZoomOutCamera (rigs)
- **still to be met, made:** EventDirector (events-sent-to-her), PlacementPictures (picture-tables), ResistanceHappenings (resistance), SealPlanner (seals), TrailerText (rigs)
- **still to be met, moved:** AutoScreenshot (rigs), CityGenerator (city-making), ClosurePlanner (closures-and-regions), CrowdAgent (crowd-keeper), DawnMasts (dawn-phases), DayPlanner (the-event-manager), DevRig (rigs), DoorClearanceRule (street-judge), EventScheduler (dawn-phases), GroundTiles (city-dressing), Litter (city-dressing), MastSites (dawn-phases), PosterArt (street-things), PosterWalls (the-event-manager), RegionPlanner (closures-and-regions), ScreenOrientation (controls), StreetInvalidation (street-judge), StreetTrees (city-dressing), TutorialRoute (routes)

## crowd-keeper (7 scripts, 1627 lines)

- `base`: DrawnStep, Field, GameEnums, GroundShape, Palette, Tuning, VehicleFootprint, VehicleTouch
- `rows`: EventCatalogue, EventDef, PasserBy
- `facts`: CityMap, CrowdLanes, GateState, Mover, RoadShare, Tile, TrafficSignals, WorldMap
- `ports`: Bump, CameraWay, CrosswalkWish, CrowdFocus, CrowdTiming, CrowdView, DayStreets, EventBus, ExcitementSource, ExcitementSources, HerOnTheStreet
- `paint`: AtlasLibrary, EntityHalo, GroundShadow, MarkNode, Overhangs, SourceRim, Sprites, WorldContext
- **still to be met, trait:** AgentLook (figures), CarFreeStart (cars), ClearGround (walkers), CrowdField (walkers), CurbPlaces (walkers), GapInTheTraffic (cars), HeldGround (walkers), LaneMover (walkers), Navigator (finding-the-way), PanTimetable (figures), Stroller (her), TrafficIndex (cars), WalkerDoorHold (walkers)
- **still to be met, made:** CarEntryHold (cars), CarLook (figures), LanePlaces (walkers), PeopleOnTheRoad (cars), WalkerLook (figures), WayPastHer (finding-the-way)
- **still to be met, moved:** CarStrategy (cars), CarStrike (cars), GiveWay (finding-the-way), WalkerStrategy (walkers)

## dawn-phases (29 scripts, 1847 lines)

- `base`: GameEnums, RunTrace, StreetLattice, StreetSection, Tuning, VehicleFootprint
- `rows`: BarrierKit, BodySpec, DaySpec, EventCatalogue, EventDef, PlacementDensity, ResistanceSteps, TutorialLessons
- `facts`: BodyStance, CityMap, Corridor, CrowdLanes, DayEvents, EventPlan, Location, LocationFit, ParkFurniture, RouteSource, ShutGround, StreetNetwork, WorldMap
- `ports`: PlacementView
- **still to be met, trait:** DayLocations (dawn-draws), DayReach (dawn-draws), FireStreets (closures-and-regions), LocationGround (dawn-draws), ParkGroundRule (street-judge), PlanBuilder (street-judge), RouteGroundRule (street-judge), RouteLineGround (street-judge), RowGround (street-judge), RuledLocationGround (dawn-draws), SteppedWork (dawn-draws), StreetInvalidation (street-judge), TutorialRoute (routes), UnitBags (dawn-draws), UnitDraw (dawn-draws), WalkGround (street-judge)
- **still to be met, made:** DayUnits (dawn-draws), FixtureGroundRule (street-judge), MarbleDraw (dawn-draws), UnitFills (dawn-draws), WholeWalkBag (dawn-draws)
- **still to be met, moved:** CityGenerator (city-making), ClosurePlanner (closures-and-regions), DoorClearanceRule (street-judge), RegionPlanner (closures-and-regions)

## day-flow (19 scripts, 1522 lines)

- `base`: CityExit, GameEnums, RunTrace, StreetLattice, Tuning
- `rows`: DaySpec, Texts
- `facts`: AttemptSpendState, CityMap, DayEnd, LossCause, RunCalendar, RunFacts, RunState, Tile, WorldMap
- `ports`: CameraFocus, CameraView, CameraWay, DayStreets, EventBus, ExcitementSource, ExcitementSources
- `paint`: EntityHalo
- **still to be met, trait:** Baby (her), Blackout (the-event-manager), CameraHandover (her), City (street-things), CityDressing (houses), Crowd (crowd-keeper), CrowdAgent (crowd-keeper), EventManager (the-event-manager), FinalePlanner (escape-building), HeldGround (walkers), HintWatch (hints), PosterWalls (the-event-manager), ResistanceDirector (resistance), Stroller (her), TutorialRoute (routes)
- **still to be met, made:** CarFreeStart (cars), StrollerFocus (crowd-keeper)
- **still to be met, moved:** CityEdge (water-and-edge), ClosurePlanner (closures-and-regions), ThoughtBubble (figures)

## hints (29 scripts, 2118 lines)

- `base`: GameEnums, Palette, RunTrace, StreetSection, Tuning
- `rows`: StreetFilling, TreePictures
- `facts`: CityMap, HintLedger, Mover, WorldMap
- `ports`: EventBus, VisibleView
- `paint`: AtlasLibrary
- **still to be met, trait:** EventInstance (an-event), EventManager (the-event-manager), Stroller (her), ThoughtBubble (figures), ThoughtPicture (looks-of-people-and-animals), TutorialRoute (routes)
- **still to be met, moved:** ClosureMarker (street-things), ContactPoint (resistance), EventPictures (picture-tables), ParkFenceMarker (street-things), PosterWalls (the-event-manager), PushingFigure (figures)

## looks-of-people-and-animals (15 scripts, 1609 lines)

- `base`: DrawnStep, EightDirection, GroundShape, Palette, Tuning, WheelBob
- `rows`: BodySpec, EventDef, LookSpec
- `facts`: BodyStance, StandingPiece
- `ports`: DrawnView
- `paint`: DrawLayer, EntityHalo, Footprint, GroundShadow, MarkNode, ModelledFigure, Overhangs, Sprites
- **still to be met, trait:** EventDrawer (picture-tables), EventFlock (events-that-chase), EventInstance (an-event), EventScenery (the-event-manager), EventTrail (an-event)
- **still to be met, made:** PursuerPose (picture-tables), Rant (picture-tables)
- **still to be met, moved:** EventFootprints (picture-tables), EventPictures (picture-tables), Navigator (finding-the-way)

## rigs (12 scripts, 2384 lines)

- `base`: CityExit, FrameTiming, GameEnums, GroundRule, RunTrace, Tuning, UnshortenedGround
- `rows`: DaySpec, ResistanceSteps, RunConfig
- `facts`: BlockLayout, BodyStance, CityMap, CrowdLanes, EventPlan, RunHeader, RunState, StandingPiece, Tile, TrafficSignals
- `ports`: DayStreets, EventBus
- **still to be met, trait:** Baby (her), Crowd (crowd-keeper), CrowdAgent (crowd-keeper), DayController (day-flow), EventInstance (an-event), EventManager (the-event-manager), InteriorMapPlan (escape-building), ResistanceDirector (resistance), Stroller (her), Telemetry (the-run-log)
- **still to be met, moved:** BuildingPlan (escape-building), DrawnFrame (frame-figures), Prop (street-things), RunFlow (day-flow), TouchControls (controls)

## screens (22 scripts, 2041 lines)

- `base`: BuildInfo, FrameTiming, GameEnums, Palette, Tuning
- `rows`: DaySpec, EventCatalogue, EventDef, ResistanceSteps, RunConfig, Texts
- `facts`: RunState
- `ports`: CrowdView, DrawnView, EdgeBadges, EventBus, ExcitementSource, ExcitementSources, Sitting, SummaryModel, VisibleView
- `paint`: AtlasLibrary, AtlasTable, EntityHalo
- **still to be met, trait:** Baby (her), CityDressing (houses), ControlsMode (controls), CrowdExcitement (crowd-keeper), EventInstance (an-event), EventManager (the-event-manager), HintKind (hints), PendingWarning (events-sent-to-her), ScreenOrientation (controls), Stroller (her), TouchControls (controls)
- **still to be met, moved:** BackToRouteWatcher (hints), ButtonGeometry (controls), EventPictures (picture-tables), InteriorScene (escape-building), SeenCase (hints), TouchInput (controls), ViewShake (her), WalkThroughHutWatcher (hints)

In all, classes of other parts still named: trait 389, made 102, moved 162 (a class counted once for each part that names it).
