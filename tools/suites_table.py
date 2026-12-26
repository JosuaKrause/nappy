#!/usr/bin/env python3
"""The table of the old test suites, game/suites.tsv: what becomes of each in the game in Rust.

One row for each tests/test_*.gd, so that no old rule is lost without a line that says so. The
builder of a part answers for the rows of their part, and the reviewer of the part checks them.
This script fills what can be counted and guesses the rest; a reader judges. `--help` says how.
"""

from __future__ import annotations

import argparse
import re
import sys
from collections import Counter
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import layer_map

ROOT = Path(__file__).resolve().parent.parent

NOT_JUDGED = "not judged yet"

KINDS = (
    "carried over",
    "without the tree",
    "whole-day run",
    "browser",
    "recipe",
    "check of the Rust",
    "gone",
)

# Pieces of the move that answer for a suite and have no crate under game/crates/.
PIECES_WITHOUT_A_CRATE = ("bake", "captures", "docs", "recorder", "tools", "whole-day-replays", "workspace")

CONTRACTS = ("base", "rows", "facts", "ports", "paint")

# Parts of the plan that are one crate, since they ask each other all the time: a folder under game/crates/ that still
# carries the old name answers to the new one, and a row may name only the new one.
MERGED_PARTS = {
    "walkers": "crowd",
    "cars": "crowd",
    "crowd-keeper": "crowd",
    "events-that-chase": "an-event",
    "events-that-drive-or-leave": "an-event",
    "events-sent-to-her": "the-event-manager",
    "looks-of-people-and-animals": "event-looks",
    "looks-of-vehicles-and-barriers": "event-looks",
}

COLUMNS = ("suite", "lines", "checks", "part", "also", "becomes", "why")

NOT_OWED_COLUMNS = ("suite", "part", "why")

# The cross-check of `--doubtful`. A script that more suites than this name is one they build their
# scene with (the map, an event's row, the mother as a body), so naming it says nothing of the part.
# A script a suite calls this often is one it tests, whether or not its opening comment names it.
NAMED_BY_MANY = 40
USED_OFTEN = 5

# Which part takes each old class, as the plan of the move cuts src/: the classes it names by part,
# then a part for each folder for the classes it does not name. A city class of the data layer
# (tools/layer_map.py) that no part names goes to `rows`.
PART_CLASSES: dict[str, str] = {
    "base": "Field GameEnums GroundRule GroundShape HerGround Offscreen Palette SeededOrder TileAxis TileGrid "
    "UnshortenedGround VehicleFootprint VehicleThere VehicleTouch Tuning SixteenDirection PursuitSpec "
    "StreetLattice StreetSection CitySizes StreetSide StreetLane ShutLanes EightDirection MarbleBag "
    "RectBuckets RunTrace FrameTiming BuildInfo CityExit Stride WheelBob RollingWheels DrawnStep FrontGrid "
    "FrontPlaces",
    "rows": "WallFall SeenCase RunConfig DevFlags DaySpec ResistanceSteps Texts Fixture FixtureKinds",
    "facts": "WorldMap CityMap StreetNetwork Tile BlockLayout BlockPlan CityState RouteCells Mover MoveProposal "
    "ProposedMoves SeparationPass RoadShare BlockedLayer DrivenWay GateState CityFixtures CalmEdge ParkLayout "
    "ParkPaths ParkFurniture Playground HeldStreets TutorialGround CrowdLanes ReachabilityGrid ReachabilityFlood "
    "RoadClosure RoadDugUp ParkClosure ChalkMarks TrafficSignals RegionPlan Corridor RouteSource EventPlan "
    "BodyStance ShutGround EventSave WhereItStands StandingPiece DrawnBoxes Location LossCause DayEnd RunState "
    "RunCalendar RunFacts RunHeader RunStateRegistry RunSubState SettledState HintLedger AttemptSpendState "
    "PelicanState PosterState ResistanceRunState LocationOffer LocationFit StreetSpread ThroughRoads DayEvents "
    "InteriorTile MarkReach FallPlaces",
    "paint": "AtlasLibrary SceneryDrawer ScenerySprite SceneryLayer SceneryResidence GroundShadow EntityHalo "
    "SourceRim MarkNode Sprites DrawLayer WorldLayers WorldContext Overhangs Footprint RectCut AtlasTable "
    "ShadowDrawer FrontDrawer RoofDrawer ModelledFigure",
    "ports": "EventBus VisibleView ViewFocus WhereSheIs PassersBy EventReports Warning WarningBoard Bump "
    "CrosswalkWish EdgeBadges ExcitementSources ExcitementSource ScreenCover DrawnView HerOnTheStreet HerCrossing "
    "CameraView DoorHolds CrowdView CrowdTiming CrowdFocus CameraWay CameraFocus DayStreets VehicleDoor "
    "PlacementView WayIn SummaryModel Sitting ReleaseLatch JunctionBoxes",
    "city-making": "CityGenerator StreetLayout",
    "city-dressing": "StreetSpots StreetTrees StreetFixturePlan GarbageSacks Litter Graffiti GraffitiPlaces "
    "TakenGround GroundTiles WindowDeal LightTurns RoomMover GraffitiLook TrashKit",
    "routes": "RouteTree TutorialRoute ArchwayTintEnd TutorialWalks",
    "closures-and-regions": "ClosurePlanner ClosureDraw NarrowTargetPool FireStreets RegionPlanner",
    "seals": "SealPlanner",
    "street-judge": "WalkGround PlanBuilder RoutePieceAsk RoomAsk StreetRule StreetInvalidation PlanBoxes RowGround",
    "escape-building": "InteriorMap InteriorMapPlan BuildingPlan FinalePlanner BuildingRooms InteriorScene "
    "InteriorTileSet",
    "finding-the-way": "Navigator ChaseWay WalkField WalkFieldRepair GiveWay LaneBerth SpawnSiting WayPastHer",
    "her": "Stroller Baby LeadGrowth CameraTickPlace StrollerViewFocus ViewShake CameraHandover",
    "the-event-manager": "EventDirector EventsAhead WalkSiting SitingMaker SitedGround NearbyPlans PlansWithinReach "
    "RoadToAStop SetOffWatch PendingWarning EncounterWatch WalkEvents EventManager EventWorld EventSpawner "
    "EventStreaming EventSources ShotEvents DayPlanner CheckpointController EventScenery PosterWalls Blackout "
    "StreetLamps",
    "resistance": "ResistanceDirector ContactPoint StationWay NeighborStarts HandPlaces ResistanceHappenings "
    "RaidVans DroppingArm",
    "the-cordon": "ParkCordon CordonOfficer CordonPole CordonRibbon CordonStringer CordonTape CordonTrail "
    "CarriedPoles KeptWalkField ParkCordonGround ParkLeaver",
    "figures": "ParentFigure CarryingFigure PushingFigure AgentLook CarLook WalkerLook WalkerFigure PanTimetable "
    "StandingMotion ThoughtBubble PuppetPictures",
    "atlas-and-ground": "GroundLayers GroundRecipe GroundPaving GroundPieces GroundSheet SceneryGround "
    "SceneryRegion SceneryResidency SceneryWater",
    "water-and-edge": "SeaWallSplash CityEdge QuayLantern QuayRail FountainWater HarborWater HarborWaves",
    "houses": "Building BuildingFacade HouseFront PublicFront RoofSilhouettes RoomRunner CityFronts CityDressing "
    "LampShine FallenWall",
    "shadows": "BuildingShadows RoofShadows ShadeArea",
    "street-things": "City CityDecals CraneLoadSprite CrossingLight FixtureSprite LampLight Prop StreetFillingSprite "
    "TrafficLight TrafficLightDrawer WalkLight PosterArt ClosureMarker ParkFenceMarker ParkThing ParkTrees",
    "park-people": "ParkFigure ParkKit ParkPeople ParkPersonClock ParkPersonLook ParkSwing",
    "saves-and-counts": "GameSave VisitCounter GoatCounterOutbox GoatCounterPlatform",
    "the-run-log": "Telemetry TelemetryLog TelemetryMap TelemetryObserver TelemetryPage RunSession",
    "frame-figures": "BurstRecorder FrameCost FrameLedger FrameRecord FrameRecordTiming FrameRecorder FrameTrace "
    "FrameTraceBuffer FrameWatch FrameGraph DrawnFrame TelemetryPictureWriter TelemetryScreen TelemetryShots "
    "TelemetryViewportScreen DebugLayers DebugModeNote DebugReadout EventRouteLines RouteLines",
    "controls": "TouchControls TouchInput ScreenOrientation ButtonGeometry WebDisplay ReturnWindow ControlsMode "
    "SoftArrival",
    "the-game": "SimulationBuilder",
    "shell": "StartTimes StartTimesPage",
    "crowd": "WalkerStrategy LaneMover LaneStrategy LanePlan LaneRun WaitAtTheCurb CurbPlaces CurbGround ClearGround "
    "CrowdField HeldGround LanePlaces WalkOver WalkerDoorHold CarStrategy CarTurn CarOverALine CarEntryHold CarStrike "
    "GapInTheTraffic LongTurn PeopleOnTheRoad TrafficIndex CarFreeStart CarsComingBy",
    "an-event": "EventInstance EventBody EventExcitement EventSurroundings ChargeRecord AskedAgain EventBehaviour "
    "EventBehaviours EventSeenWarning EventHold EventNoticeRun EventBump EventTrail EventUnreachable EventSetOffRun "
    "EventPursuit EventInvestigation EventGrab EventOfficer EventFlock EventBarrierPost EventDoorQueue "
    "RoadblockFarGuard TrailingBack EventCarDriving EventCarBerth EventDeparture EventRouteWalk WayOn",
    "event-looks": "EventVehicleLook ModelledVehicle RoadblockLook CheckpointLook BoomLook StreetLoopLook "
    "SidewalkFillingLook CrashLook SteamGrates VanCrewClock FireLook BuildingFire VehicleLamps",
    "picture-tables": "EventFootprints EventPictures PlacementPictures EventLooks EventDrawer PursuerPose Rant",
    "dawn-draws": "UnitDraw DayUnits UnitBags WholeWalkBag UnitFills UnitRoom PlacementUnit MarbleDraw "
    "MarbleDrawJob DayLocations DayReach RuledLocationGround LocationGround StreetLocations SteppedWork",
    "scene-recipes": "SceneRecipe SceneRecipeDraft SceneRecipeRuntime RecipeCityBuilder RecipeCityContext "
    "RecipeCrowdWatch",
}

PART_FOLDERS: dict[str, str] = {
    "src/events/data": "rows",
    "src/visuals": "atlas-and-ground",
    "src/city": "street-things",
    "src/crowd": "crowd",
    "src/events/model/street_rules": "street-judge",
    "src/events/model": "dawn-phases",
    "src/events/simulation/behaviours": "an-event",
    "src/events/simulation/views": "event-looks",
    "src/player/hints": "hints",
    "src/run": "day-flow",
    "src/day": "day-flow",
    "src/ui": "screens",
    "src/dev": "rigs",
    "src/resistance": "resistance",
    "src/routes": "routes",
    "src/world": "finding-the-way",
    "src/telemetry": "the-run-log",
    "src/interior": "escape-building",
}

HELP_HOW_TO_JUDGE = f"""
The table is game/suites.tsv: one row for each tests/test_*.gd, tab separated:
  suite    the file's name
  lines    its lines that are neither blank nor a comment        (filled by --fill)
  checks   the check() and close_to() calls written in it        (filled by --fill); a suite whose
           cases are in a rig file (tests/*_rig.gd) counts 0, and is judged by the rig's funcs
  part     the one part (a folder of game/crates/) or contract that answers for the row; parts that are one crate
           are named as that crate: {", ".join(sorted(set(MERGED_PARTS.values())))}
  also     other parts whose rules it touches, comma separated, or -
  becomes  one of: {", ".join(KINDS)}
  why      one plain sentence naming the rule the suite holds, or the fact of Godot it was about
           After it, where the suite is carried over in the new game: `Carried:` with the test's path
           under game/crates/, and `Owed by` with each case still missing and the part that owes it.

How a row is judged. Read the suite's opening comment, its func names and the texts of its checks
(--digest prints the first two); read more only where those do not say it.
  part     Where the suite names several parts, the one whose rule it holds, the rest in `also`. A
           contract (base, rows, facts, ports, paint) takes a suite whose rule is about a value or a
           question the contract holds, not about who makes it.
  becomes  carried over       rules on values, with hand-made cases: they become unit tests of the part
           without the tree   the rule stays, the nodes, frames and signals it stood up go
           whole-day run      it boots the whole game or plays days of it
           browser            it is about the page: the store, the window, keys, touches, a query
           recipe             it plays a scene recipe, and the recipe is carried over
           check of the Rust  it reads the source's text or holds a rule of the code's shape, which
                              a check over the Rust holds
           gone               ONLY when every check in it is about Godot (loading, leaks,
                              interpolation, z_index, node names) or about something the compiler
                              holds from now on; never a guess. One check of the game's own rule
                              keeps the suite, under the kind of that rule.
  why      The rule, not the file: "a car brakes for her on a crosswalk", not "tests cars". A name
           the player would not know gets its clause. Present tense.
A row whose why is "{NOT_JUDGED}" carries the script's first guess in part, also and becomes; --fill
refreshes those guesses and never touches a judged row's part, also, becomes or why. --check fails
on such a row, so a new suite is judged in the change that adds it.

--apply FILE takes one row a line, `suite|part|also|becomes|why`, with - for no other part.

The cross-check (--doubtful, part of --check). A suite named for the class it drives often holds rules
that stand in another class, which another part builds. So for each suite the script takes the
scripts of src/ it names (those its opening comment names, those it preloads, those it calls
{USED_OFTEN} times or more), leaves out what more than {NAMED_BY_MANY} suites name and what a contract
holds, and prints each part that owns one of the rest and stands in neither `part` nor `also`. A row
of the kind `gone` is not asked. Such a part is answered by opening the suite: where a check holds a
rule of that part, the row names it (as `part` where it is the rule the suite is about, else in
`also`); where the suite only builds its scene with the script or reads what it gives, the reason
goes into game/suites-not-owed.tsv, `suite`, `part`, `why`, tab separated. --check fails on a part
with neither, and on a reason that no part asks for any more.
"""


@dataclass
class Row:
    suite: str
    lines: int
    checks: int
    part: str
    also: str
    becomes: str
    why: str

    def judged(self) -> bool:
        return self.why != NOT_JUDGED

    def text(self) -> str:
        return "\t".join(str(getattr(self, c)) for c in COLUMNS)


def table_path(root: Path) -> Path:
    return root / "game" / "suites.tsv"


def suite_names(root: Path) -> list[str]:
    return sorted(p.name for p in (root / "tests").glob("test_*.gd"))


def known_parts(root: Path) -> set[str]:
    crates = root / "game" / "crates"
    found = {p.name for p in crates.iterdir() if p.is_dir()} if crates.is_dir() else set()
    return {MERGED_PARTS.get(name, name) for name in found} | set(PIECES_WITHOUT_A_CRATE)


def code_lines(text: str) -> list[str]:
    return [line for line in text.splitlines() if line.strip() and not line.strip().startswith("#")]


def count_checks(code: str) -> int:
    return len(re.findall(r"\b\w+\.(?:check|close_to)\(", code))


def layer_of(rel: str) -> str:
    """The layer tools/layer_map.py puts a file in: its own entry, else its nearest folder's."""
    if rel in layer_map.FILES:
        return layer_map.FILES[rel]
    folder = rel
    while "/" in folder:
        folder = folder.rsplit("/", 1)[0]
        if folder in layer_map.FOLDERS:
            return layer_map.FOLDERS[folder]
    return ""


def script_parts(root: Path) -> list[tuple[str, str, str]]:
    """Each script of src/ that a part takes: its path, its class_name (or "") and the part."""
    named = {name: part for part, names in PART_CLASSES.items() for name in names.split()}
    found_scripts: list[tuple[str, str, str]] = []
    for path in sorted((root / "src").rglob("*.gd")):
        rel = path.relative_to(root).as_posix()
        found = re.search(r"^class_name\s+(\w+)", path.read_text(encoding="utf-8"), re.MULTILINE)
        name = found.group(1) if found else ""
        part = "the-game" if path.stem == "main" else named.get(name)
        if part is None and rel.startswith("src/city/") and layer_of(rel) == "data":
            part = "rows"
        folder = rel
        while part is None and "/" in folder:
            folder = folder.rsplit("/", 1)[0]
            part = PART_FOLDERS.get(folder)
        if part is not None:
            found_scripts.append((rel, name, part))
    return found_scripts


def class_parts(root: Path) -> tuple[dict[str, str], dict[str, str]]:
    """Each class_name of src/ and each script's file stem, with the part that takes it."""
    scripts = script_parts(root)
    by_class = {name: part for _, name, part in scripts if name}
    by_stem = {Path(rel).stem: part for rel, _, part in scripts}
    return by_class, by_stem


def guess_parts(suite: str, code: str, by_class: dict[str, str], by_stem: dict[str, str]) -> tuple[str, str]:
    """The part of the script a suite is named for, else the one it names most; and the others."""
    counts: Counter[str] = Counter()
    for word in re.findall(r"\b[A-Z]\w+\b", code):
        if word in by_class:
            counts[by_class[word]] += 1
    ranked = [p for p, _ in sorted(counts.items(), key=lambda i: (i[0] in CONTRACTS, -i[1], i[0]))]
    words = suite.removeprefix("test_").removesuffix(".gd").split("_")
    stems = ("_".join(words[:n]) for n in range(len(words), 0, -1))
    named = next((by_stem[stem] for stem in stems if stem in by_stem), None)
    part = named or (ranked[0] if ranked else "the-game")
    others = [p for p in ranked if p != part and p not in CONTRACTS][:3]
    return part, ",".join(others) or "-"


def guess_kind(code: str) -> str:
    if re.search(r"booted_main|main\.tscn|full_run_rig", code):
        return "whole-day run"
    if re.search(r"SceneRecipe|scene_recipe", code):
        return "recipe"
    if re.search(r"JavaScriptBridge|JavaScriptObject", code):
        return "browser"
    if "FileAccess" in code and "res://src" in code:
        return "check of the Rust"
    if re.search(r"\bawait\b|add_child\(|get_tree\(", code):
        return "without the tree"
    return "carried over"


def read_table(root: Path) -> tuple[list[Row], list[str]]:
    """The rows of the table, and what is wrong with its shape."""
    path = table_path(root)
    if not path.is_file():
        return [], [f"{path.relative_to(root)} is missing; run tools/suites_table.py --fill"]
    lines = path.read_text(encoding="utf-8").splitlines()
    problems: list[str] = []
    if not lines or lines[0].split("\t") != list(COLUMNS):
        problems.append(f"the first line must be the column names: {' '.join(COLUMNS)}")
    rows: list[Row] = []
    for number, line in enumerate(lines[1:], start=2):
        cells = line.split("\t")
        if len(cells) != len(COLUMNS) or not cells[1].isdigit() or not cells[2].isdigit():
            problems.append(f"line {number}: expected {len(COLUMNS)} tab separated cells, the 2nd and 3rd counts")
            continue
        rows.append(Row(cells[0], int(cells[1]), int(cells[2]), cells[3], cells[4], cells[5], cells[6]))
    return rows, problems


def write_table(root: Path, rows: list[Row]) -> None:
    path = table_path(root)
    path.parent.mkdir(parents=True, exist_ok=True)
    body = ["\t".join(COLUMNS), *(row.text() for row in sorted(rows, key=lambda r: r.suite))]
    path.write_text("\n".join(body) + "\n", encoding="utf-8")


def fill(root: Path) -> tuple[list[Row], list[str]]:
    """The table brought up to date with tests/, and the suites whose rows were dropped."""
    old = {row.suite: row for row in read_table(root)[0]}
    by_class, by_stem = class_parts(root)
    rows: list[Row] = []
    for suite in suite_names(root):
        lines = code_lines((root / "tests" / suite).read_text(encoding="utf-8"))
        code = "\n".join(lines)
        row = old.get(suite)
        if row is None or not row.judged():
            part, also = guess_parts(suite, code, by_class, by_stem)
            row = Row(suite, 0, 0, part, also, guess_kind(code), NOT_JUDGED)
        row.lines, row.checks = len(lines), count_checks(code)
        rows.append(row)
    return rows, sorted(set(old) - {row.suite for row in rows})


def row_problems(row: Row, parts: set[str]) -> list[str]:
    named = [row.part] + ([] if row.also == "-" else row.also.split(","))
    problems = [f"{row.suite}: unknown part '{p}'" for p in named if p not in parts]
    if row.becomes not in KINDS:
        problems.append(f"{row.suite}: unknown kind '{row.becomes}'")
    if not row.why.strip():
        problems.append(f"{row.suite}: empty reason")
    return problems


def apply(root: Path, judgments: str) -> list[str]:
    """Writes the judged rows of `judgments` into the table, or returns why it writes nothing."""
    rows, problems = read_table(root)
    by_suite = {row.suite: row for row in rows}
    parts = known_parts(root)
    changed: list[Row] = []
    for number, line in enumerate(judgments.splitlines(), start=1):
        if not line.strip() or line.startswith("#"):
            continue
        cells = [c.strip() for c in line.split("|")]
        if len(cells) != 5:
            problems.append(f"line {number}: expected suite|part|also|becomes|why")
            continue
        suite, part, also, becomes, why = cells
        if suite not in by_suite:
            problems.append(f"line {number}: no row for {suite}")
            continue
        row = Row(suite, by_suite[suite].lines, by_suite[suite].checks, part, also, becomes, why)
        problems += [f"line {number}: {p}" for p in row_problems(row, parts)]
        changed.append(row)
    if problems:
        return problems
    by_suite.update({row.suite: row for row in changed})
    write_table(root, list(by_suite.values()))
    return []


def check(root: Path) -> list[str]:
    rows, problems = read_table(root)
    if not rows:
        return problems or ["the table has no rows"]
    suites = set(suite_names(root))
    parts = known_parts(root)
    seen = Counter(row.suite for row in rows)
    problems += [f"{suite}: a suite without a row" for suite in sorted(suites - set(seen))]
    problems += [f"{suite}: a row without a suite" for suite in sorted(set(seen) - suites)]
    problems += [f"{suite}: more than one row" for suite, n in sorted(seen.items()) if n > 1]
    for row in rows:
        problems += row_problems(row, parts)
    problems += [f"{row.suite}: {NOT_JUDGED}" for row in rows if not row.judged()]
    return problems + open_doubts(root, rows)


def scripts_named(text: str, names: dict[str, str], paths: dict[str, str]) -> tuple[Counter[str], set[str]]:
    """How often a suite's code names each script, and those its opening or a preload names.

    `names` maps a class_name to itself and `paths` a script's res:// path to the name it goes by."""
    code = "\n".join(code_lines(text))
    uses = Counter(word for word in re.findall(r"\b[A-Z]\w+\b", code) if word in names)
    loads = re.findall(r"\b(?:pre)?load\(\s*\"res://(src/[\w/]+\.gd)\"", code)
    preloaded = [paths[path] for path in loads if path in paths]
    uses.update(preloaded)
    opening: list[str] = []
    for line in text.splitlines():
        if line.startswith("func "):
            break
        if line.startswith("#"):
            opening.append(line)
    said = {word for word in re.findall(r"\b[A-Z]\w+\b", "\n".join(opening)) if word in names}
    return uses, said | set(preloaded)


def doubts(root: Path, rows: list[Row]) -> dict[tuple[str, str], dict[str, int]]:
    """For each row, the parts it does not name that own a script the suite tests by name."""
    scripts = script_parts(root)
    part_of = {name or Path(rel).stem: part for rel, name, part in scripts}
    names = {name: name for _, name, _ in scripts if name}
    paths = {rel: name or Path(rel).stem for rel, name, _ in scripts}
    found = {
        row.suite: scripts_named((root / "tests" / row.suite).read_text(encoding="utf-8"), names, paths)
        for row in rows
        if (root / "tests" / row.suite).is_file()
    }
    named_by = Counter(name for uses, said in found.values() for name in set(uses) | said)
    out: dict[tuple[str, str], dict[str, int]] = {}
    for row in rows:
        if row.suite not in found or row.becomes == "gone":
            continue
        uses, said = found[row.suite]
        tested = said | {name for name, count in uses.items() if count >= USED_OFTEN}
        covered = {row.part, *row.also.split(",")}
        for name in sorted(tested):
            part = part_of[name]
            if named_by[name] <= NAMED_BY_MANY and part not in covered and part not in CONTRACTS:
                out.setdefault((row.suite, part), {})[name] = uses[name]
    return out


def not_owed_path(root: Path) -> Path:
    return root / "game" / "suites-not-owed.tsv"


def read_not_owed(root: Path) -> tuple[dict[tuple[str, str], str], list[str]]:
    """The reasons why a part owes a suite nothing, and what is wrong with the list's shape."""
    path = not_owed_path(root)
    if not path.is_file():
        return {}, []
    lines = path.read_text(encoding="utf-8").splitlines()
    name = path.relative_to(root).as_posix()
    problems: list[str] = []
    if not lines or lines[0].split("\t") != list(NOT_OWED_COLUMNS):
        problems.append(f"{name}: the first line must be the column names: {' '.join(NOT_OWED_COLUMNS)}")
    reasons: dict[tuple[str, str], str] = {}
    for number, line in enumerate(lines[1:], start=2):
        cells = line.split("\t")
        if len(cells) != len(NOT_OWED_COLUMNS) or not cells[2].strip():
            problems.append(f"{name} line {number}: expected a suite, a part and a reason, tab separated")
            continue
        if (cells[0], cells[1]) in reasons:
            problems.append(f"{name} line {number}: {cells[0]} and {cells[1]} stand there twice")
        reasons[cells[0], cells[1]] = cells[2]
    return reasons, problems


def open_doubts(root: Path, rows: list[Row]) -> list[str]:
    """Each doubtful part with no reason given, and each reason that no doubt asks for."""
    reasons, problems = read_not_owed(root)
    found = doubts(root, rows)
    for (suite, part), names in sorted(found.items()):
        if (suite, part) not in reasons:
            counted = ", ".join(f"{name} x{count}" for name, count in sorted(names.items()))
            problems.append(f"{suite}: doubtful: names neither as part nor as also '{part}', which owns {counted}")
    problems += [
        f"{suite}: a reason why '{part}' owes nothing, which nothing asks for"
        for suite, part in sorted(set(reasons) - set(found))
    ]
    return problems


def summary(rows: list[Row]) -> str:
    judged = [row for row in rows if row.judged()]
    kinds = Counter(row.becomes for row in judged)
    lines = [f"{len(rows)} suites, {len(judged)} judged, {len(rows) - len(judged)} {NOT_JUDGED}"]
    lines += [f"  {kind}: {kinds[kind]}" for kind in KINDS if kinds[kind]]
    return "\n".join(lines)


def digest(root: Path, parts: list[str], width: int) -> str:
    """The opening comment and func names of each suite of `parts` that is not judged yet."""
    out: list[str] = []
    for row in read_table(root)[0]:
        if row.judged() or (parts and row.part not in parts):
            continue
        text = (root / "tests" / row.suite).read_text(encoding="utf-8")
        head: list[str] = []
        for line in text.splitlines():
            if line.startswith("func "):
                break
            if line.startswith("#"):
                head.append(line.lstrip("#").strip())
        funcs = [f.lstrip("_").removeprefix("test_") for f in re.findall(r"^func (\w+)", text, re.MULTILINE)]
        names = " ".join(f for f in funcs if f not in ("run", "init", "ready"))
        out.append(f"## {row.suite} [{row.part}; {row.also}; {row.becomes}; {row.checks}]")
        out.append(" ".join(h for h in head if h)[:width])
        out.append(f"  f: {names[:width]}")
    return "\n".join(out)


def parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="tools/suites_table.py",
        description="Fill, check and read game/suites.tsv, the table of what becomes of each old test suite.",
        epilog=HELP_HOW_TO_JUDGE + "\nExample: tools/suites_table.py --check",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        allow_abbrev=False,
    )
    mode = p.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="fail on a missing, stray, unjudged or doubtful row")
    mode.add_argument("--doubtful", action="store_true", help="print the parts a row may miss, with no reason given")
    mode.add_argument("--fill", action="store_true", help="add and drop rows, recount, guess the rows not judged")
    mode.add_argument("--summary", action="store_true", help="count the judged rows by kind")
    mode.add_argument("--apply", metavar="FILE", type=Path, help="write the judged rows of FILE into the table")
    mode.add_argument("--digest", nargs="*", metavar="PART", help="print what to read to judge (all parts if none)")
    p.add_argument("--width", type=int, default=600, help="characters of comment and of func names for --digest")
    p.add_argument("--root", type=Path, default=ROOT, help="the checkout to work on (default: this one)")
    return p


def main(argv: list[str] | None = None) -> int:
    args = parser().parse_args(argv)
    root: Path = args.root
    if args.fill:
        rows, dropped = fill(root)
        write_table(root, rows)
        for suite in dropped:
            print(f"dropped the row of {suite}, which tests/ no longer has")
        print(summary(rows))
        return 0
    if args.digest is not None:
        print(digest(root, args.digest, args.width))
        return 0
    if args.doubtful:
        for problem in open_doubts(root, read_table(root)[0]):
            print(problem)
        return 0
    problems: list[str] = []
    if args.check:
        problems = check(root)
    elif args.apply:
        if not args.apply.is_file():
            parser().error(f"no file {args.apply}")
        problems = apply(root, args.apply.read_text(encoding="utf-8"))
    for problem in problems:
        print(problem, file=sys.stderr)
    print(summary(read_table(root)[0]))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
