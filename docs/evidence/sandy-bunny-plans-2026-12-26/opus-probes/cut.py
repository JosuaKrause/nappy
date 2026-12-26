"""The proposed cut: every script of src/ in exactly one part. Prints each part's size, and every name one
part takes from another part that is not a contract: those are the places where a contract (a record, a moved
function, a trait) has to stand before the builders start. `python3 cut.py -v` names them."""
import graph as G,collections,sys,re
I=G.info
CONTRACT=['base','rows','facts','ports','paint']
def names(s):return s.split()
P={
# contracts: written first
'base':names('Field GameEnums GroundRule GroundShape HerGround Offscreen Palette SeededOrder TileAxis TileGrid UnshortenedGround VehicleFootprint VehicleThere VehicleTouch Tuning PursuitSpec StreetLattice StreetSection CitySizes StreetSide StreetLane ShutLanes EightDirection MarbleBag RectBuckets RunTrace FrameTiming BuildInfo CityExit Stride WheelBob RollingWheels DrawnStep FrontGrid FrontPlaces'),
'rows':names('RunConfig DevFlags DaySpec ResistanceSteps Texts Fixture FixtureKinds'),
'facts':names('WorldMap CityMap StreetNetwork Tile BlockLayout BlockPlan CityState RouteCells Mover MoveProposal ProposedMoves SeparationPass RoadShare BlockedLayer DrivenWay GateState CityFixtures CalmEdge ParkLayout ParkPaths ParkFurniture Playground HeldStreets TutorialGround CrowdLanes ReachabilityGrid ReachabilityFlood RoadClosure RoadDugUp ParkClosure ChalkMarks TrafficSignals RegionPlan Corridor RouteSource EventPlan BodyStance ShutGround EventSave WhereItStands StandingPiece DrawnBoxes Location LossCause DayEnd RunState RunCalendar RunFacts RunHeader RunStateRegistry RunSubState SettledState HintLedger AttemptSpendState PelicanState PosterState ResistanceRunState LocationOffer LocationFit StreetSpread ThroughRoads DayEvents InteriorTile'),
'paint':names('AtlasLibrary SceneryDrawer ScenerySprite SceneryLayer SceneryResidence GroundShadow EntityHalo SourceRim MarkNode Sprites DrawLayer WorldLayers WorldContext Overhangs Footprint RectCut AtlasTable ShadowDrawer FrontDrawer RoofDrawer ModelledFigure'),
'ports':names('EventBus VisibleView ViewFocus WhereSheIs PassersBy EventReports Warning WarningBoard Bump CrosswalkWish EdgeBadges ExcitementSources ExcitementSource ScreenCover DrawnView HerOnTheStreet HerCrossing CameraView DoorHolds CrowdView CrowdTiming CrowdFocus CameraWay CameraFocus DayStreets VehicleDoor PlacementView WayIn SummaryModel Sitting ReleaseLatch JunctionBoxes'),
# the model
'city-making':names('CityGenerator StreetLayout'),
'city-dressing':names('StreetSpots StreetTrees StreetFixturePlan GarbageSacks Litter Graffiti GraffitiPlaces TakenGround GroundTiles WindowDeal LightTurns RoomMover GraffitiLook TrashKit'),
'routes':names('RouteTree TutorialRoute ArchwayTintEnd TutorialWalks'),
'closures-and-regions':names('ClosurePlanner ClosureDraw NarrowTargetPool FireStreets RegionPlanner'),
'seals':names('SealPlanner'),
'street-judge':names('WalkGround PlanBuilder RoutePieceAsk RoomAsk StreetRule StreetInvalidation PlanBoxes RowGround'),
'escape-building':names('InteriorMap InteriorMapPlan BuildingPlan FinalePlanner BuildingRooms InteriorScene InteriorTileSet'),
# walking about
'finding-the-way':names('Navigator ChaseWay WalkField WalkFieldRepair GiveWay LaneBerth SpawnSiting WayPastHer'),
'her':names('Stroller Baby LeadGrowth CameraTickPlace StrollerViewFocus ViewShake CameraHandover'),
'events-sent-to-her':names('EventDirector EventsAhead WalkSiting SitingMaker SitedGround NearbyPlans PlansWithinReach RoadToAStop SetOffWatch PendingWarning EncounterWatch WalkEvents'),
'the-event-manager':names('EventManager EventWorld EventSpawner EventStreaming EventSources ShotEvents DayPlanner CheckpointController EventScenery PosterWalls Blackout StreetLamps'),
'resistance':names('ResistanceDirector ContactPoint StationWay NeighborStarts HandPlaces ResistanceHappenings RaidVans DroppingArm'),
'the-cordon':names('ParkCordon CordonOfficer CordonPole CordonRibbon CordonStringer CordonTape CordonTrail CarriedPoles KeptWalkField ParkCordonGround ParkLeaver'),
# looks
'figures':names('ParentFigure CarryingFigure PushingFigure AgentLook CarLook WalkerLook WalkerFigure PanTimetable StandingMotion ThoughtBubble PuppetPictures'),
'atlas-and-ground':names('GroundLayers GroundRecipe GroundPaving GroundPieces GroundSheet SceneryGround SceneryRegion SceneryResidency SceneryWater'),
'water-and-edge':names('SeaWallSplash SeaWallWater SouthWaterTile CityEdge QuayLantern QuayRail FountainWater'),
'houses':names('Building BuildingFacade HouseFront PublicFront RoofSilhouettes RoomRunner CityFronts CityDressing LampShine'),
'shadows':names('BuildingShadows RoofShadows ShadeArea'),
'street-things':names('City CityDecals CraneLoadSprite CrossingLight FixtureSprite LampLight Prop StreetFillingSprite TrafficLight TrafficLightDrawer WalkLight PosterArt ClosureMarker ParkFenceMarker'),
'park-people':names('ParkFigure ParkKit ParkPeople ParkPersonClock ParkPersonLook ParkThing ParkTrees'),
# flow and screen
'saves-and-counts':names('GameSave VisitCounter GoatCounterOutbox GoatCounterPlatform'),
'the-run-log':names('Telemetry TelemetryLog TelemetryMap TelemetryObserver TelemetryPage RunSession'),
'frame-figures':names('BurstRecorder FrameCost FrameLedger FrameRecord FrameRecordTiming FrameRecorder FrameTrace FrameTraceBuffer FrameWatch FrameGraph DrawnFrame TelemetryPictureWriter TelemetryScreen TelemetryShots TelemetryViewportScreen DebugLayers DebugModeNote DebugReadout EventRouteLines RouteLines'),
'controls':names('TouchControls TouchInput ScreenOrientation ButtonGeometry WebDisplay ReturnWindow ControlsMode SoftArrival'),
'the-game':names('SimulationBuilder'),
# the large folders cut once more
'walkers':names('WalkerStrategy LaneMover LaneStrategy LanePlan LaneRun WaitAtTheCurb CurbPlaces CurbGround ClearGround CrowdField HeldGround LanePlaces WalkOver WalkerDoorHold'),
'cars':names('CarStrategy CarTurn CarOverALine CarEntryHold CarStrike GapInTheTraffic LongTurn PeopleOnTheRoad TrafficIndex CarFreeStart'),
'an-event':names('EventInstance EventBody EventExcitement EventSurroundings ChargeRecord AskedAgain EventBehaviour EventBehaviours EventReports2 EventSeenWarning EventHold EventNoticeRun EventBump EventTrail EventUnreachable EventSetOffRun'),
'events-that-chase':names('EventPursuit EventInvestigation EventGrab EventOfficer EventFlock EventBarrierPost EventDoorQueue RoadblockFarGuard TrailingBack'),
'events-that-drive-or-leave':names('EventCarDriving EventCarBerth EventDeparture EventRouteWalk WayOn'),
'looks-of-vehicles-and-barriers':names('EventVehicleLook ModelledVehicle RoadblockLook CheckpointLook BoomLook StreetLoopLook SidewalkFillingLook CrashLook SteamGrates VanCrewClock FireLook BuildingFire'),
'picture-tables':names('EventFootprints EventPictures PlacementPictures EventLooks EventDrawer PursuerPose Rant'),
'dawn-draws':names('UnitDraw DayUnits UnitBags WholeWalkBag UnitFills UnitRoom PlacementUnit MarbleDraw MarbleDrawJob DayLocations DayReach RuledLocationGround LocationGround StreetLocations SteppedWork'),
'scene-recipes':names('SceneRecipe SceneRecipeDraft SceneRecipeRuntime RecipeCityBuilder RecipeCityContext RecipeCrowdWatch'),
}
D={'src/events/data':'rows','src/visuals':'atlas-and-ground','src/city':'street-things','src/crowd':'crowd-keeper','src/events/model/street_rules':'street-judge','src/events/model':'dawn-phases','src/events/simulation/behaviours':'an-event','src/events/simulation/views':'looks-of-people-and-animals','src/player/hints':'hints','src/run':'day-flow','src/day':'day-flow','src/ui':'screens','src/dev':'rigs','src/resistance':'resistance','src/routes':'routes','src/world':'finding-the-way','src/telemetry':'the-run-log','src/interior':'escape-building'}
of={}
name={i['name']:p for p,i in I.items()}
for part,ns in P.items():
    for n in ns:
        if n in name:
            assert n not in of,n
            of[n]=part
city_data=[n for n,p in name.items() if p.startswith('src/city/') and I[p]['layer']=='data' and n not in of]
for n in city_data:of[n]='rows'
for n,p in name.items():
    if n in of:continue
    if n=='main':of[n]='the-game';continue
    d=p.rsplit('/',1)[0]
    while d not in D:
        d=d.rsplit('/',1)[0]
        assert '/' in d,(n,p)
    of[n]=D[d]
size=collections.defaultdict(lambda:[0,0])
for n,p in name.items():size[of[n]][0]+=1;size[of[n]][1]+=I[p]['loc']
order=CONTRACT
ed=collections.defaultdict(list);up=[]
tot=0
for n,p in name.items():
    for d in I[p]['deps']:
        m=I[d]['name'];a,b=of[n],of[m]
        if a==b:continue
        tot+=1
        k=len(re.findall(r'\b'+m+r'\b',I[p]['code']))
        if b in order and (a not in order or order.index(b)<order.index(a)):continue
        (up if a in order else ed[a]).append((b,n,m,k))
if __name__=='__main__':
    print('names taken across the cut:',tot,'; from a contract:',tot-sum(map(len,ed.values()))-len(up),'; contracts naming what is not below them:',len(up),'; part from part:',sum(map(len,ed.values())))
    ex=('the-game','rigs','scene-recipes')
    print('   of those, by the root and the rigs, which may name everything:',sum(len(ed[x]) for x in ex))
    for k in list(P)+sorted(set(D.values())-set(P)):
        if k not in size:continue
        c=collections.Counter(b for b,*_ in ed[k])
        print(f'{k:22}{size[k][0]:4} files{size[k][1]:7} lines','' if k in order else ' takes from: '+', '.join(f'{a} {b}' for a,b in c.most_common()))
        if '-v' in sys.argv:
            for b,n,m,q in sorted(ed[k]):print('        ',b,':',n,'->',m,'x%d'%q)
    print('CONTRACT UPWARD');[print('   ',of[n],n,'->',b,m,'x%d'%k) for b,n,m,k in sorted(up,key=lambda x:(of[x[1]],x[1]))]
if __name__=='__main__' and '-f' in sys.argv:
    # faces: classes of a part that others may name because a record or a trait of theirs stands in a contract
    uses=collections.defaultdict(set)
    for a,l in ed.items():
        if a in('the-game','rigs','scene-recipes'):continue
        for b,n,m,k in l:uses[m].add(n)
    tot=sum(map(len,uses.values()));run=0
    for i,(m,u) in enumerate(sorted(uses.items(),key=lambda x:-len(x[1]))):
        run+=len(u)
        print(f'{i+1:3} {m:24}{of[m]:22}{len(u):4} {100*run//tot}%')

if __name__=='__main__' and '-k' in sys.argv:
    kind=collections.Counter()
    for a,l in ed.items():
        if a in('the-game','rigs','scene-recipes'):continue
        for b,n,m,k in l:
            t=I[name[n]]['code']
            made=re.search(r'\b'+m+r'\.(?:new|for_|of|on|build|make)\w*\(',t)
            typed=re.search(r':\s*(?:Array\[)?'+m+r'\b|->\s*(?:Array\[)?'+m+r'\b|\bis '+m+r'\b|\bas '+m+r'\b|extends '+m+r'\b|\['+m+r'\]',t)
            kind['held, and made there' if made and typed else 'made there, used at once' if made else 'held or handed' if typed else 'a function or a constant of its class alone']+=1
    print(kind)
