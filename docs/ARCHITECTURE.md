# Nappy — Architecture

Godot 4.7, GDScript. 2D scene tree with y-sorting for the 2.5D look.

## Directory layout

```
project.godot
icon.png
docs/                     design documentation (this folder)
game/                     the new game in Rust, which nothing here reads (game/README.md)
scenes/
  main.tscn               root: takes the run off the `Sitting`, holds World + HUD
  world/city.tscn         generated city container
  player/stroller.tscn    the mother + stroller CharacterBody2D
  ui/hud.tscn             meters, clock, nerves
  ui/day_summary.tscn     between-day screen
  ui/title_screen.tscn    the screen a run opens on
  ui/pause_screen.tscn    the pause
  ui/touch_controls.tscn  the pointer scheme's overlay
src/
  main.gd                 boot: generate the city, drop the player on the doorstep, then the HUD
  simulation_builder.gd   the one place an event manager and a crowd are made: stands what moves
                          and happens in a world already built (the city's poster walls, events,
                          crowd and blackout; the building's events), handed by `main`
  run_config.gd           the run's configuration: every dev flag and the page's query, resolved
                          once at boot and never changed (see "Dev flags and release builds")
  build_info.gd           which build is running: git's answer, or what an export baked
  run_trace.gd            the sink game logic writes its account of a decision into, handed in
  drawn_frame.gd          the wait for a frame the viewport has actually drawn, for any capture (an observer's)
  game_enums.gd           shared enums (see below)
  frame_timing.gd         the sink a timed system charges its time to the frame record through; the null
                          sink here, `FrameRecord` (`src/telemetry/`) is the one that keeps the ledger
  field.gd                the arithmetic of a field: its falloff and a moving field's stretch (static)
  offscreen.gd            how far out of her view something sent at her starts (static)
  autoload/
	tuning.gd             the shared balance constants    (autoload: Tuning)
	event_bus.gd          global signals                  (autoload: EventBus)
	telemetry.gd          the run log (`Telemetry`); inert until asked; not an autoload, a node
	                      `main` parks under the `Sitting` and hands to `RunSession`
	game_save.gd          persists a run to disk and reads one back; not an autoload, a node
	                      `main` parks under the `Sitting`
	sitting.gd            what a sitting keeps across the scene reloads a run makes; not an
	                      autoload, a node `main` parks at the tree's root (see "`Sitting`")
	visit_counter.gd      anonymous GoatCounter events for how far a run gets; only listens; not an
	                      autoload, a node `main` parks under the `Sitting`
  run/                  the run's state, a domain model — one registered list of sub-states —
                        and the run flow: its screens (`run_flow.gd`) and its days (`day_director.gd`)
	run_state.gd          the run (`RunState`), as a registry of its parts; held by the `Sitting`
	run_sub_state.gd      the interface of a part: reset, photograph, give_back, to_data, restore
	run_calendar.gd       the run's calendar: day and act, a day begun and ended, the mode and checkpoint, the day's RNG
	run_state_registry.gd the one list the dawn, a lost day, the snapshot and the save walk
	run_header.gd         seed, presentation, day, nerves, ending, play time (in physics ticks)
	resistance_run_state.gd  steps, progress, sabotage, the package; given back by a lost day
	attempt_spend_state.gd   one-shots, scars, block arcs; given back by a lost day
	settled_state.gd      the calm block she settled in each day
	run_facts.gd          escape section, used alleys, fenced park: riders beside the snapshot
	hint_ledger.gd        how many times each thought-bubble hint has shown; given back by a lost day,
	                      but for a show that stays counted (the walk home's)
	day_director.gd       the one start every walk goes through, a day, an authored scene's day or
	                      a section of the escape, in its one order, and the one end; handed where
	                      each walk's world comes from and the run's calendar
	day_end.gd            what a day's end settled: its cause, its words, the calendar, the hand-over
	run_flow.gd           which screen is up, what its continue leads to, and the day being walked,
	                      announced to the readout, the HUD and the route rig
	authored_scene.gd     what the run asks of an authored scene, the flow's configuration for one
	summary_model.gd      what a summary screen says, pure; the run's standing and the tally, once
  player/
	stroller.gd           movement, input, speed state
	parent_figure.gd      the run's parent as drawn from their model, in one way of going about: the step the ground
	                      covered comes to, its picture, and where it is drawn
	carrying_figure.gd    that parent with the baby in their arms (the escape): its pictures and its run
	pushing_figure.gd     the run's parent pushing the stroller as drawn: which picture of each the ground
	                      covered comes to, where the stroller stands before the parent, and how far off
	                      their ground the two are drawn so that a foot stays where it is put down
	camera_tick_place.gd  where her camera looked from right after its own step on the tick, held
	                      once a tick by a child of hers that runs after the camera
	stroller_view_focus.gd the game's `ViewFocus`: the place her camera held on the tick
	lead_growth.gd        the part of her camera's lead that grows the longer she keeps going one way
	view_shake.gd         the small eased shake of her view an explosion near gives (full on top of
	                      it, none at its reach), which the stroller adds to its camera's follow
	baby.gd               the two meters + baby state machine
	hints/                the thought bubbles over her, one hint per watcher
	  hint_watch.gd         asks the watchers each tick, puts the winner in the bubble, owns the bubble;
	                        a higher hint replaces a lower one that is up; reports what the cloud says
	                        (the hint's id and its arrow's direction, and its coming down) on the bus
	  hint_watcher.gd       one hint's question: does it apply now, and the way it names when it does
	  thought_way.gd        the way a thought names as one value: a screen step and how she goes it (on
	                        along it or back), read from the watcher as the cloud goes up
	  hint_frame.gd         what a watcher is asked against, one tick: where she is, which way she faces
	  hint_kind.gd          the eight hints and their ids
	  hint_picture.gd       what a bubble shows: layers back to front, each a texture and its rect
	  hint_pictures.gd      which in-game picture each hint shows, taken from where the street takes it
	  hint_signs.gd         which sign a thought carries beside its picture (a question mark, sound lines,
	                        the arrow of its way's manner turned to the way's direction, or none);
	                        hint_sign.gd is the value, a region of the ui page, the direction it points
	                        and whether it is laid on the picture
	  way_to_route.gd       which way day 1's route lies from a tile off it and how far (one sweep of the
	                        city's walk field from the route's ground), the one way the wrong-way arrow points
	  shut_streets.gd       which streets are shut to her today, both sidewalks blocked or a seal's noise over
	                        it: what the wrong way's words and the turn-back thought both ask
	  way_back.gd           where she can walk back to from a barrier she is pressed against: the street
	                        she last walked that the day has not shut, the one way turn back's arrow points
	  thought_bubble.gd     the bubble over her head, fitting a picture and its sign into its paper
	                        through the scenery drawer
	  back_to_route_watcher.gd, use_zebra_watcher.gd, turn_back_watcher.gd, cross_street_watcher.gd,
	  turn_here_watcher.gd (day 1's bend),
	  seen_thing_watcher.gd (a thing to avoid on her sidewalk),
	  head_home_watcher.gd (the walk home, the first time the baby sleeps),
	  way_to_park_watcher.gd, chalk_mark_watcher.gd,
	  walk_through_hut_watcher.gd   the watchers, in the order they win in
	  seen_things.gd        what she has seen ahead and the case each thing is to her way (the one place a
	                        thing's case is decided), with seen_case.gd (the cases), her_way.gd
	                        (the sidewalk she walks for the next ten tiles, as far as the route runs
	                        on a tutorial day), far_sidewalk.gd (the street across it: lanes, room, the way
	                        across), her_place.gd (where she stands
	                        relative to a thing's street, derived once a frame) and seen_thing.gd (one sorted
	                        thing)
	  nearest_crossing.gd   whether a zebra crossing lies near a tile, shared by the two hints about one
  city/
	city_sizes.gd         the sizes a city is laid out by, the game's or the run's own: a block, a tile, the
	                      streets' widths, what a building needs, and why a choice is refused (CitySizes)
	street_lattice.gd     where every block, sidewalk and road lies, built from the city's sizes;
	                      everything that asks is handed it (StreetLattice)
	street_section.gd     the cut across one street, one per direction: its width, its road, its lanes,
	                      where each one starts (StreetSection)
	street_lane.gd        one lane of a street: its line, its band, road or sidewalk, its curb's side,
	                      and whether it is the inner sidewalk lane (StreetLane)
	shut_lanes.gd         the lanes of the road a standing body shuts to the cars: the ones whose line
	                      it covers and the one its own middle is in (ShutLanes)
	city_map.gd           tile data, queries (walkable, is_calm_zone); holds the city's street lattice
	city_generator.gd     seeded generation
	trash_kit.gd          the garbage's pictures: where each stands on its own and what it covers (TrashKit)
	garbage_sacks.gd      where a day's sacks and heaps stand along a wall, which they are, which of them stop her, and
	                      what makes way for a row put down later (GarbageSacks)
	taken_ground.gd       whether a piece of ground is free of what the day, the street and the houses have there,
	                      whether something that stops her may stand on it,
	                      and whether a picture would hide a chalk mark (TakenGround)
	chalk_marks.gd        the tiles a chalk mark may stand on, one in from each alley's mouth, read off the map,
	                      which hands them out (ChalkMarks)
	city_fixtures.gd      the city's fixtures, the street trees and the crossings' lamps: laid once from
	                      the finished map, which holds it and hands it out; the drawing, the closures, the
	                      seals, the masts' sites and the ground a row is offered ask it (CityFixtures)
	fixture.gd            one of those things: its kind, its place, its tile, its street or that it stands in a
	                      crossing, its foot, its body or none, what it hides, the way it faces and how far
	                      round it the day is refused (Fixture)
	fixture_kinds.gd      what each kind of street fixture is, one row a kind: its foot, how far behind the road
	                      it stands, its body, its pictures and its long shadow, and which kinds the game lays
	                      (FixtureKinds)
	street_side.gd        one sidewalk of one street between two crossings, in px: its tiles counted from either
	                      end and a foot laid behind its road (StreetSide)
	street_trees.gd       where the street trees stand, from the city's seed: a placer the fixtures
	                      ask once (StreetTrees)
	street_fixture_plan.gd  where every lamp and light of the streets stands, from the city's seed: the other
	                      placer (StreetFixturePlan)
	street_spots.gd       which sides have a spot for the things with a body and what each holds, asked by
	                      that plan (StreetSpots)
	fixture_sprite.gd     one street fixture drawn: its picture, lit or dark, by its foot and its long
	                      shadow, and while lit its glass and its light on the ground (FixtureSprite)
	lamp_light.gd         the glass and the light on the ground a lamp is lit with, whichever lamp it is: what a
	                      street's and a park's are each composed of (LampLight)
	lamp_shine.gd         one picture of a lit lamp the day's light does not dim: a street lamp's glass or
	                      light on the ground, or a walk light's glass and the glow round it (LampShine);
	                      a vehicle's lamps that shine are drawn with its material
	street_lamps.gd       whether the street lamps are lit and how strong their light is, from the day's
	                      light and the power, decided once for all of them (StreetLamps)
	tutorial_ground.gd    where the tutorial's two walks stand, laid before anything else of the city
	                      that lasts: each walk's junctions and park, the blocks kept plain and the
	                      marked streets; the map holds it and the generator's later placements
	                      refuse its ground
	through_roads.gd      the stretches of carriageway a car can drive into and go on from without
	                      turning round, worked out once a walk from the map as it stands
	held_streets.gd       today's held street segments and why each is held (closure, wall, door, home
	                      street, seal, and a seal that shuts by its noise), worked out once at dawn and
	                      asked by siting, the crowd and her thoughts of a shut street
	street_layout.gd      the street lattice painted onto a map's tiles; the generator lays every
	                      city's streets through it, and a test's street map does too
	city.gd               the scene: ground, buildings, props, boundary, queries (is_alley)
	city_dressing.gd      what the day director asks of the city a walk starts in (dress it for
	                      the day, the act and the light, the street trees, the kerb tint, the
	                      scenery round her, the ground's tile pictures); the city extends it, a test
	                      hands a fake
	day_streets.gd        today's streets as dawn left them: the route tree, the region wall and
	                      doors, the closures, the streets a house may burn on, the region a siting
	                      reads; the city writes it
	city_fronts.gd        the building fronts the story changes (the burnt frontage, a block
	                      shown during the day, the neighbor's window, her sealed door); the
	                      city builds it over its buildings and her door
	block_plan.gd         one block's arc, planned at generation
	block_layout.gd       one block's carves, also fixed at generation
	city_state.gd         run-scoped: how far along each arc the run has got
	building.gd           one lot, assembled from 32px facade and roof tiles
	wall_fall.gd          one wall of a house that can fall into the street before it: which, where, its color
	fall_places.gd        every such wall by its street, as the standing houses say it at dawn, and which fell that day
	fallen_wall.gd        what is left of the house where a wall fell, laid over it
	building_facade.gd    where a building's front has its wall, windows, entrance, shops and roof
	                      equipment (`BuildingFacade`), a value the building answers of itself and
	                      the city's fronts answer for the sidewalk before it
	front_grid.gd         how a front is divided into bays and floors (`FrontGrid`): the city makes one
	                      and hands it to every building, and no other reader of a front needs it
	front_places.gd       places along the houses' fronts (`FrontPlaces`), the windows a dumpster's chute can hang
	                      from and the doors people go in by: the city's fronts say them and the day's seals
	                      are handed them
	house_front.gd        one house's front put together from the kit's parts (`HouseFront`): which is laid
	                      where and in what order; the building says what its front has
	public_front.gd       what of stone one public building wears (`PublicFront`): which of the seven fronts,
	                      dealt over the city, and by its own roll its stone, reliefs and way in
	city_kit.gd           the modelled parts of a front (`CityKit`): each part's picture, ground point,
	                      bays, openings and places for a sheet or a sign
	window_rooms.gd       the rooms behind a house's windows (`WindowRooms`): the kinds, each kind's rooms by
	                      their windows, a window as the kit's lit and dark picture, and how strongly a kind
	                      keeps to its column of windows
	window_deal.gd        what each window of one house shows (`WindowDeal`), dealt from those rooms and from
	                      `CoolingMachines` by the house's own rolls: homes over each other alike, the tall
	                      windows, the cage of its ground floor, and which windows share a light
	room_moves.gd         what moves behind a window (`RoomMoves`): each kind's window, one turn of its loop and
	                      where its pictures lie on the window
	room_mover.gd         one room of a house in which something moves (`RoomMover`), dealt by `WindowDeal`
	light_turns.gd        when a room's light goes on or off by itself (`LightTurns`)
	room_runner.gd        runs what moves in view (`RoomRunner`): a node for each such window, over its front
	cooling_machines.gd   how many columns of windows have cooling machines, of which kind, and which cage a
	                      house has round them (`CoolingMachines`); no house has a machine through the wall yet
	kit_fire.gd           the fire in those parts (`KitFire`): the loop each burns with and where it lies on
	                      it
	park_kit.gd           the park bench from four sides and who sits on it (`ParkKit`): each picture's name,
	                      ground point and head
	park_things.gd        what stands and lies in a park as pictures (`ParkThings`): hedge, lamp, beds, fountains,
	                      statue, playground, trees, pond, gravel, with their ground points; `ParkThing` draws the trees, the
	                      small fountain, the statue, the beds, the lamp and the playground's pieces, nothing the rest yet
	roof_drawer.gd        what a building draws its roof units through; the city hands it in
	front_drawer.gd       what a building paints its front through; the city hands it in
	scenery_layer.gd      retained static furniture or small alternating scenery parts
	scenery_drawer.gd     what a scenery layer, the decals and a park's people lay their pictures through; the city
	                      hands it in, and an event's drawer its own to the event's scenery
	shadow_drawer.gd      what the buildings' shadows and the shade on each roof are filled through; the
	                      city hands it in
	shade_area.gd         a patch of shade on one surface: polygons that never overlap
	roof_silhouettes.gd   the shadow each kind of roof equipment casts on flat ground, traced once from
	                      its picture
	roof_shadows.gd       where the shadows of what stands on the roofs lie: on the roof, on a lower one,
	                      on the street
	scenery_ground.gd     freeable ground regions, prepared whole or across frames by mode
	scenery_region.gd     one region of the ground: each tile's picture drawn into its grid rectangle
	ground_kit.gd         the modelled ground's pictures: their names, sizes and sources, and a curb's part that takes her route's yellow
	ground_paving.gd      what lies on the ground's floors and where: curbs, lines, crossings, corners, covers, cracks, alleys, her steps, a park's paths
	ground_pieces.gd      the floor each ground source is paved with, and how it fills a rectangle: floor, edge or mark
	ground_sheet.gd       where each ground picture lies on the composed sheet
	rect_cut.gd           a rectangle cut at the lines of a repeating picture, one part a repeat it crosses
	scenery_residency.gd  camera view, preparation budget, and wider visual eviction boundary
	scenery_residence.gd  one placement's standing with the residency: resident or not, the
	                      ground it covers, and the switch; a building, the home door and
	                      every scenery sprite are each composed of one
	scenery_sprite.gd     persistent placements with independently releasable drawing commands
	street_filling_sprite.gd  one piece of what stands or lies across a closed street (`StreetFilling`), at its own
	                      feet; the pieces are one picture from wall to wall, with its long shadow
	crane_load_sprite.gd  what hangs from the crane of a closed street, or its shadow: a loop that turns only in view
	harbor_water.gd       the harbor's live water, its splash and the wet stone, on the city clock, drawn while in view
	harbor_waves.gd       the waves that water is worked out from
	scenery_water.gd      separate south-water surface: its cells drawn from the harbor's pictures
	sea_wall_splash.gd    the strips over the wall's foot that draw the water, its splash and the wet stone
	ground_tiles.gd       which ground tile a cell gets
	playground.gd         how one playground is laid out: which pieces stand on it and where, the mat, the children's places, at the swings and in the sand, and where
	                      a way in may lead (`Playground`)
	park_furniture.gd     what stands in one park and where: its playground's pieces, its middle, its open lawn, benches, lamps, trash cans,
	                      flower beds and trees (`ParkFurniture`)
	park_seat.gd          the ground a park's bench takes, by the way it faces
	park_thing.gd         one thing of a park, drawn, with the body of what is solid and a lamp's light (`ParkThing`)
	park_bin.gd           a park's trash can: which of the streets' pictures it is, and the ground it takes
	fountain_water.gd     the moving water over a park's fountain, run only near the view (`FountainWater`)
	park_layout.gd        how one park is laid out: ways in, open place, what is asked for its middle, paths, the playground beside
	                      one, and where a bench, a bed or a lamp may stand
	park_paths.gd         a park's paths as they are drawn: the round place, the ways and their curves
	park_trees.gd         where a forest's, a square's and a court's trees stand, from the city's seed
	tile.gd               TileType enum + per-tile metadata
	city_edge.gd          where the main road leaves the map: the tunnel and the bridge in six pieces, with their lamps
	quay_rail.gd          the guard rail along the southern bulkhead, one run each side of the bridge
	quay_lantern.gd       one lantern on the southern bulkhead, in the rail's line, lit with the street lamps
	city_exit.gd          the two ways out of the city, the tunnel or the bridge, as a value (data:
	                      the texts, the day's spec and the finale key on it)
	prop.gd               small scenery, feet-anchored so it y-sorts against the player
	park_people.gd        where a park's people are, who they are and the way they face, from the
	                      city seed, clear of what the park stands; a pure placement a suite
	                      asks of a map
	park_figure.gd        one of a park's people: a silent figure registered with the scenery
	                      residency, drawn anew when its clock says so and the drawn view shows
	                      it; it steps away only when a cordon walks it out
	park_person_look.gd   how one of them is drawn: the pictures of who they are and where each
	                      lies, at rest, at play and, a child, on foot
	park_swing.gd         the child on a playground's swing, who pushes it and the seat they move, as pictures
	                      and as moments, and the empty seat swinging out (`ParkSwing`); pure
	park_person_clock.gd  when one of them blinks, breathes, turns the head or changes how they
	                      sit, stand or play; pure, told the time and nothing else
	tree_pictures.gd      the pictures a tree is drawn as and the ground its trunk takes; the
	                      props draw with it and the street trees' placer keeps it clear
	traffic_signals.gd    which arm of a signalled junction is let through, and when
	crossing_light.gd     a light on a post at a main-road crossing: its picture, its shadow, redrawn when its lamp changes
	traffic_light.gd      one signal head on a junction corner, facing the arm it controls
	walk_light.gd         a light for people on foot, green while the walk over the main road is open; its lit
	                      lamp glows
	traffic_light_drawer.gd  what a light at a main-road crossing draws itself through; the city hands it in
  routes/
	street_network.gd     the lattice as a graph: junctions, streets, distinct-route counts;
	                      an instance per city map, read through the map it is handed
	route_cells.gd        the cells a route is searched in, the bands of the street lattice: which cell a
	                      tile is in, and a cell as tiles; the map makes them and hands them out
	reachability_grid.gd  the tile graph contracted into those cells; is there a walkable path
	reachability_flood.gd one flood of that grid taken a few keys at a time, so a flood owed to a
	                      question is made ahead of it in a frame's spare time
	road_closure.gd       one street shut for one day, and what shut it
	closure_planner.gd    picks the day's closures; enforces the two-routes invariant
	fire_streets.gd       the streets a house may burn on today and the ones kept open for its engine,
	                      picked before anything shuts a street
	closure_draw.gd       how many streets a day closes and the kinds that close them, from marble bags
	narrow_target_pool.gd the tiles a narrow task's contact may stand on, which the closures keep
	                      one of reachable and the director draws from
	road_dug_up.gd        where the road of a street closed for roadworks is dug up, in nobody's way, and the tiles
	                      it takes (RoadDugUp)
    closure_marker.gd     one piece of wreckage or panel of a shut park's fence
	route_source.gd       the walk placement is stated against, as the questions it asks of it —
	                      a day's route tree and the escape's two chains both answer them
	route_tree.gd         the day's corridor: one branch per calm area, grown on the grid
	archway_tint_end.gd   where a street's yellow stops at a courtyard's archway, a trial the route
	                      tree's tint question asks
	calm_edge.gd          the edge of one calm area, laid once by the map (`CityMap.calm_edge()`): the
	                      ground outside that touches it, its ways in, and where a route that comes
	                      to a junction ends
	tutorial_walks.gd     the run's two tutorial routes, each built once with its own lessons
	tutorial_route.gd     one walk's tutorial route (day 1's, or day 2's), read off the ground the
	                      generator laid: its lesson streets, the streets it leaves open, the side
	                      streets and alley mouths off it, the ground it keeps, the cell where it
	                      touches the park and the places day 2's milestones count (`place_at()`)
	corridor.gd           the tree translated to a tile question: inside, rim, away, how deep;
	                      and the view a whole street is in: on the route, route-adjacent, off it
	seal_planner.gd       seals every street off the day's route tree (a share of them from the
	                      gatehouse day), and every street off the escape's two chains
	street_spread.gd      where the bodies across a street stand: a hard seal's by their reach, a wall's and a door's one on each of the street's bands
	region_plan.gd        one day's wall and doors, and the bodies and gates they stand as; read and built through methods
	gate_state.gd         one checkpoint gate's ground point and boom, shared by the crowd and the gate's instance
	region_planner.gd     partitions the lattice into regions; turns the day's tree into a wall with doors, and stands the checkpoint structure and gate state at every door
  crowd/
	crowd.gd              owns the day's agents and the `crowd` atlas page, held for its own life
	                      rather than released between days; spaces out the traffic and meets
	                      her once a physics tick, then steps every agent; tells each car through
	                      its lane what it found (a box or a gate to hold at, somebody near its
	                      road); reports a bump, a strike and a horn on the bus it is handed with
	                      her; hands the world its agents as one set of things that charge her
	crowd_sources.gd      the crowd as one set of things that charge her (`CrowdSources`): the
	                      sweep that skips a body out of earshot, and the widest jolt it skips by
	crowd_excitement.gd   a crowd body as a thing that charges her (`CrowdExcitement`): its field,
	                      the jolt a contact or a horn leaves, its clock, its reach, a car's strike box
	lane_mover.gd         the lane movement a walker and a car share — lane state, look-ahead,
	                      held step, placement and recycling — stepped on the crowd's physics tick
	                      (`step()`: its step proposed, given way to the event figures through
	                      the map's separation pass, held out of a tile it may not stand on, then
	                      committed) and drawn interpolated between ticks, asking its kind's
	                      strategy what differs
	crowd_agent.gd        one walker or one car in the crowd, on the lane mover: its excitement (a
	                      composed `CrowdExcitement`), its rim and caret and the redraw gate; drawn
	                      by its look from the baked `crowd` page
	agent_look.gd         how a crowd member is drawn and what its redraw key reads
	walker_look.gd        a walker's picture: its sector, and the frame of its walk or of its standing
	walker_figure.gd      one of the city's ordinary people as drawn: five views, the walk of 32
	                      frames each keeps, the ground a cycle covers, standing (the crowd's
	                      walkers and the people leaving a closed park)
	car_look.gd           a car's picture: five views in three layers, its bob over wheels that roll,
	                      and the one car in ten dressed as a taxi
	crowd_view.gd         what the crowd is handed of the screen: the drawn box and the camera's
	                      square, and the out-of-view rule built on them (`ScreenCrowdView` answers)
	crowd_focus.gd        where the crowd's simulated patch stands, asked once a tick (`StrollerFocus`
	                      answers with her position)
	stroller_focus.gd     the game's `CrowdFocus`: the patch stands where she does
	camera_focus.gd       the `CrowdFocus` of the opening shot: the patch stands where the shot's
	                      camera looks, until she is handed to the crowd
	crowd_timing.gd       the sink the crowd charges its time and draws to; the null sink here,
	                      `FrameRecordTiming` feeds the record
	lane_strategy.gd      the questions the mover asks its kind, with the neutral answers
	walker_strategy.gd    a walker's rules: footways, sidesteps, corners, a precinct's end, checkpoint huts
	car_strategy.gd       a car's rules: give-way, planned turns, the spine's tunnel and bridge
	wait_at_the_curb.gd   what one walker does at the curb of a road he comes to (`WaitAtTheCurb`): walks on, waits for
	                      green, or lets a car by
	curb_ground.gd        where the curbs, the sidewalks and their lines lie, for who walks up the screen or across it
	curb_places.gd        those curbs (`CurbPlaces`): whether the light there is red, and who stands at which place
	walk_over.gd          one walker's way over a road (`WalkOver`), which both sides below reckon with
	car_over_a_line.gd    where a car's way goes over the line he walks on, and how far it has to go still
	gap_in_the_traffic.gd whether he may step onto the road now (`GapInTheTraffic`)
	people_on_the_road.gd who of the crowd is on a road, and what that asks of a car (`PeopleOnTheRoad`)
	crowd_lanes.gd        the lane geometry of the street grid
	crowd_field.gd        the box around the player the crowd is simulated in
	streets_coming_in.gd  the walkers the streets the box comes to are owed while the opening shot
	                      carries it faster than anybody walks
	lane_run.gd           one lane of one street and the way it is gone along
	lane_plan.gd          for how many ticks nothing has to be decided for one body, and its pace until then (`LanePlan`)
	lane_places.gd        where along each lane one kind of the crowd may be put down today, worked out once by
	                      the mover's own rules (`LanePlaces`): a place is drawn from it, not rolled for
	camera_way.gd         a camera's own way across the city, known before it sets out, as the crowd asks of it
	pan_timetable.gd      when and where each car of such a way is put down, laid out for the whole way before
	                      it begins (`PanTimetable`)
	crowd_pockets.gd      the carriageway today's seals shut in, so no car is placed with nowhere to go
	clear_ground.gd       the tiles nothing today stops a crowd body on, kept until the day's record moves,
	                      so a look-ahead asks one lookup before it asks its kind about each tile
	car_turn.gd           the arc a car follows out of one lane and into another
	long_turn.gd          how a vehicle longer than a road is wide goes round a corner, on the whole junction
	car_strike.gd         the box in front of a driving car that kills, from its centre forward
	                      at the curb (`LaneBerth`): it steers there and back only while it drives
	traffic_index.gd      where the cars are, lane by lane, so a turn can check for room
	car_entry_hold.gd     whether new cars are held: a held car is parked, not re-entered
	held_ground.gd        the ground one hold covers: an area and what is within a drive of it by road
	car_free_start.gd     day 1's car-free start: holds the cars, sends one at a time by the delivery van's crossing, lets them in past it
	cars_coming_by.gd     where a car is put down, out of her sight, to come to one crosswalk
  events/
	data/                 what a row is written in: the catalogue, the row, the draft, the declared density
	                      table and the settings of a row's parts
	  event_def.gd          authored event data
	  event_draft.gd        the one way a row is written: one statement per setting and part, then build()
	  event_scenery_parts.gd registered bounds and atlas names for the source-art spans of the street musician's and the poster crew's moving parts
	  event_catalogue.gd    every event, defined in code
	  tutorial_lessons.gd   the lessons of each tutorial walk as data: the lesson numbers, the street and
	                        sidewalk each row stands on, where its offers start and the mouth of the
	                        route a seal picture is named for
	  placement_view.gd     the three views on the city's events: on the route, route-adjacent, off it
	  placement_ground.gd   the four kinds of ground a unit is: a street, a junction box, an alley, a
	                        park or a square, and which tile types each holds for a row to stand on
	  sidewalk_stance.gd    where a body stands across a sidewalk of any width and what it leaves free
	                        on either side: the one function the stance, the role and the row's check ask
	  vehicle_door.gd       the door somebody gets out of a vehicle through: which, which picture of it
	                        shows, when he is outside, where he stands and when it is shut again; the
	                        vehicles' installs ask it, and the game not yet
	  vehicle_kit.gd        the vehicles at real size, one row each: its pictures, the page they are on,
	                        where its doors and the person inside lie on it, and how a modelled
	                        vehicle's pictures are named; the vehicles' installs read it
	  sidewalk_filling.gd   what fills a sidewalk from the houses to the curb, one row a thing: how long it
	                        is along its street and its picture on each of the four sidewalks
	  car_crash.gd          the car crash on each kind of street: its pictures, what it is solid on, where the
	                        drivers and those looking on stand, and which picture of each shows when
	  street_filling.gd     what stands or lies across a whole closed street, one row a thing: its picture
	                        on both kinds of street, the pieces it stands in, where the street's middle is on it
	                        and its ground
	  crane_load.gd         the tank on the crane's hook and what it shades of the street: two loops of pictures
	  barrier_kit.gd        what the police and the army put across a street: the pieces of a roadblock, a
	                        checkpoint's booth and its boom, and whose roadblocks stand on a day
	  place_person.gd       somebody who stays at one place and moves there: their pictures, and which of
	                        them shows when, by the place's own clock
	  site_crew.gd          the two who may work at a dug-up sidewalk
	  sidewalk_people.gd    the guests and the waiter at the restaurant's tables and the market stall's seller
	  street_loop.gd        what shuts a street from house to house, moving or still, one row a thing: how
	                        long its ground is and the parts it is drawn in on each of the four kinds of street,
	                        what stands still a picture each, or a piece of one a trestle, and what moves a loop of them
	  placement_density.gd  the declared table: the events a bag holds for every hundred draw
	                        locations, by view, kind of ground and act, and the moments an act owes her
	  parts/                the settings a row holds as values (private fields, a factory, refinements
	                        that each return a new value):
	    notice_spec.gd        how a row that waits notices her: its radius, a quiet wait, a run distance
	    pursuit_spec.gd       how a pursuer comes after her: its speed, how its chase begins, its warning
	    hunt_spec.gd          how a row hunts her once heated: a vehicle letting men out, or a man pursuing
	    charger_timing.gd     how a run plays every charger's warning and notice radius (`--chargers`)
	    day_switch.gd         how a row is sited and noticed from the day after its first appearance
	    on_her_way.gd         where her walk sites a row the day leaves unsited at dawn
	    sent_ahead.gd         how the director sends a row ahead of her: at once or warned first
	    aftermath.gd          the rows one brings after it: its scar, what it leaves, what it calls in
	    vehicle_spec.gd       a car that drives: solid in every state, lethal only in front of it
	    take_spec.gd          how a man a van lets out takes a passer-by: how far he looks, how fast he runs, his contact, when he gives up
	    passer_by.gd          a passer-by the crowd gave up to the man who took them: where they stood and their coat
	    lethal_spec.gd        whether contact ends her day and the reach it is measured from
	    hold_spec.gd          whether a row holds her when she comes to it: its seconds, its reach, whether it holds again
	    warning_spec.gd       what a row does before it acts: its telegraph, whether it holds still, whether its coming is announced, whether it is warned first, whether it begins when she sees the thing
	    thought_spec.gd       which thought about a thing she has seen a row may raise: a thing to avoid, with crossing the street an answer to it or not, or none; every row declares one
	    route_spec.gd         how a row travels: whether it moves, how fast, how its route is built and how long, whether it paces a beat, whether it parks where it arrives
	    flock_spec.gd         how many creatures a row is and how far they spread
	    look_spec.gd          how a row is drawn: its picture, its warning picture, its shadow, its lead, the pelican, its guards' sides
	model/                the day's plans and everything that builds them: the scheduler, the draws,
	                      the locations, the grounds, the street rules, the plan and the save of a live event
	  event_scheduler.gd    the dawn as an ordered list of phases over the dawn's context, the escape
	                        city's as well; a row's role, the walk's ground and the view bags
	  dawn_context.gd       one dawn in one object: what the day's planner hands it and what the dawn
	                        builds once, the corridor, the day's events, locations, ground and rules;
	                        handed to every phase, and what a phase asks it to record or judge: a fixed
	                        part's location, a body off the routes
	  roadblock_pieces.gd   which pieces a roadblock's body is laid out of, and where
	  event_plan.gd         one placed event's row, position, role and path: what the manager needs to
	                        spawn one instance; told when its live event enters and leaves the world
	  event_save.gd         what a live event was in the middle of when it left the world: its age,
	                        distance, notice and each behaviour's state, one value its plan carries
	  where_it_stands.gd    where a plan's live event stands now (`WhereItStands`): there or not, where,
	                        facing which way, over or not; the plan asks it without naming the event
	  plan_builder.gd       builds one event's plan at a tile: a row's facing, its route along
	                        the street, room among placed plans, where its body stands; handed the map
	                        and what it asks (what stops a row, where a body stands, the room)
	  drawn_boxes.gd        what the placement asks about the pictures on the screen (`DrawnBoxes`): the box a
	                        standing vehicle's picture covers, the boxes of the people who stand and, asked
	                        first, one box they all lie in, answered by the simulation's placement_pictures.gd,
	                        which the builder is handed
	  row_ground.gd         which tiles a row may stand on today and how many times over each is
	                        offered: one object a walk, made at dawn and handed to every placement
	                        that asks, then to the walk; handed the map, the corridor, the
	                        home-street rule, the weights and which wall is one by cost, and answers the
	                        weights it was made with
	  day_events.gd         the day's planned rows read through one object: what each spoils, a
	                        pursuit; kept in step as the plan is built, never saved
	  calm_areas.gd         the day's calm areas as dawn sees them: their ground, which she used
	                        this act, the one that does not count today
	  walk_events.gd        the walk's plans read through one object once it has started: the plans
	                        in the order they stream, everything but one, what stands in an area, the
	                        doors, the calm areas, the reach, the day's locations, its ground and its
	                        units' draw
	  day_reach.gd          where she can get to from home: the ground the walk's plan shuts and the
	                        flood over it, made as the walk starts and told what each unit draws, and
	                        flooded ahead of the question where the day's task will ask it; a
	                        shortest walk from home to a tile, kept ahead where the day's task will
	                        confirm one; and the walk her paths take within a
	                        circle, the measure of close by
	  way_confirmation.gd   whether she can be sent to a place, by where it stands: inside the ground
	                        drawn round her as it is, beyond it once the units along a way from home
	                        have drawn and a way stands that no undrawn unit lies near; the points
	                        a pass draws round, which the work ahead draws out before the touch
	  plan_boxes.gd         the box round what each placed plan measures a distance from, its field's
	                        reach and whether it is placed, kept by the plan's version: what a
	                        candidate's room is weighed among the plans near it by
	  rect_buckets.gd       which of a fixed list of rects (the route's junction boxes, its walked
	                        sidewalks) a box can meet, by the grid cells they overlap: what a rule reads
	                        a plan's reach against at the walk's start without asking every rect
	  walk_ground.gd        the walk kept open past everything standing on it: each street a
	                        sidewalk, the walk joined — the rule a spec keeping its walk open asks
	  body_stance.gd        how a body built at a point stands on its street, derived once and handed
	                        round: where, which way it lies, the side a vehicle shows, and its
	                        pieces laid out there, the one layout the walk, the record, the live body
	                        and its look and the rig ask
	  standing_piece.gd     one solid piece of a body where it stands: its middle, shape and axis
	  shut_ground.gd        the ground a planned body shuts, asked how far a point or a tile is from it: a
	                        vehicle's rectangle, everything else's disc; every rule of the dawn asks it
	  day_locations.gd      every street's locations for one day, and the ground beyond them (alleys, open
	                        lots, junction boxes), laid out at dawn and handed round: each one's view,
	                        what a fixed part holds, what is taken or drawn,
	                        and the open section of a view nearest along her paths; for a walk with no
	                        corridor, the streets the walk names and nothing beyond them
	  street_locations.gd   one street's locations: three sections along it, two sidewalk locations
	                        in each, a section taken whole by an event that spans the street
	  location.gd           one location: its street, section, tiles, view, what stands on it and the
	                        beat her walk stood there, the whole it is part of and the run a route
	                        starting in it may lie on
	  placement_unit.gd     one unit of the day's locations, drawn in one go: a street, a junction box,
	                        an alley, a park or a square (its kind of ground); its name, its rank and
	                        its stream for the day, its view, the most permissive of its locations',
	                        and the beats her walk stands on its locations
	  unit_room.gd          what is left of a unit for its draw to speak for: a street's whole
	                        sections and half-filled ones, what share of a street (a section, a
	                        location) a marble may still take
	  day_units.gd          the day's units grouped from its locations, and which touch which: a shared
	                        junction box, or a shared alley, park or square
	  unit_bags.gd          the bag a unit draws from, answered by the walk: on a day, the fresh bag of
	                        the fill `UnitFills` answers for the unit's view and kind of ground
	  unit_draw.gd          the day's units drawn one at a time as she comes near them, each after
	                        every touching unit of lower rank, from the bag the walk's bags answer
	                        for it (`UnitBags`: on a day, one fresh bag of the fill `UnitFills`
	                        answers for its view and kind of ground), judged among the dawn's plans,
	                        the touching units' draws and the beats her walk laid in the unit or a
	                        touching one; a walk drawn whole is drawn at dawn in its units' order,
	                        each among everything before it; a unit's draw may be worked out ahead
	                        of its turn and kept, and is used only where the unit would read exactly
	                        what the draw read, which a count of the writes to what it reads tells
	                        cheaply (the list is read in full only where the count moved)
	  whole_walk_bag.gd     one bag every unit of a walk draws from, a refused marble left in it for the
	                        next unit: the escape's
	  unit_fills.gd         the day's bag fills, one for each view and kind of ground: the declared
	                        table's events per hundred as row marbles, the rows among themselves by
	                        weight (their own, on the ground, for their role in the view), empty for
	                        the rest; each worked out the first time a unit of it draws, kept for the
	                        day; and each unit's fresh bag of its fill
	  roadblock_phase.gd    day 13's roadblock phase at dawn: route-adjacent sections drawn with a bias
	                        toward the farthest from those placed, until every route tile has one close by
	  mark_reach.gd         how far round where she read a mark its task is looked for, in blocks and
	                        streets of the city's lattice: the circle, and day 13's wider rings
	  scripted_phase.gd     the dawn phase of a scripted row: one open location drawn, weighted by
	                        the row's role, offered the row and assigned what it took
	  view_bag.gd           a bag of marbles drawn without putting back: a unit's, of its view's and
	                        ground's fill, or a whole walk's; every row possible there as often as its
	                        weight, and the empty event, only what the unit accepts
	  marble_draw.gd        one unit's draw: begins the job below and finishes and records it
	  marble_draw_job.gd    one unit's draw under way, that can stop after any question to the judge:
	                        a marble drawn before it is placed, the unit's rows laid out again
	                        largest first as each is added, what the room left or the layout cannot
	                        hold left out, at most one of a row in the unit
	                        (the designer's proposal, not asked for); writes nothing until recorded
	  stepped_work.gd       work a caller takes a step of, asks whether it is over, and finishes:
	                        the base of a unit's draw and of an offer
	  location_offer.gd     an offer of a row at a location, answered already, or taking steps: the
	                        day's own builds a tile's candidate once, in order, and asks it of the
	                        rules a rule a step
	  location_ground.gd    what the dawn draw and her walk's siting ask of the day: a row's event at a
	                        location if valid among the plans it is handed (on a tile of the draw's
	                        choosing or a tile the siting brings), the location's own weight; the
	                        day's own is `RuledLocationGround`
	  ruled_location_ground.gd the day's own ground as a location is asked: a row's event where it
	                        fits and the day's rules leave it valid among the plans it is handed, the
	                        location's weight; handed the walk's ground and the bodies the day stands,
	                        and its two settings: the first allowed tile or the roomiest, and a route
	                        kept on its location's run
	  location_fit.gd       a location's own ground for a row: the tiles it takes that are the row's
	                        ground on the day, and the candidate built on one
	  street_rule.gd        one of the day's placement rules, as the invalidation: whether a candidate
	                        may stand, given what the walk placed and what stands round it, answered
	                        whole or, for a rule of many questions, as an ask taken in steps
	  rule_ask.gd           one rule's answer for one candidate under way, that can stop after a piece
	                        of the rule's work: the line rule's, a route piece a step
	  room_ask.gd           the day's rules asked of one candidate under way, a rule's answer a step:
	                        the room it has, or that a rule refused it and whether only the ground did
	  street_rules/         one file per rule: the unused calm, a door's clear ground, her line from a
	                        route's junction box onto the sidewalks she walks (over route_line_ground.gd,
	                        the ground both line rules ask), the way across the street kept at each
	                        junction box she crosses, her walked sidewalk, a
	                        pacing beat's opening, a route's ground off the streets kept free of
	                        bodies and of cost, the ground the seals and the region wall's bodies take
	                        kept free of rows, nobody standing where a parked vehicle is drawn over him,
	                        a lamp's foot kept clear of standing bodies, what
	                        lies ahead of a row on its own ground and in nobody's place, her
	                        way past a park's benches and a place no tree of it hides, the
	                        road of a street kept open for the fire's engine, one
	                        sidewalk of a street of her routes kept open
	                        past its bodies, and the escape's one notice at a time and its walk kept
	                        open
	  street_invalidation.gd the rules a walk composes from its spec, asked of a candidate: no room
	                        where one refuses, else the room round it, whole or as an ask in steps
	  roadblock_ground.gd   what the roadblock phase asks of the day: route tiles, a section's roadblock
	                        if valid, the route tiles one is close by, standing one; the day's own is
	                        `RuledRoadblockGround`
	  dawn_phases/          the dawn's phases, one class each with run(context), handed the dawn's
	                        context: the ambient rows, the scars, the masts, the wall's bodies, the calm
	                        area kept clean, the roadblocks, the scripted rows, the one-shots, the park
	                        spoilers, the moments, the dawn draw (prepared, each unit drawn as she
	                        walks), the run lesson, the roadblock count; and the roadblock phase's
	                        ruled ground
	  mast_sites.gd          where the loudspeaker masts stand, by farthest-point sampling over
	                         junction corners, squares and the main road; a pure function of the map
	simulation/           the live event and what runs it: the manager, the spawner, streaming, the
	                      director, the warnings, the behaviours and the looks
	  way_on.gd             the next leg of a sent row's route, worked out as it goes: a car from
	                        junction box to junction box by the walk's through roads, a walker
	                        straight on; made once a walk and handed to the director
	  way_in.gd             the way a figure takes to a door it goes in at and what the door is: the
	                        ground in front of it, a way to it asked again where ground shuts, the
	                        step into the doorway; handed to the figure by `EventInstance.go_in_at()`
	  door_holds.gd         today's checkpoint huts as the crowd holds them, asked for through the
	                        provider the builder hands in, for a figure that queues as a walker does
	  nearby_plans.gd       the placed plans a run of questions about routes in one stretch of ground
	                        has to ask of, chosen once for the stretch (the director's convoy sweep)
	  junction_boxes.gd     where the junction boxes lie along a street: the lattice's arithmetic,
	                        asked by the director's convoy and by the way a sent car goes on
	  event_footprints.gd   where a row's pictures and body stand, off the pictures themselves: the
	                        box it draws, all it can put on the screen, its solid footprint and its
	                        spine, the roadblock guard's post, a warning's picture
	  placement_pictures.gd the boxes of the pictures the day's placement asks about (`DrawnBoxes`): a
	                        standing vehicle's, a person's, a filled sidewalk's people's
	  event_scenery.gd      the street musician's and the poster crew's still spans, their moving parts laid between
	  event_instance.gd     runtime node: position, its phase (one `_transition()`), telegraph,
	                         its field (`field_at()`), and the behaviours it is composed of, stepped
	                         in order on its manager's physics tick (`step()`: proposed, checked, then
	                         committed, a car's by its own checks); drawn by its look,
	                         which each drawn frame redraws it if its picture changed, interpolated
	                         between ticks; its excitement is a composed `EventExcitement` and
	                         its body a composed `EventBody`
	  event_body.gd         what a live event is on the ground (`EventBody`): its collision body,
	                         the tiles it is recorded on, a boom's body following its arm; handed
	                         its row, how it stands on its street (`BodyStance`), where she is and
	                         its gate's boom state, asked by its event and told what happens to it
	  event_surroundings.gd what every live event of a world is set up in (`EventSurroundings`): its
	                         map and navigator, where she is, the world it is drawn in, the building
	                         fronts round it, its drawer,
	                         the drawn view its looks are gated by, its timing sink, its trace, its
	                         atlas, the car's lights and where a protest points; built once where the
	                         world is (`SimulationBuilder`), handed to the manager as it is made and
	                         to every live event's one `EventInstance.setup()` call, which takes the
	                         shared boom state last
	  event_excitement.gd   an event as a thing that charges her (`EventExcitement`): its field's
	                         present rate cached on its age, the walls it does not pass, its live
	                         course and rate for the projection, whether that course is lethal
	  where_she_is.gd       where she is this tick (`WhereSheIs`): her place, her pram's, the
	                         camera's view, whether she runs, whether the baby is awake, whether a
	                         door holds her; told once a tick by the manager, handed to every live
	                         event, which hands it on to its behaviours and its excitement
	  passers_by.gd         who in the crowd a man may take (`PassersBy`): the nearest walker to a place within
	                         a reach and wholly inside her view, the walker he is already after wherever it
	                         walks, and the taking of one; answers nobody until the composition root hands it
	                         the crowd's answers
	  event_sources.gd      a day's live events as one set of things that charge her
	                         (`EventSources`): the door's toll alone inside a held door, a region
	                         boundary's structures as their strongest
	  views/                how an event looks, asked of the event and, in the family looks,
	                         still partly read off its public state: `EventPictures` names
	                         every picture (each a region of the baked `events` page, the men drawn
	                         from a model on the `men` page beside it and the dogs on `dogs`) and the
	                         tables that pick one, and a thought's picture as a `ThoughtPicture`
	                         (`views/thought_picture.gd`: region names, each with the rect it is
	                         laid in on one canvas at the size its maker hands it, overlaid or side by side),
	                         and a vehicle rendered from a model as a `ModelledVehicle`
	                         (`views/modelled_vehicle.gd`: its body, rolling wheels, lamps and long shadow for each of
	                         eight ways and the numbers that stand them), which the vehicles' look, the
	                         badge and the measurements all ask, and the lamps a vehicle flashes on a call as
	                         `VehicleLamps` (`views/vehicle_lamps.gd`: which shine at a moment of its own clock and
	                         how brightly), which the vehicles' look asks, as it asks what the ice cream seller or
	                         a repair crew's worker does now of a `VanCrewClock` (`views/van_crew_clock.gd`), told the time
	                         and never where she is;
	                         `EventLooks.for_row()` gives each row the look
	                         that draws its family (a figure, a vehicle, a pursuer, a spread, a
	                         rank, what fills a sidewalk, the car crash, what shuts a street and never stands still, the roadblock, a fire, a blow of steam, the rat in the basement, the checkpoint kit, the flock), handed
	                         its event, its look part, its body part and its drawer as it is made, which holds the
	                         redraw gate, the caret and the slices a long picture is drawn in;
	                         the passer-by a man holds is drawn beside him by `HeldPasserByLook`,
	                         which a pursuer's look builds from the event and the drawer it is handed;
	                         the pieces of a building's fire are `BuildingFire`'s
	                         (`views/building_fire.gd`), made by the fire's look from the front the
	                         event stands before (`EventInstance.facade_behind()`);
	                         when the old man who shouts rants and when he mutters is `Rant`'s (`views/rant.gd`),
	                         told the ground he covered and where his noise's beat is;
	                         every picture a look draws goes through one `EventDrawer`
	                         (`views/event_drawer.gd`), which the manager builds over its atlas
	                         and its world hands every instance in its surroundings
	                         (`EventSurroundings.drawer()`) as `setup()` hands it to the look
	  behaviours/           what an event does, one rule and its state each, composed per row
	                         by `EventBehaviours.compose()` from the row's data: a pursuit, a
	                         line run, a route, a flock, a hold, a stop, a departure, a car's
	                         driving, a barrier's posts, a man's grab of a passer-by (`EventGrab`), ...; each saves and restores
	                         its own state, which a streamed-out plan carries; each is handed what
	                         never changes as it is composed and asks its event what changes through
	                         the event's narrow view of itself (`EventInstance.Figure`); none holds
	                         its event
	  charge_record.gd      a charger's warning, charge and the one way it ended, as counted
	  warning.gd            the one warning clock: started, held, called off or run out, read against
	                        its owner's clock — an event's notice, a door crossing, a badge up alone
	  checkpoint_controller.gd  the district doors as she meets them: a hold and its release, a walk
	                        under a raised boom, the crossing's warning and the guard it sets on her;
	                        what a door does to her it says as an intent the manager carries out
	  event_manager.gd      a day's events as the rest of the game sees them: made over what its
	                         events are set up in (`EventSurroundings`), then handed the run,
	                         today's streets, the poster walls and the player; starts every walk
	                         the one way, `start_day(spec)`, a day, the escape's city or its
	                         building; holds one reference on the `events`
	                         atlas page; steps the live instances once a physics tick in a fixed
	                         order (tells them where she is, steps them, then the catches and hard
	                         fails); hands the world its events as one set of things that charge
	                         her (`sources`); hands its work to the parts below,
	                         all working over one `EventWorld` (event_world.gd)
	  day_planner.gd        what a walk places before she sets off, chosen by its spec: a day's
	                         holds, seals, rows and doors, against the day's streets the manager is
	                         handed (`DayStreets`), the rows planned on the dawn's context it makes;
	                         the escape city's seals and rows on its chains; the building's own
	                         placements
	  event_streaming.gd    the day's plan and the live instance each plan streams in as, kept in its
	                         own table with the clock of a plan that comes again, carrying its state
	                         out and back; the repeats, the masts, a finished plan spent
	  plans_within_reach.gd the walk's plans the streaming asks each tick: those live or near enough
	                        to come in, picked again as she walks and as it is told one moved or came in
	  event_spawner.gd      every instance made, with its scar, its body and the bang outside;
	                         what a row leaves where it goes off; the rows summoned on sight; the pelican bag,
	                         and the pelican's first landing on her
	  warning_board.gd      the screen-edge badges up for something not in the world yet, and the
	                         mark over her head
	  set_off_watch.gd      the places that set a row off, the masked man's on the escape's stairs and
	                         the escape city's explosions: its warning put up as she reaches its
	                         place or steps onto the ground that sends it, and it brought in there
	                         after it, out of her sight
	  shot_events.gd        the day's events where the opening shot's camera is and she is not: figures
	                        for show, of plans it only reads
	  events_ahead.gd       what the director puts in front of her while she walks: sited on her
	                         way, owed ahead, the men a vehicle lets out, the poster tear's pursuer,
	                         a task's mast placed after dawn and day 13's roadblock put across a
	                         route-adjacent section in place of what it held, the fire lit at dusk,
	                         and the day's units drawn as she comes near them
	  siting_maker.gd       makes a day's siting from the walk's rules and locations; what the events
	                         ahead are handed, so a test hands in one that answers a stand-in
	  walk_siting.gd        lays the rows her walk places: the free locations on her way, a unit's
	                         that has not drawn first, the first the day's rules take; a row a mark
	                         rigs straight ahead of her on her branch, just out of her view
	  sited_ground.gd       the tiles a row her walk lays may stand on: a crew's fronts, a mast's
	                         sites
	  event_director.gd     sites what the day planned and did not place, from her own walk:
	                         the moments that cross her line, and day 3's fire
	  pending_warning.gd    a screen-edge warning up before its thing exists, for at most a
	                         second: where its badge points, moving with her (along its line
	                         only, for a thing that keeps one), and where the thing is
	                         then placed just out of sight on its own ground
	  event_reports.gd      what a day's events say happened, one teller a signal, on the bus the
	                         manager is handed (`EventManager.use_bus()`); one for the world's life
	                         (`EventWorld.reports()`), shared by every part, each live event and its
	                         charge's record; with no bus handed in, it tells nobody
  day/
	day_spec.gd           what one day is: its number, its words, its clock, its goal, who is on
	                      its streets, what stands on them and how it is placed, and what losing
	                      or winning it costs — the fourteen days and the escape's two sections,
	                      days 15 and 16, are each one of these
	day_controller.gd     the clock, the two phases, the four ways a day ends, handed the day's
	                      spec: her front door, the building's service exit or the city's two
	                      ways out is its goal; ticked by `main` on the walk's physics tick; tells
	                      `EventBus` when she steps onto the road, onto calm ground or into a place
	                      of the day's tutorial route
	escape_walk_in.gd     the escape's last steps: once the city section is won at the threshold of
	                      the tunnel or the bridge, leads her on by herself into the tunnel's
	                      opening or across the deck and says when she is in; `main` freezes the
	                      world for it and raises the ending after
	door_step_out.gd      the game walking her out of her door at a day's start: she waits inside, comes out
	                      with her view at rest where play begins, turns on days 1 and 2 to the
	                      route's way, and is given back; a rig's day 1 or 2 starts it before the door
	loss_cause.gd         what ended a hard-fail or crying day: pure rules over plain values, no
	                      nodes and no globals; `DayDirector` reads the world and hands them in
	loss_hold.gd          the beat a lost day holds before its summary: the world stops on a flash,
	                      goes grey, holds a still moment, and a camera of its own closes in on
	                      her and the one thing that caused the loss; nothing skips it; `main` runs
	                      it between the save and the outcome screen
	loss_flash.gd         the one white flash that opens the beat, over the HUD
	loss_drain.gd         the grey and the dark corners of the beat, one shader over the world;
	                      `main` keeps the grey up behind the loss's screen
	loss_focus.gd         what the beat takes down (every halo, caret and her exclamation mark)
	                      and keeps (the cause's white rim), put back when it ends
	loss_cause_copy.gd    the cause's own picture, drawn in colour over the grey
	door_opening.gd       her door opening at a day's start, her walk out of it set off, and the door shutting in
	                      the first picture nothing of her is drawn over it: the one sequence every day's start runs
	                      (`main`; the shot ends in it)
	doorstep_hold.gd      the sidewalk below her door kept clear of the crowd until she has walked off it
	opening_shot.gd       day 1's opening shot: a camera of its own on the park, a rest there, then back
	                      along the tutorial route at one speed to her own view at her door, which opens for her to come
	                      out (`door_opening.gd`); a tap cuts to that; `main` runs it from the title
	morning_fade.gd       the morning fade from the title to the park: a cover over the whole screen
	                      that goes black over the title, then comes up through morning colours;
	                      `main` puts the shot up under its black; a skip lands on the normal picture
	morning_fade_clock.gd the fade's timing, derived once: its phases (out, in, done), their lengths and
	                      the cover each shows; a skip in the park's coming up ends it
	day_world_source.gd   where the day director gets the world a spec is walked in: stands it and
	                      answers it standing; `main` implements it, a test hands a fake
	day_world.gd          a world standing for one spec: the scene, its events, her and the baby,
	                      where she is put down, and the city's parts where it is one (its map,
	                      streets, crowd and dressing), never the city but for an authored scene
	world_simulation.gd   what moves or happens in one world, as `SimulationBuilder` stood it: a
	                      node under the world (`Simulation`) holding its events, and in a city
	                      the crowd, the poster walls and the blackout; hands her to them
  resistance/
	resistance_director.gd  places the day's contact; the guard and the deadline; activates a
	                         perform step the moment the mark that unlocks it is touched; ticked
	                         by `main` on the walk's physics tick, as the day's clock is; handed
	                         its city and run (`setup()`), the day's stream and length
	                         (`start_day()`), her and her sight, and a calendar (`use_steps()`);
	                         `contact()`, `read_mark()` and `rider()` name what it has out
	neighbor_starts.gd      the tiles day 10's neighbor is drawn from: the band of the walk home, off
	                         her screen, on ground a contact may stand on; the dawn asks the half of
	                         that ground the day fixes ahead of the touch that draws the start
	kept_walk_field.gd      day 10's neighbor's walk fields, swept at the dawn and made over as the
	                         day's draws shut more ground, so the touch that lays the walk reads one
	                         rather than sweeping the city again
	station_way.gd          the walkers' way to the power station's door over the ground as it stands
	                         (the carriageway costs far more than a sidewalk), laid at the dawn and
	                         asked again, bounded, where ground shuts on the morning neighbor's own
	happenings.gd           what the story puts in the street that is not a task (the neighbor's
	                         mornings, day 10's raid, day 11's market, day 12's park, day 13's
	                         column); owned by the director, built and ticked on its own over a
	                         city (`setup()`, `start_day()`, `tick()`)
	raid_vans.gd            where day 10's two riot vans stand across from her door, clear of its street's
	                         trees and lamps
	resistance_steps.gd     the calendar: a mark and the perform step it unlocks share one day,
	                         plus the finale
	park_leaver.gd          one of a park's people walking out of day 12's park ahead of the tape,
	                         a grown-up drawn as the crowd's walker in their coat, a child as
	                         the child who played there, moved by the cordon
	cordon_officer.gd       one of day 12's officers, with or without the barrier's poles
	carried_poles.gd        the pictures of one who carries them; `hand_places.gd` the table of
	                         where his hand is in each, `dropping_arm.gd` which moment his arm is in
	cordon_stringer.gd      when a pole leaves his hand and what tape he pulls: pictures only
	cordon_pole.gd          one pole, falling and standing; `cordon_ribbon.gd` the loose tape, which
	                         stops nobody; `cordon_tape.gd` a closed stretch, taut and solid
	cordon_trail.gd         where an officer stands who has stopped short of where his round is
	contact_point.gd        touch to complete — a chalk mark, a task's own event instance, or a
	                         bare point a task computes for itself (a region door, a park's swing)
  telemetry/
	frame_cost.gd         what a frame cost the renderer and the two loops, read off Godot's
	                      Performance monitors in one place for both the readout and the log
	telemetry_log.gd      one run's ordered lines, and the file they go to
	run_session.gd        the run log's owner for a boot: opens and closes it, writes a day's
	                      and a section's start and end off the bus, holds the observer
	goatcounter_outbox.gd the gate, the queue for events asked before `count.js` has loaded and the
	                      page call that counts one (the VisitCounter hands its events to it)
	goatcounter_platform.gd the answers the gate asks the machine: the web, a debug build and
	                      whether the page's `count.js` is there (`main` hands the engine's)
	telemetry_shots.gd    the day's shot allowance, the spacing and the run-wide picture counter
	                      that Telemetry asks before it photographs
	telemetry_page.gd     whether a page's query is read, and whether it asks for the log
	telemetry_observer.gd watches the player: turns, runs, crossings, encounters, where she
	                      went and which events she met
	telemetry_map.gd      the tile grid as a picture, drawn at dawn and again at dusk
	frame_record_timing.gd the crowd's sink for the frame record (`CrowdTiming` implemented)
  world/
	world_map.gd          the one map interface the city's map and the building's implement and
	                      everything in a world is handed: tile conversions, passability, the
	                      line walk, the wall's depth, the blocked record, the street questions,
	                      what its ground does to her walk (`slope_dir_at()`); it names nothing of
	                      the world, which hands out the navigator and the draw layers;
	                      open ground (`open_ground()`) for a rig with no world
	world_context.gd      the only questions the baby may ask the world (how loud it is here: the
	                      answer of the sets of sources it is handed), adding a node to the
	                      world on a draw layer (`add_entity()`), what its ground does to her
	                      each frame (`process_player()`) and how it shows a bang outside
	excitement_source.gd  one thing that charges her (`ExcitementSource`), composed by an event and
	                      a crowd body alike: the ledger of what it landed and its window, its first
	                      landing, the walls, what she is doing, the cached present rate, the
	                      projection, the caret's strength; a type says only its own field, reach,
	                      course, clock and lethal course
	excitement_sources.gd a set of sources answered as one (`ExcitementSources`), and the door rule:
	                      a set that holds her alone is the whole answer
	draw_layer.gd         the one list of draw layers both worlds share, the only place a
	                      z_index is written, and a long footprint's feet-anchored slices
	ground_shadow.gd      one object's shadow, its ovals or the long shadow rendered from its model,
	                      drawn from the shadow page on the shadow layer, a child of the object
	standing_motion.gd    what somebody who stands does and when, a walker or a man at a barrier: a breath, the
	                      weight on a leg, a turn of the head, a blink (`StandingMotion`)
	modelled_figure.gd    somebody drawn from a model (`ModelledFigure`): which picture of him his pose,
	                      his way and the ground he covered come to, how far from where he is it
	                      belongs, and the long shadow of it
	world_layers.gd       the node one world draws each of its layers in
	mover.gd              who is asking whether ground can be walked: the layers that stop it
	                      (the ground, the posts, the day's closures, soft seals, bodies and the lanes
	                      the bodies shut to the cars) and
	                      how wide it is
	blocked_layer.gd      one map's record of what stands on its ground today, read through a
	                      mover (`WorldMap.passable()`, `WorldMap.clear_line()`)
	footprint.gd          one solid's ground contact, the one datum its physics body and its
	                      tiles on the record are both built from
	move_proposal.gd      one mover's move for one tick (`MoveProposal`): proposed from where it
	                      stands, checked by the mover's own checker, then committed, and only
	                      then acted on; kept by every event, crowd body and cordon officer, with
	                      how far its body reaches and whether it gives way; only a crowd body's
	                      can be changed before its check, and outside a step it stands where
	                      its mover does
	proposed_moves.gd     one map's list of every mover's move while it stands in the world
	                      (`ProposedMoves`, `WorldMap.moves`), the one list a pass over every
	                      mover goes over, handed out as a copy; it names no mover
	separation_pass.gd    the crowd gives way to the movers that keep their course
	                      (`SeparationPass`, `WorldMap.separation`): which event figures, event
	                      cars and cordon officers on the list a walker gives way to and which a
	                      crowd car does, how each moved since the last tick, where a walker's
	                      step stands clear of them and how much road a crowd car has before
	                      one, and before one that has parked, which it turns round at; asked by
	                      each crowd body at its own step
	navigator.gd          the one way anything moves over a map: a swept step that keeps the
	                      body clear, a walk down points, a way round, a way out, a route cut to
	                      the ground, whether a chase reaches somebody, a `ChaseWay` to somebody a
	                      city away; holds nothing but its map, so whoever builds a world builds
	                      one over it (`City.build()`, `InteriorScene.build()`) and hands it
	                      to every mover
	walk_field.gd         the walking-distance sweep over a map's ground, out from the places it is
	                      begun from, a slice a frame: the red arrow's "closest by walking" and
	                      the chase way's walk to her
	walk_field_repair.gd  a city's walk field made over for ground that has shut since it was swept
	                      (the tiles that walked through it lengthened or lost), exactly the
	                      field a second sweep gives, without sweeping the city again
	chase_way.gd          the way a chaser follows to her round the buildings between them: a sweep
	                      out from her kept fresh as she moves, read a step at a time; made by
	                      `Navigator.way_to()`, held by day 13's task guard and the posted roadblock
	                      guard
	visible_view.gd       what she can see: the camera's view less the corners the joystick's
	                      controls cover, the one answer to "can she see it", and how far along a
	                      bearing a drawing is wholly out of it
	view_focus.gd         where the decisions about what she can see look from, asked once a tick
	                      (`StrollerViewFocus` answers with the place her camera held on the tick)
	drawn_view.gd         what can be on the screen: the camera's view grown by two tiles, worked out
	                      once a process frame, the one box every off-screen redraw gate asks,
	                      made once by `main` and handed to the events' looks and the crowd's view
	                      (`DrawnView`); the covered corners count, unlike `VisibleView`
	camera_view.gd        the world rect a camera shows, turned and clamped as it is, worked out in one
	                      place for whoever prepares the scenery a view is about to draw
	camera_handover.gd    how a camera that holds the view goes: freed, and the camera the engine hands
	                      the view to set processing again (`make_current()`), which the engine's own
	                      pick leaves off; asked by the boot, day 1's opening shot and the loss beat
	screen_cover.gd       the corners the on-screen controls cover, as rectangles the UI hands in
	spawn_siting.gd       where something sent at her may start (`SpawnSiting`): the rules a start
	                      is held to, each by name (legal ground, open to the thing, out of sight,
	                      off the camera's whole view, its whole drawing off that view, clear of
	                      the region's wall and doors, a clear run, reaches her), the one search
	                      out of her sight a caller hands its bearings, the start across the
	                      street at a front door, and the sight geometry; built by the city and
	                      handed to the events and the resistance, which place every contact,
	                      guard, mast, neighbor and raid by the same rules
	crosswalk_wish.gd     whether she plainly wants to cross a street at its crosswalk
	                      (`CrosswalkWish`): on its road, at the curb for a few seconds out of every
	                      few more, or walking toward it; followed once a tick by the crowd and
	                      handed by the simulation's builder to the events, and answered as the
	                      crosswalks near her as ground she may go over
	her_crossing.gd       one of those crosswalks: its ground, from when it is hers, whether she
	                      wants to cross there
	her_on_the_street.gd  what the crowd's cars are told of her once a tick: her ground, how she goes,
	                      those crosswalks and her street's horn
	driven_way.gd         the way a vehicle will drive from here, in straight pieces and places along
	                      its arcs, laid by the crowd's cars and the events' alike for the vehicle that
	                      drives it, which each piece hands out standing where it begins (`VehicleThere`)
	bump.gd               when she and somebody who walks are in contact, which way he is moved and how the
	                      startle fades, for the crowd's walkers (`Crowd`) and the events' (`EventBump`)
	road_share.gd         what the crowd's cars and an event's long one know of each other: where they are,
	                      whose a junction is, and how far the long one may drive before it is in one
	lane_berth.gd         how far over toward the middle of its road a car keeps, for her, the crowd's and the events'
	way_past_her.gd       what she means to a vehicle on that way (`WayPastHer`): how fast it may go,
	                      whether it holds before the junction, whether it may set off
	give_way.gd           where a car on a street gives way (`GiveWay`), stateless: the junction
	                      box ahead, the red light, the zebra she waits at, the main road's
	                      exemption, whether a zebra lies past the box; asked by the crowd's cars
	                      (`CarStrategy`, `Crowd`) and the events' cars (`EventCarDriving`), each
	                      keeping its own braking or refusal
	release_latch.gd      "she has just come through this, leave her alone until she has left it":
	                      the flag a door arms on the way out, cleared by her walking out of its
	                      own reach. The region doors and the building's doors share it
  interior/               the escape scene's building, built as the escape's first section
	                      begins — the run's own ending, or --start-escape
	interior_tile.gd      the tile-kind enum and which kinds are walkable
	interior_map_plan.gd  the whole building's plan and its `WorldMap`: tiles, walls, doors,
	                      waypoints, and its pure geometry — the flights' bands, the walks down its
	                      stairwells and basement, where its vents stand, what a door leads to
	interior_map.gd       lays all six parts (two hallways, two stairwells, the lobby, the
	                      basement) into one plan, 64 tiles apart, and parses STAIRWELL_ROWS,
	                      the ten-column symbol grammar each shaft is drawn and walked from
	interior_tileset.gd   the interior's own TileSet, built in code from the interior atlas
	                      page's own baked regions
	building_rooms.gd     the modelled hallways, stairwells and basement, each one picture under her with what
	                      hangs or stands toward the eye over her, their flash, the fire's light and the rat
	                      that sits in the basement
	interior_scene.gd     the WorldContext node that draws the building's map: paints it once,
	                      every door's fade-teleport-fade transition, the service exit, and the
	                      hallway windows that flash for a bang outside and for the far ones between
	                      them
  finale/                 the escape: a won day 14 with every task complete goes here, and
	                      --start-escape reaches the same sequence directly
	finale_planner.gd     the two chains — service exit, three calm areas, tunnel or bridge — as
	                      the escape city's walk: the route only, which the day's planner places
	                      the section's seals and rows against
	building_plan.gd      what the building places and where, as plans the day's planner asks
	                      for and the day's `EventManager` runs on its map: the fire, the masked
	                      man who keeps coming back, the rat, the steam, and the explosions outside
  ui/
	hud.gd                the clock, the two bars, the teach line, her thought line (the cloud's hint in
	                      words, in the teach line's place, from the bus) and the status line
	hud_lines.gd          `HudLines`: which of her words and the teaching line stands, one line of text at a
	                      time
	hint_words.gd         `HintWords`: which words her thought has, by the hint's id, the way its
	                      arrow points and, for a thing seen, its case and what her row calls it, from
	                      `Texts`
	texts.gd              `Texts`, every text the game shows on screen: one constant per line, grouped by
	                      screen, and the `{pause}` and `{run}` tokens `HelpText` draws as a button's symbol;
	                      callers read `Texts.<NAME>`, and tests/test_texts_catalogue.gd fails on a
	                      quoted sentence anywhere else under src/
	meter_bar.gd
	home_arrow.gd         the one moment the game says "this way", while she carries a sleeper home
	edge_badges.gd        the badges up at the screen edge as the run log reads them (`EdgeBadges`, on the
	                      model's layer, below the observers and the view): the badge model extends it, and
	                      `main` hands the edge's to the run log, which may not name the view
	badge_model.gd        which dangers get a screen-edge badge and when: plain data in, badges out, no scene
	danger_edge.gd        the screen-edge badge: builds the model's inputs each frame and draws what it decides
	excitement_halo.gd    which sources earn a halo this frame, and how each rim reads
	blast_light.gd        the light of the bombs over the escape city: the city's light lifted by
	                      each explosion's flash and the far ones between, her view shaken by a near one
	flash_rhythm.gd       when the sky over the escape city lights up and how brightly, no second
	                      holding more than three flashes
	source_rim.gd         one source's rim as the halo lights it (`SourceRim`): built on its first
	                      glow, given back once faded; an event's adds its band
	entity_halo.gd        the ring shared by EventInstance and CrowdAgent for the excitement halo (on
	                      the world's layer, beside the excitement source that holds its rim)
	title_screen.gd       the screen a run opens on and goes back to; asks which control scheme
	day_summary.gd        the screen between days, and the one at the end of a run; renders a
	                      `SummaryModel`; `echo_the_title()` builds the beat's copy of its title
	loss_reason.gd        the loss's sentence on screen through a lost day's beat, standing where the
	                      day-over screen puts the same title, in its size, colour and line breaks
	pause_screen.gd       the pause
	save_indicator.gd     the small corner symbol: shown from the moment a save or a deletion starts,
	                      fully shown while the change is unanswered and for its minimum, struck
	                      through when it was not kept, then faded; it listens to GameSave's
	                      announcements on EventBus
	mode_button.gd        a circular icon-only button, drawn from a StyleBox and an icon
	touch_controls.gd     the pointer scheme in its two modes, and the pause button; keeps the
	                      `ScreenCover` of the corners it covers
	screen_crowd_view.gd  the crowd's `CrowdView` answered from the viewport: drawn box, camera square
	controls_mode.gd      which aiming origin a press is measured from
	touch_input.gd        whether this device has a touchscreen, answered once, `--touch` handed in
	soft_arrival.gd       the HUD, the pause button and the readout standing unseen until a day begins (the HUD
	                      and the readout drawn all the same), and coming in softly after it has
	screen_orientation.gd the one rotation applied when the window is portrait
	quit_option.gd        whether the game can quit itself, answered once
	return_window.gd      the half second of ignored input after the game gets focus back, and the
	                      departures and returns that open it
	start_times.gd        the seconds a start of the page took, under `?starttimes=1`: told the two
	                      moments by `main`, put up as a line with a save button
	start_times_page.gd   what that asks of the browser: its clock, its download's figures, the line
  visuals/                the one loader; see the illustrated-png skill
	atlas_library.gd      the baked atlas pages, by region name: a group's page is loaded on
	                       the first acquire() and dropped on the last release(), and a page may
	                       only be read from disk in a named loading window — one library per
	                       sitting, held by the `Sitting` and handed down from `main`, whose boot
	                       holds every group a day draws on it for the life of the process
	atlas_table.gd        the baked region table, read once per process: every region's group,
	                       rect, native size and which part of it the page holds, answered with
	                       nothing loaded
	ground_layers.gd      the modelled ground's pictures, the tinted curbs and sparse grass atlases,
	                       then every TileSetAtlasSource packed into one texture through margins
	ground_recipe.gd      the composition recipe `ground_layers.json`, read from disk by the first
	                       ask and held by the object; one per process, held by the `Sitting`
	eight_direction.gd    the eight-sector heading selector the crowd and the parent carrying the baby
	                       draw by
	sixteen_direction.gd  the sixteen-sector one of the parent who pushes the stroller, and of the
	                       stroller: a way between each two of the eight
	wheel_bob.gd          the rise and fall a vehicle's body rides over wheels that stay on the
	                       ground, shared by the crowd's cars and the moving event vehicles
	rolling_wheels.gd     the wheels with spokes: which of their pictures shows for the ground
	                       covered, the bob on the same steps, and the redraw key of both; the
	                       crowd's cars, the police car and the stroller take theirs from it
	drawn_step.gd         how far somebody drawn from a model has walked in the frame that is drawn,
	                       between their last two ticks: the parents, the crowd's walkers, the park's
	                       leavers, the cordon's officers and the men who come after her step by it
	stride.gd             one gait of a figure drawn from a model, as pictures: how many, the ground its
	                       two steps cover, which picture shows, and how far off it belongs; the
	                       parents, the crowd's walkers and the modelled men each hand their own
  dev/
	auto_screenshot.gd    render N frames, save a PNG, quit
	still_watch.gd        --quit-when-still: once she has moved, quits and saves a picture the
	                       moment she holds still again, reusing AutoScreenshot's own capture
	dev_flags.gd          the parser behind RunConfig, and the flag manifest the shell tools read
	dev_rig.gd            the flag-acting half: --spawn/--follow/--overview/--meters against the
	                       city's map, events and streets, handed the values, testable without
	                       booting main
	route_rig.gd          --route: walks her to a named target (mark/task/calm/home/tunnel/
	                       bridge/spawn:<name>) along a real, kerb-preferring path, through the
	                       ordinary input path; presses an escape brief's continue as a key would
	route_rig_planner.gd  where a --route target is and the walk there: resolves a target word,
	                       plans the kerb-preferring path clear of bodies and doors, names the
	                       ground a stall says to go round; the rig and its suite ask it alike
	weighted_field.gd     the cheapest way to every tile of a grid whose tiles cost what they say
	                       to step onto, stopping once a target is settled: the sweep the planner
	                       plans over, handed its grid
	building_walker.gd    --route in the escape's building: presses the building's brief and walks
	                       her door to door to the service exit, then the city's rig takes over
	brief_presser.gd      presses an escape section's first brief for a rig, as a key would; the
	                       rig and the walker each hold one, told which sections it answers
	debug_readout.gd      the developer's furniture: the right-hand readout, the frame graph, the
	                      debug overlays and routes, their keys and the snapshot keys
	debug_layers.gd       the fields, shadows and bounding-box overlays, one number key apiece
	recipe_crowd_watch.gd a scene recipe's `crowd` observation: what moved in the picture over
	                       the whole play, handed the counts tick by tick by the recipe's runtime
	rig_lock.gd           a rig's window takes no focus, hears no real press and quits on a deadline
	walking_trial.gd      ?debug=1&trial=walking: once the title is seen it takes the game off and times the trial's
	                       walking people in the page's own engine, for the start page of `trials/`; no other boot loads it
	walking_slice.gd      the part of the crowd's step that trial compares, on the game's own walkers
  palette.gd              colours the code still chooses; the art's own are in the SVGs
  sprites.gd              feet-anchored draw helpers (standing sprite, caret)
  seeded_order.gd         an order of things drawn from their names, even over many cities, which an order by the raw hash of a text is not (SeededOrder)
  ground_rule.gd          how a length up the screen counts beside one across it in this run: the shares of speeds, of distances and of the pictures, each an UnshortenedGround
  unshortened_ground.gd   the ground before it is shortened up the screen by one share, where a car's turn is a circle and her walk is as fast every way
  her_ground.gd           the ground she stands on, her stroller's with it, and how soon it could be somewhere
  vehicle_touch.gd        what counts as a vehicle touching her, and what is asked of the vehicle alone: its reach, whether she is out of it
  vehicle_there.gd        a vehicle at one place, facing a heading: which side of it she touches, how soon she could, where she
                          walks past it, when it is past, and whether she stays clear of all its sides sweep
  vehicle_footprint.gd    the one table of the vehicles' sizes, long, wide and high on the ground, and how the screen
                          shows them at every heading: strike, caret, horn, queue gap, stop line, room past a junction
  ground_shape.gd         one ground shape per object (point, segment or rectangle); the shadow (and its baked picture), the body and the excitement field are all derived from it
  tile_grid.gd            where every tile of a map lies in px: two TileAxis, the columns along x and the rows along y; a place's tile, a tile's start, middle and size, a rect of tiles
  tile_axis.gd            one axis of the grid: a repeating pattern of integer tile sizes, the tile a place lies in and where each starts
art/                      the authoring pictures, behind a .gdignore: the engine imports none
                          of them, keeps no .import sidecar beside them and exports nothing
                          from here. Only tools/bake_atlases.gd reads them, with FileAccess
  tiles/                  ground tiles, 32x32 SVG
  buildings/              roof tiles, 32x32 SVG, and the power station
  props/                  trees, the bollard, the door
  events/                 one body per EventDef.Look
  interior/               the escape building's floor plan and stair parts
  closures/               the shut park's fence, and what is lying in a closed street
  crowd/                  cars, body plus colour trim
  ui/                     the title's two mode discs, continue, restart, pause
  illustrated/svg-transfer/  native-size PNG replacements, mirroring SVG family paths
  illustrated/roof-equipment/  authorized direct PNGs, registered by roof-foot anchor
  illustrated/crowd-walkers/  the crowd's pedestrians, rendered from a Blender model
  illustrated/park-people/  who sits, stands and plays in a park, in parts, rendered from Blender models
  illustrated/park-swings/  the child on a playground's swing, who pushes it and the seat they move, rendered from Blender models
  illustrated/policeman/  the policeman on foot in every pose, rendered from a Blender model
  illustrated/policeman-carrying/  the policeman with day 12's poles under his arm, and the arm that drops them
  illustrated/shouter/    the old man who shouts: a walk he mutters over and two he rants over, rendered from a Blender model
  illustrated/sweeper/    the man with the leaf blower and the air out of it, rendered from a Blender model
  illustrated/dog-walker/, walked-dog/, loose-dog/, charging-dog/  the man who walks a dog and the three dogs, rendered from Blender models
  illustrated/robber/     the robber in every pose, rendered from a Blender model
  illustrated/guard/      the guard in every pose, rendered from a Blender model
  illustrated/{mother,father,stroller}/  each parent pushing, and the stroller, rendered from Blender models
  illustrated/{mother,father}-carrying/  each parent with the baby in their arms, as the escape has them, rendered from the same models
  illustrated/event-vehicles/  the police car, rendered from a Blender model in all eight directions
  illustrated/long-shadows/  the shadows the crowd's people and cars, a park's people, the policeman, the robber, the guard and the police car cast, rendered from the same models
  illustrated/burning-building/  the smoke along a burning building's wall, computed by a fire simulation
  illustrated/house-fronts/  the parts every house's front is put together from, rendered from Blender models
  illustrated/front-fire/  the loops a building burns in, one for each opening of those fronts
  logo.*, icon_stroller*, social-card.png  the wordmark and the stroller on its own: the README
                          header, the social card the deploy publishes, store and social-media
                          headers. The game itself loads none of them
assets/                   what the engine still reads at runtime, and only that
  shaders/                the excitement halo's silhouette rim and the harbor's water;
                          both boot paths issue real transparent canvas draws before play because
                          Compatibility has no shader-precompile call
  atlases/membership.json which picture belongs on which atlas page, with each group's
                          lifetime, its padding kind and the consumers that read it. "members"
                          is what both bake modes carry, "members_png" and "members_svg" what
                          only that mode draws, reads and hashes, and "whole" the members
                          the bake may not cut to their outline
  atlases/baked/          the pages themselves, gitignored: one PNG per group, regions.json
                          and bake_manifest.json, written by tools/bake-atlases.sh
  ground_tileset.tres     one TileSetAtlasSource per ground tile, each naming its picture's
                          baked region rather than holding a texture of its own
  cordon_hands.json       where the hand of an officer carrying the barrier's poles is in each of his pictures
  ground_layers.json      which shared base and which transparent overlays each ground source
                          composes from; read with FileAccess, so the Web preset's
                          include_filter names it
tools/
  bake-atlases.sh         bake the atlas pages when a source hash moved or a page outlived its
                          group; --check asks, --svg is the custom local SVG build, and every
                          tool that starts the engine (check, test, run, shot, export-web)
                          calls it first; its word BAKER says which of the two bakes below a
                          plain call takes, and --without-godot takes the second
  bake-without-godot/     the second bake, a Rust program of our machines' own: the same pages
                          into build/ for the new game's page, and svg-preview, which draws
                          tools/svg-preview.sh's renders with the same painter
  bake_atlases.gd         the bake itself, run headless with --script; rasterizes every member
                          with the engine's own rasterizer, cuts a sprite to the part of its
                          canvas that is not empty, and packs it into its page with a
                          greedy free-rectangle packer, tallest first, roughly square
  audit-pck.sh            list an exported .pck and report the baked constituents left in it,
                          and any page its own regions.json names no group for; --fatal makes
                          either an error, which is how export-web.sh runs it
  check.sh                import + headless boot, fails on any script error
  test.sh                 the headless suite, sharded; a filter runs one process and says PARTIAL RUN
  cost-table.sh           regenerate docs/COSTS.md from the real catalogue and Tuning; --check
                          fails and names what moved, wired into CI
  cost_table.gd           the survey itself, run headless as a scene (needs the Tuning autoload)
  lint.sh                 the governed docs, for sentences that go stale on their own
  pycheck.sh              ruff, mypy and the unit tests for the Python here
  check_layers.py         holds src/ to its layers; layer_map.py is the map, as data, and the
                          place a break that has to stand is listed
  split-scenes.py         regenerate or check the static and moving SVG spans of the
                          busker and poster-crew figures, their
                          runtime registration and atlas membership; evidence metadata is an
                          explicit output rather than an ordinary regeneration side effect
  run.sh                  play; rebuilds the import cache first when a pull left it stale
  shot.sh                 render the game to a WebP or PNG
  telemetry.sh            show a run log; stats.sh aggregates them
  clip.sh / clip.py       convert an animation burst to a clip beside its frames
  evidence_picture.py     write a picture kept as evidence: WebP, or a PNG where pixels are compared
  lib_picture_metadata.py what a picture carries beyond its pixels, times and a needed color profile
  page-branch.py          put files on the page of pictures' branch without checking it out
  reference.sh / reference.py  bring a photo or video into docs/reference/, shrunk, stripped, faces and plates covered
  remove-checkerboard.py  extract painted pixels from a checkerboard-background PNG
  export-web.sh           headless Web export into build/web/ -- release by default, or `debug`
  build-web-template.sh   the release page's own build of Godot, without threads and unused modules and with
                          one patch: a script's instance keeps which function a method's name means.
                          The editor, the suites and the debug page run the stock engine
  web-template/           its pins, options, patch and README, and browser-check.mjs, which plays the export
  check-web-engine.sh     asks that engine who answers a method's name and fails on a wrong answer
  serve-web.sh            export-web.sh debug, then serve build/web/ over plain HTTP and print the URL
  release.sh              cut a release tag, which publishes its GitHub Release
  release-tags.py         the one reader of version tags, and what a deploy publishes
  root-release.txt        the release the site's root serves
  old-game.txt            the tag the old game at /old/ is built from
  assemble-site.py        lay out the Pages site: the named release at the root, main under rc/, a trial's pages under rc/trial/,
                          the old game under old/
  codex-hooks.py          adapts Codex's hook payloads to the shared hooks in .claude/hooks/
  test_*.py               the unit tests pycheck.sh runs
```

### Layers

Every file under `src/` sits in one layer, and a layer names only its own and the ones below it
(**designing-classes**, "Code is designed by layer"). Lowest first: **data and configuration** (the
catalogue, `Tuning`, `RunConfig`, the specs, `Texts`, the art's pages, the value types rows are
written in), **the domain model** (the map and its interface, generation, routes, closures, the
run's sub-states, the building's plan), **the world** (the navigator, the world's context, the draw
layers, siting, the scene nodes that draw the city's and the building's ground and furniture, and the
rim a body draws round itself, `EntityHalo` and `SourceRim`),
**simulation** (her, the baby, the crowd, the events, the resistance, each with the looks it draws
itself by), **run flow** (the day's director and controller, the screens' order), **observers** (the
run log, GoatCounter, the save, the developer's readouts) and **the view** (the HUD, the screens, the
badges, the halo's lighting, the controls), **siblings at one level** that both read from the run flow and the
simulation below and neither names the other (the player's, inbox #904 in freckled-moose), and **the composition
root** (`main.gd` and the developer's rigs). The map's lookup (`WorldMap` and its records) is with
the city maps in the domain model, as the player decided (inbox #904 in freckled-moose).
The world and simulation are also handed what they read, never fetching it through a group, an
autoload or a static that holds state.

`tools/layer_map.py` is the one place that says which folder and which file is in which layer. No
break of it stands; one that has to is listed there by file with its reason and, where a file uses
the name more than once, how many times, and is declared with the same reason in
**designing-classes**, in the pull request that adds it. `tools/check_layers.py` holds the code to
the map in CI and fails on a new break (a further use of a listed name included) and on a listed
one that is gone. Besides group
lookups, autoloads and stateful statics, the world and simulation also fetch nothing by an absolute
node path, from the root or as the current scene.

### `GameEnums`

An autoload's name cannot also be a `class_name`, so the enums that signals and exports
need to annotate (`BabyState`, `DayResult`, `Ending`, `EventKind`, `TileType`)
live in `src/game_enums.gd` rather than on an autoload.

### Verifying visuals

A headless run calls `_draw()` and emits `draw` like any other, but its dummy renderer makes no
pixels, so `tools/check.sh` passing says nothing about whether the game renders correctly.
`tools/shot.sh out.webp [frames]` runs the game windowed, saves the viewport after N frames and
quits.

### Dev flags and release builds

**The run's configuration is resolved at each boot, and handed out from `main`.**
`RunConfig.at_boot()` (`src/run_config.gd`) reads the command line and, on the web, the page's
query (`window.location.search`, the one read of the address bar the game makes) and keeps every
answer in an immutable `RunConfig`: its fields are private, written by `parse()` alone and read
through one method each, and the arrays it hands out are read-only. `main` is the one place it is read, at each boot (no static holds it; a scene reload parses the same
words again, and an immutable config makes that the same configuration; a malformed flag's warning prints again at each boot). It hands the config itself to the
observers — `Telemetry.configure()`, `GameSave.configure()`, `VisitCounter.configure()` — and to
the dev rigs (`AutoScreenshot.from_config()`, the scene-recipe runtime), and hands the world, the
day and the baby the plain values they need out of it: a day's length
(`RunConfig.day_length_for()`, the one place it is decided) to `DayController.start()`, the
resistance and the run log, and an escape section's length (`RunConfig.escape_section_length()`)
to its `DaySpec`; `DayController.set_invincible()` and the baby's frozen meter
(`Baby.freeze_excitement()`); on `City` before `build()`, the ground mode, the frame lock and
`--skip shadows`, which are the city's own drawing; and to the simulation's builder
(`SimulationBuilder`), the other three `--skip` words, the forced blackout, `--pelican` and
`--force`, which it hands the part each belongs to as it stands it. Nothing in the simulation reads a flag, the command line
or the address bar, and nothing asks for them every frame. A test builds the run it wants with
`RunConfig.parse(words, query, debug_build)` and hands it in (`main.configure()`), or hands a
component its plain value directly.

`DevFlags` (`src/dev/dev_flags.gd`) is the parser behind it, over a command line and a query it is
handed, and the manifest of every flag the shell tools validate against. Its command-line half —
`--seed`, `--day`, `--spawn`, `--follow`, `--meters`, `--overview`, `--day-length`, `--ending`,
`--controls`, `--layers`, `--blackout`, `--start-escape` and the rest — answers only on a debug
build: `OS.is_debug_build()` is `false` for an exported release template, so none of this
furniture, nor the snapshot key `DebugReadout` reads directly, is reachable from a public build's
command line, which a visitor has no way to set regardless. `--start-escape` takes an optional value — `stairwell:left`,
`stairwell:right`, `lobby`, `basement` or `floor:1` — that teleports straight to that
part of the escape scene's one building-wide map instead of starting at her own door on the top
floor, or `city`, which is the one value that is not a part of the building: it boots the escape's
second section on its own, with no building built at all. `main._escape_part_for()` maps the word
onto a building part's name, with the command line taken out of it; the real `main` booted on each word is what shows she lands on ground she can stand on.

**A named subset of that same list also answers a release page's own query string, behind
`?debug=1`.** *(2026-09-25, docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug
flags": "on the published site behind debug=1 we'd want some of the debug flags (like day,
invincible, etc.) so debugging the live build is easier".)* `RunConfig.is_live_debug()` — a debug
build, or `?debug=1` (`RunConfig.asks_for_the_readout()`) — is the gate: `?day=`,
`?invincible=1`, `?layers=`, `?controls=`, `?escape=1`, `?meters=`, `?chargers=`, `?steprate=`, `?daylength=`,
`?ending=`/`?blackout=1`, `?escapebag=`, `?buildingflashgap=`, `?groundmode=`, `?framerecord=1`, `?polygonshadows=1`, `?trial=walking` (the page's alone), the settings a run is
started on (the city's sizes, `?block=`, `?tile=`, `?streets-up=`, `?streets-across=`, `?house-rows=`, `?archways=` and `?roof-reach=`, and
`?up-the-screen=`) and `?dpr=<x>` each read it; the frame record is the one of them that hands
over a file, through the browser's download when its page button is tapped.

**A setting a run is started on is read, refused, shown and kept from the save in one way, whatever it sets.** The object it
belongs to names it (`CitySizes.SETTINGS`, `GroundRule.SETTINGS`), `DevFlags._settings()` is the one list of them, which the
command line and the page are read by and the save is kept from alike, and `RunConfig` hands out what was made of
them: one that is refused, or any but the game's own under a scene recipe, leaves every one of them the game's
(`settings_refusal()`), and `main` ends the game on it before anything is built. The readout and the run log name the ones
that are not the game's (`settings_in_words()`). `DevFlags`' `DEV_FLAG_VALUES` has a line for each, which
the shell tools refuse a value by and print in `--help`.
`--seed` past a positive integer, `--spawn`, `--follow`, `--overview`, `--zoom` and anything that
drives input, takes a picture or writes a file — the frame record's download aside — stay behind
the debug build alone, with no release-page door at all. `GameSave._uses_save()` refuses the
player's own save the moment a release page's query actually used one of the flags above
(`RunConfig.used_a_web_debug_flag()`), the same way it already refuses a debug build's own argv.

`src/dev/auto_screenshot.gd` drives `--screenshot` and the flags nested under it. It takes the
picture's path and `--after`'s wait from the configuration (`RunConfig.screenshot_path()`,
`RunConfig.rig_after()`, worked out once for every rig that reads them) and parses `--walk`,
`--smooth-walk`, `--flee`, `--press` and `--tap` itself, from the gated words the config holds
(`RunConfig.dev_flag_words()`, empty on a release build), so none of it has a release-page door.
One rig list decides what a rig is — `DevFlags`' `RIG_FLAGS`, `--tap` included, plus a movie
recording and a scripted recipe (`RunConfig.runs_as_a_rig()`) — for the window lockdown, the wall-clock
quit and whether the run log is a playtest; `RigLock` (`src/dev/rig_lock.gd`) applies the
lockdown and the quit from inside the game. `--no-telemetry`
is not part of this: it is a documented player-facing opt-out (see docs/TELEMETRY.md), not
developer furniture, and stays live in every build. The right-hand readout (`DebugReadout`,
`src/dev/debug_readout.gd`: seed, frame rate, the meter's incoming/decay/net arithmetic) is gated
on `_debug or _readout_requested` rather than asked of the OS inside `_process()` every frame, so
the string is never assembled unless one of the two holds, rather than merely hidden behind an
invisible label.

### The debug view

`DebugLayers` (`src/dev/debug_layers.gd`) draws three world-space overlays over the live game
state — a field's inner and outer falloff boundary, the ground extent a shadow is drawn over, and
every collision body's own outline — read from `EventInstance`, `CrowdAgent`, `Building`, `Prop`
and `Stroller` rather than drawn by any of them. `RouteLines` (`src/dev/route_lines.gd`), a sibling
node rather than a fourth case on that class, draws a fourth: the day's own `RouteTree` as one
purple polyline per route, and `EventRouteLines`, a third such node, draws every live event's own
route as a hot-pink polyline (layer `7`). Each of those, plus the readout and the frame graph, is a
numbered layer (`1`-`7`, `4` is the readout) `DebugReadout._unhandled_input()` toggles on raw keycodes rather than an input-map
action, so `project.godot` carries no binding a release build could ever reach. `DevFlags.layers_override()`
(`--layers 1,3` or the page's own `?layers=1,3,5`, also open to a release page behind `?debug=1`)
sets which of the non-readout layers start on; the readout defaults on regardless, so an
unflagged debug run looks exactly as it always has.
See docs/TELEMETRY.md, "The debug view", for the key mapping and what each layer draws.

### Quitting on the web

`SceneTree.quit()` does nothing on a Web export — the tab stays open — so `Q` is only offered
where it works. `QuitOption` (`src/ui/quit_option.gd`) answers with `OS.has_feature("web")`, the
platform axis rather than the build one, since a debug Web build has the same dead quit as a
release one — the same axis `Telemetry.begin_run()` already uses to stay silent on the web.
`TitleScreen` and `PauseScreen` each read it once into their own `_can_quit`, so their hint text
and their `Q` handler always agree, and so a test — never itself a web export — can set the member
and drive both platform shapes; `main` hands each screen its answer (`use_platform()`) before it
enters the tree. A debug build can preview the web shape without a real export: `--web`
(`RunConfig.previews_the_web()`, handed in as `QuitOption.available(config)`) forces the answer false, the
same role `TouchInput`'s own `--touch` (`RunConfig.forces_touch()`) plays for its platform fact;
neither class reads the command line.

### Playing on a touch device

`TouchInput` (`src/ui/touch_input.gd`) answers `DisplayServer.is_touchscreen_available()` rather
than `OS.has_feature("mobile")`, because the game ships as one Web export that runs unchanged on a
phone browser and a desktop browser — `has_feature("mobile")` is a tag baked in at export time and
cannot vary with the device that opens the page, while `is_touchscreen_available()` asks the
browser what the visiting device actually has. `TitleScreen`, `PauseScreen`, `DaySummary` and
`TouchControls` each read it once into their own `_touch`, the same shape `_can_quit` uses, so a
test can drive both platform shapes. **This is a hardware fact only.** It decides whether a real
`InputEventScreenTouch` is on offer at all — and so whether a same-instant emulated
`InputEventMouseButton` from that same finger has to be ignored rather than read as a second,
doubling press — and nothing about where a heading is measured from.

### Choosing the controls

`ControlsMode` (`src/ui/controls_mode.gd`) is the player's own choice of aiming origin, independent
of `_touch`: a touchscreen can be set to `TAP` and a mouse can be set to `JOYSTICK`. In `JOYSTICK`
it carries a `ControlsMode.Side` too, the half that steers. `TitleScreen`'s three `ModeButton`s are
the only pointer way into a run — two `Symbol.JOYSTICK` discs centred on `TouchControls.FOCUS_LEFT`
and `FOCUS_RIGHT`, each choosing its own side, and a `Symbol.TAP` disc midway between them; a press
that lands anywhere else on the screen does nothing — and a direction key or `space` begins one in
`Mode.TAP` instead, on the reasoning that a player pressing a key has told the screen nothing about
a thumb. `main._add_touch_controls()` gives `TouchControls` a starting mode and side from
`ControlsMode.from_word()` and `side_from_word()` over `RunConfig.controls_word()` (the command
line's `--controls joystick|joystick-left|joystick-right|tap`, then the page's own `?controls=`,
then `TAP`) before the title screen
exists at all — the answer a rig gets if it skips the title (`--no-title`, a screenshot rig) — and
`main._on_title_start()` overrides both the moment a player actually presses a button. The side is
never saved: it lasts until the title asks again. The day-14 hand-over to the escape and a run
carried on to its checkpoint reload the scene and open no title, so `main._on_title_start()` keeps
the title's answer on the `Sitting` (`keep_controls_word()`, read back by `controls_word()`, in the words `--controls` takes, written by
`ControlsMode.word_for()`), and those boots' `_add_touch_controls()` take it instead of the
configured word. The command-line door stays behind the debug build; the query door behind
`RunConfig.is_live_debug()`, so a release page's own `?debug=1&controls=` reaches it too
(docs/DECISIONS.md, M193, "the live page's ?debug=1 reaches the debug flags").

`TouchControls` (`src/ui/touch_controls.gd`) is the whole of the pointer scheme, and the two modes
disagree about where a heading is measured from. `Mode.TAP` sets a direction toward its own world
position, aimed from wherever she currently stands, and a press within `TAP_STOP_RADIUS` of her stops
her instead. `Mode.JOYSTICK` instead aims from `_steering_focus`, `FOCUS_LEFT` or `FOCUS_RIGHT` as
`set_mode()` was told by the title, and nothing in play changes it — the ring at `RING_RADIUS` has
a knob (the dot) at the currently-held direction, which at rest sits on the focus. The dead zone
(`DEAD_ZONE_RADIUS`, 16 design px) is not drawn and never takes the buttons' 5% catch;
`TAP_STOP_RADIUS` is half of it in world px, the same 16px on screen. It is stopped by a press in that dead zone (`_in_dead_zone()`) or in the stop band at
the steering half's edge (`_is_in_stop_band()`), never by a press near her own position. The edge,
`_boundary_x()`, is `STEERING_REACH` (two thirds) of the way from the steering focus to Run's;
everything beyond it is Run's (`_is_on_run_side()`). Either way the direction locked in is walked
with nothing held down until the next press changes it, and a double press holds `run` until the
next press changes or releases it. `run_button_center()` puts Run's disc on the other focus from
the first frame of play, or returns no disc in `Mode.TAP`. `_on_pointer()` gives Run every press
that begins on Run's side, tracking its owners in `_run_touches` until release wherever they
travel; `_run_held` and the double press's `_run_active` independently hold the same run action.
A steering drag keeps steering from the same focus wherever it travels, and never acquires Run;
its release re-aims at the lift point in `Mode.JOYSTICK`, so a swipe that ends outside the dead
zone walks toward where it ended. `_set_direction()` always normalizes, so every steering path gives
a full-speed heading. Pause, hiding controls, and a change of mode or side release pointer holds. A press on a paused
tree does nothing, so that the press dismissing a screen is no heading; the one exception is a pointer that goes down
while her door holds a day's start (`wait_at_her_door()`) and is still down when control begins, which presses then
(`walk_with_the_held_finger()`, both said by `main`).

`ButtonGeometry` shares the 1.05 visible-radius multiplier, the least a button catches; no catch is
smaller than it was before that multiplier. Run's painted
radius matches the steering ring including its stroke; the texture rectangle compensates for
the SVG's transparent border. Pause uses the same compensation, and its catch is the larger of 1.05 times its radius and
`PAUSE_OLD_CATCH_RADIUS` (46px). `ModeButton.contains_design_point()` tests the 1.05 circle or the
control's rectangle grown by a third of its radius, after undoing the control transform; title,
pause and summary screens use it
for both hover and press after converting presented coordinates to design coordinates.
The joystick dead zone and Run's half do not use this multiplier.
The pause button shows only during a running day. `PauseScreen` and `DaySummary` also handle
background presses (a finger, or a left click on a device with no touch hardware), so a press away from restart continues;
`TitleScreen` requires a press on one of its three mode buttons.

A press or a drag computes a heading — `(target - origin)`, normalised — and presses it through
`set_axis()`, one signed value onto a pair of opposite actions. There is no target and nothing to
arrive at: she walks the heading until the next press or motion event changes it. A double press
needs both a time window (`DOUBLE_TAP_SECONDS`) and a distance window (`DOUBLE_TAP_DISTANCE`) to
read as a modifier on the same direction rather than a new one, and holds `run` until the next
press changes the direction or stops her; a drag that started on a doubled press keeps holding
`run` through every motion event. The screen press itself is mapped to a world position with
`get_viewport().get_canvas_transform().affine_inverse()` — the reverse of what `DangerEdge` and
`HomeArrow` already do forwards every frame — so it tracks the camera, the zoom and the rotated
presentation for free. Whether a press lands in the dead zone, in the stop band or on Run's side is
asked in **design space** instead, through `ScreenOrientation.to_design_space()`, since that is
where "two thirds of the way to Run" means what it says — the steering focus then makes the same
design→presented→world trip a raw touch's own position already takes, in reverse, before it can be
used as the heading's own origin. **The pause button's own corner and Run's side are other places
this remap is needed**: a new press there is subtracted from the aiming surface, against
`PAUSE_CENTRE` while the controls are drawn, or `_is_on_run_side()`. Mouse clicks use the same
path.

A real touch device emulates a mouse click from every tap it makes, so every mouse branch in
`TouchControls`, `TitleScreen`, `PauseScreen` and `DaySummary` is gated on `not TouchInput.available()`
— without that gate a single real tap would fire twice, once through each event, and read as its
own double tap (or a doubled button press). `--tap X Y` (`src/dev/auto_screenshot.gd`) sends one
synthetic touch the same way a finger would, which is what makes the direction it sets
photographable — `tools/shot.sh out.webp 3 --touch --tap 640 420`.

## Autoloads

### `Tuning`
Pure constants + the fairness checks a row's own geometry is held to (`validate_event()`,
`validate_pursuit()`). No state. Everything balance-related lives here so a designer touches one
file. The contracts that are about shared numbers rather than about a row (traffic, the signals, the
return patrols) are `tests/test_tuning_fairness.gd`'s checks, so an unfair number fails the suite.

### `EventBus`
Global signal hub. Decouples systems that should not know about each other. The observers and the
view listen on the autoload. The baby is handed it rather than fetching it (`Baby.use_bus()`, which
`main._make_player()` calls), and a baby handed none tells nobody. Every emitter in the world and
the simulation is handed its bus the same way: the events through `EventManager.use_bus()` and the
one `EventReports` (`event_reports.gd`) their parts share, the resistance through
`ResistanceDirector.use_bus()`, which hands it on to its happenings and their park cordon, and the
crowd, the poster walls and the blackout through `SimulationBuilder.use_bus()`. Every
signal is declared in `src/autoload/event_bus.gd`, grouped by what it reports — meters, day/run
state, events, bodies, resistance, the escape, presentation — read it directly for the current
list and each signal's payload type; `event_telegraphed` and `event_activated` are deliberately
untyped, since this autoload loads before `EventInstance`'s class does.

### `Telemetry`
The run log: one plain-text file per run, written as it happens. **Inert until
`begin_run()`**, which only `RunSession.open()` calls — so the test suite, which never opens one
unless a test boots the game, writes no files and pays nothing. It is an observer: `RunSession`
writes the run flow's lines off the run flow's signals and the bus, `TelemetryObserver` the walk's, and game logic its own
account through the `RunTrace` it is handed — see docs/TELEMETRY.md, "Who writes it". `begin_run()` is also inert on a web export
(`OS.has_feature("web")`), since `user://` there is a stranger's browser storage that nothing
ever prunes — **unless the page's own `?telemetry=1` asks otherwise**, read from the query the run
read at boot (`RunConfig.page_query_string()`), since the deployed page has no command line, and honoured
on a debug export only. See `docs/TELEMETRY.md` for the format and what belongs in it.

The rule that governs it is one line long: **telemetry must not touch gameplay.** No RNG, no
`day_rng()` stream, nothing that changes a placement or a roll. Where a system logs a random
outcome it hoists the existing roll into a variable to print it; it never adds one.
`tests/test_telemetry.gd` plans all fourteen days with the log off and again with it on and
requires the two plans to be identical, because that hoist is exactly the edit that could
quietly consume one extra value and break determinism for every other guarantee here.

### `RunState`
The run. Holds the run's state as a registry
(`run_parts`, a `RunStateRegistry`) of parts, each a `RunSubState` with one interface: `reset`,
`photograph`, `give_back`, `to_data`, `restore`. **A field is declared once, in the part that owns
it**, together with its dawn copy and its save shape; starting a run, the dawn photograph, a lost
day's give-back, the snapshot and the save all walk the list, so a part on the list is walked by every one
of them and no part can be missed in one; within a part, each field is written in each of its methods,
and `tests/test_run_state.gd` checks that every field reaches its data and that a lost day gives back
what was photographed. The parts are `RunHeader` (the seed, the day, the nerves, the
ending, play time), `ResistanceRunState`, `AttemptSpendState` (consumed one-shots, scars, block
arcs), `SettledState`, `RunFacts`, `HintLedger` (the thought-bubble shows), and `PosterState` and `PelicanState`. A part says where the
save puts it (`RunSubState.Slot`): inside the `"state"` snapshot, whose keys a save must all carry,
beside it with a default for absence, or under a key of its own. Readers take the part that owns a
fact through the run's method and ask the part through its own (`run.header().day()`,
`run.attempt_spend().scars()`), since every part's fields are private; code written against a part
takes it as an argument. **The `Sitting` is where the run lives** (`Sitting.take_the_run()`): the sitting outlives the
scene reloads that carry a run on (the day-14 hand-over, a run carried to its checkpoint), and a
held restart hands it a fresh run (`main._restart_run()`), which the boot after starts
(`start_run()`). `main`, the composition root, takes it off the sitting once a boot and hands it,
typed `RunState`, to every reader it builds — the
`City` (which hands it to its `PosterWalls`, which hands each `Building` whether the neighbor was
taken, the one thing `PosterArt` draws from the run), the HUD, the pause and title screens,
`RunSession` and its `TelemetryObserver`, the frame trace and recorder, `DayController`,
`VisitCounter`, the route rig and the scene recipe runtime — so a test hands a reader whichever run
it built. `GameSave` is a node under the `Sitting` (`main` makes it on the first boot), handed the run
on every call that reads or writes one (`write(run, …)`, `try_resume(run)`, `load_in_memory(run)`,
`_file_data(run, …)`, the last a static); the registry's own `run_data()` and `restore_run_data()` are what a save and a
checkpoint carry, so the calendar needs no `GameSave`, and `GameSave` clears the save when `run_ended`
fires. The run is handed per call rather than held; what the save holds (the web flush's page-side
objects, the flushes waiting, the operation ids, its file path) outlives the scene reloads that
free the `main` holding a run, so the `Sitting` is its home and no static holds any of it. A test
builds a `GameSave` at a scratch path and hands it to its boots (`main.use_save()`). The resistance is handed it by
`ResistanceDirector.setup()`, with the parts of the city it reads. **No autoload is the run.** Each test makes a `RunState` of its own and hands it to the part it
tests, to a city (`RunCity`) or to the `Sitting` a booted `main` is handed, so the test runner
puts no run back between suites; the visit counter, under the sitting, holds only the run that
`main` hands it, and holds none otherwise, and then sends nothing. `RunState` is a plain `RefCounted`: the
`Sitting` holds it by reference, it goes when its last holder lets it go, and it reaches nothing in
the scene tree.
**The calendar is `RunCalendar`** (`src/run/run_calendar.gd`, a plain `RefCounted` that `RunState`
builds over the parts and exposes as `run.calendar()`): the day and act, a day's attempt begun
(`begin_day()`, the dawn photograph) and ended (`finish_day()`, the nerve a loss spends and the day
a win moves on to), the mode and the checkpoint a normal run goes back to, where she settled
(`settled_this_act()`), and the day's random streams (`day_rng()`). `DayDirector` is handed it, with
the run's facts and spend, and never the run. `tests/test_run_state.gd` replays a run against a
save written before the parts existed (the fixture `tests/fixtures/run_state_saved_by_main.json`, dumped
on commit e1cc7c7f) and checks every part is on the list.

### `RunFlow`
Not an autoload: a `RefCounted` (`src/run/run_flow.gd`) that `main` builds once per boot, the run's
way through its screens. Its `mode` is the screen in front of the walk — the title, a day brief, the
walk itself, an ordinary day's end, a lost day that spent a normal run's last nerve, day 14 handing
over to the escape, a lost section, the day that ended the run, the ending, the escape's epilogue —
and `continued(raised_in)` answers the one continue every summary screen sends, carrying the mode
the screen was raised in, with the step it leads to (engage the day, start the next attempt, carry
the run to its checkpoint, retry the section, show the ending, go back to the title, reload the
scene) and the mode that leaves. A continue from a screen the run has already left, or with no
screen up, leads nowhere. `DaySummary` sends a tap's continue two frames after the tap, to show the
continue button pressed, and drops it once the screen tapped has been dismissed or replaced since,
so a tap and a key reaching one screen are one continue, whichever screen it is. `main` tells it
each time a screen comes up or a day ends (`DayDirector`'s `DayEnd` picks the screen), carries out
its steps, and records how the boot came to the run (`Opening`: fresh, resumed, carried from a
checkpoint, the escape handed over, resumed or from the flag). **A scene recipe is a configuration
of it** (`author(scene)`, an `AuthoredScene`, which `SceneRecipeRuntime` extends and a test hands
bare): every continue plays the authored scene again, a lost escape section is the scene's to
retry, a won last day hands over to nothing, the city is built on the scene's own map
(`authored_map()`), the scene installs its own walk in place of the plan (the day director is handed
it), and the HUD says none of the control lessons the scene has learned (`lessons_learned()`,
handed to `HUD.configure()`). `main` keeps no recipe of its own: every place an authored scene
differs asks the flow. It starts every walk, a day or a section of the escape alike:
`start(director, spec, restarted)` has the director start it (`DayDirector.start()`, the one
start), which tells it when the walk has begun and when its world stands, and announces it planned
once the director returns. It is where every observer and the view hear a walk begin, the same way
for every spec: `day_started(spec)` once the dawn is photographed and before the world stands,
`world_stood(spec, world, restarted)` as the world stands and before anything is placed in it, and
`day_planned(spec, world)` once it is placed. `main` connects the HUD (its clock's format, its
lessons, yesterday's contact cleared), the page's counter (`VisitCounter`, a day's `began`) and the
developer readout's day line to `day_started`; the run log (`RunSession`) to `world_stood` and
`day_planned`; and the readout's routes and the route rig to `day_planned`. An authored scene's walk
is installed rather than planned, and never announced planned.

### `Sitting`
Not an autoload: a plain `Node` (`src/autoload/sitting.gd`, on the model's layer) that holds what one
sitting keeps across the scene reloads a run makes, the held restart, the day-14 hand-over to the
escape, a run carried on to its checkpoint and a recipe's lost section played again, since
`reload_current_scene()` frees every node `main` built. It holds these facts and is one home: the run
carried over (`carries_the_run_over()`), the title's answer (`controls_word()`), the instant of the last
held restart, which the title's restart guard measures a press against (`restart_requested_at_msec()`), the
desktop frame record's one file (`frame_record_file()`), the run (a `RunState`, which `main`
takes off it once a boot, `take_the_run()` starting one of the sitting's own on its first boot, and hands a fresh one on a held restart, `use_run()`), the ground's composition recipe, read once
per process (`ground_recipe()`), the baked atlas pages and which of them are held (`atlas()`, the one
`AtlasLibrary`, so the pages a boot holds for the process and its loading moments outlive the
reload), the save symbol a reload carries, which
`SaveIndicator.outlive_the_scene()` reparents under it, and the `GameSave`, a child `main` makes
and finds there (the sitting names neither: it is on the model's layer, they are not). Process memory only, never saved itself: only its run is, by the `GameSave`. `main`
takes the one the boot before parked at the tree's root, or builds one as its own child on the
sitting's first boot, parks it at the root just before every reload (`main._park_the_sitting()`),
and hands it to the title (`use_sitting()`), the frame recorder (`setup()`) and the save symbol, its
run to every reader it builds (see "`RunState`"), its recipe to every city it builds (`main._new_city()` calls `City.use_ground_recipe()`), and its library
to everything that acquires a group or draws a region (the city, which hands it on to its
furniture, crowd and events; her; the escape's building and its events; the
screens, which hand it to their buttons and lines; the touch controls; the badge and the save
symbol);
nothing below the composition root fetches it. A test hands its boots a node of its own in place
of the root (`main.use_sitting_home()`), so the boot standing for a reload takes the sitting the
boot before parked there, holding the run the test built where the test hands one (`Sitting.use_run()`).

### `SummaryModel`
Not an autoload: a pure `RefCounted` (`src/run/summary_model.gd`, the domain model) saying what one
summary screen says — a day brief, a day's or a lost section's summary, an ending, the escape's
epilogue — built by `main` from the run, the day's end (`DayEnd`, which carries the loss's own
sentence and the way out) and `Texts`. `DaySummary` only renders it, breaking its prose between
sentences to each label's width, and sends back the `RunFlow` mode it was raised in with its
continue. It is also the one place the run's standing (the day of fourteen, the nerves as stars)
and the resistance tally are worded; the pause screen reads `standing_line()`.

### `DayDirector`
Not an autoload: a `RefCounted` (`src/run/day_director.gd`, the run flow) that `main` builds for the
world as it stands when a walk starts or ends, and a test builds over whatever world it has.
**`start(spec, started, stood)` is the one start**, for the fourteen days, an authored scene's day
and both sections of the escape, in one order: the spec to the clock; the dawn photograph where the
spec takes one; `started` called; the spec's world asked for, and `stood` called with it; the city
dressed for the day where the world
is one (its repaint and closures, the act, the night); the events planned (`EventManager.start_day()`)
and, in a city, the street trees refreshed and a handed-in walk tinted; the resistance's day where
the spec runs it, or an authored scene installing itself instead; the events streamed round her
start, the crowd at the spec's density, her and the baby put down, the baby asleep where the spec
says so; and the clock — drawing every random stream from the run's seed. `started` and `stood` are
the run flow's, which announces the walk at those two moments (`RunFlow.day_started`,
`world_stood`) and announces it planned once `start()` returns. What
differs between walks is the spec's settings (`DaySpec.photographs_the_dawn()`,
`runs_the_resistance()`, `starts_with_the_baby_asleep()`, `start_point()` and the rest), never a
question of which walk it is. The world comes from a `DayWorldSource` it is handed
(`src/day/day_world_source.gd`, which `main` implements): asked to stand a spec's world, it answers
a `DayWorld` (`src/day/day_world.gd`) — the map of the ground she walks, its events, her and the
baby in it, where she is
put down and facing which way, the city's parts where the world is one (its map, today's streets, its
crowd, its poster walls and what dresses it for the day, `CityDressing`; an authored scene is handed
the same world and installs itself into it), the
walk's own random stream where it has one (the building's), and what the walk is won at in it: the
map her front door is on for a walk home, the ways out of the city for the escape's. The director
hands those on, the ways out to the spec and her and the home's map to the day's clock
(`DayController.use_the_walk()`), so a source only stands a world. `finish_day(result)` ends it:
the won last night's fire, the cause (`LossCause`), the charges still running closed, `day_ended`, and for an
ordinary day the calendar's move. It returns a `DayEnd`; the save and the summary screen are
`main`'s. `finish_day()` requires only the clock and the run, since the escape's building has no
city, crowd or resistance, and reads the events, the crowd, player and baby where there are some. It
calls no observer: every observer and the view hear the walk from `RunFlow`. It is handed
the run's parts rather than reading them off a global.

### `VisitCounter`
Sends anonymous GoatCounter events for how far a run gets, and what a day actually ended on and
met — see docs/TELEMETRY.md, "The page counts visits" for the full event list. Only listens: every
method answers the run flow's `day_started` (a walk begun, its day read off the spec; `main` hands
it each boot's flow, `listen_to_the_flow()`) or an `EventBus` signal — `run_begun`, `day_ended`
(which carries what ended the day), `run_restarted`, `run_ended`, the resistance's own `resistance_contact_available`/
`resistance_step_completed`/`_step_failed`/`_mark_seen`, `event_sighted`, `event_lit_unmet`,
`city_gone_dark`, `pursuit_warned`/`pursuit_began`/`pursuit_caught`/`pursuit_cut_short`/`pursuit_ended`, `poster_torn`, `poster_pursuit_sent`, `passer_by_taken`,
`player_detained`, `escape_begun`/`escape_city_entered`/`escape_lost`/`escape_out`,
`tutorial_place_entered` (the places of day 2's route, told by `DayController`), `controls_chosen`, `run_mode_chosen` and `went_back_to_a_checkpoint` — decides nothing and writes nothing back. Sends only on a released web build
with `?debug=1` unasked and `window.goatcounter.count` actually present — `GoatCounterOutbox.may_ever_send()` and `send()`'s `present` are the gate, and
`tests/test_visit_counter.gd` drives its truth table through them and the event names through a bus
the counter is handed with `listen(bus)`, and what reaches the page through the outbox it is handed
with `send_through(outbox, platform)`.

## WorldMap

The city and the building implement one map interface, `WorldMap` (`src/world/world_map.gd`):
`CityMap` is the city's, `InteriorMapPlan` the building's. Everything that stands in a world is
handed its map by whoever builds it, never fetches it — the event manager and each event, the
navigator, the stroller and the run log — and asks it every question about the ground: which tile a
point is on, whether a mover may stand there (`passable()`), whether a line is clear
(`clear_line()`), whether a wall keeps a field from her (`wall_between()`), the list every mover's move for the tick stands on (`moves`, a `ProposedMoves`
of `MoveProposal`s, each proposed, checked by its mover and then committed) and the pass over it a
crowd body gives way through (`separation`, a `SeparationPass`), what the ground does to her walk
(`slope_dir_at()`, the building's flights), and the street questions, which a map with no streets answers
"no street here". The line walk, the wall's depth, the blocked record and the tile conversions are
written once in `WorldMap`, over each map's own answer about its ground. A rig with no world stands
an event on open ground (`WorldMap.open_ground()`), where nothing is walled and every way is
straight; nothing asks whether it has a map. **The map names nothing of the world**: the way round
is the navigator's (`Navigator`, over a map, which whoever builds a world builds and hands on: the
city holds its own, `City.navigator()`, `SimulationBuilder` hands it to the events and the crowd and
`main` to the resistance; the building holds its own, `InteriorScene.navigator()`, which `main` hands
to the builder as it hands the city's), and what is drawn in the world is the world's
(`WorldContext`, handed to the event manager in the surroundings it is made over,
`EventSurroundings.drawn_in()`, which every event it makes is set up in). Which world a day spec
is walked in is the run flow's choice (`main`), which hands that world's map down.

**How the streets are laid out is one object's, `StreetLattice`** (`src/city/street_lattice.gd`), built
from the city's sizes, `CitySizes` (`src/city/city_sizes.gd`): a block's width and depth, a tile's size inside it, the
sidewalk's and the road's width of each direction, which the tiles of a street share out, what a building needs, and how far its roof is drawn over the sidewalk.
Their defaults are `Tuning`'s; a run's own are its configuration's (`RunConfig.city_sizes()`, `docs/CITY.md`, "The sizes
are settings"). `main` makes the run's lattice of them and hands it to the generator, which builds the map on it,
and to the catalogue, whose rows' reaches are read against a street's width. Whoever has a map asks
`WorldMap.lattice()`, null on a map with no streets; a helper with no map is handed the lattice, or the one
`StreetSection` it needs. Nothing else reads those numbers (`tools/check_lattice_readers.py`), so
the streets up the screen and the streets across it may differ in width. A suite stands on
`Lattices.game()`, on a lattice whose two directions differ or on one whose tiles across a street are not 32 px
(`Lattices.the_players_streets()`, `tests/lattices.gd`).

**Where every tile lies in px is one object's, `TileGrid`** (`src/tile_grid.gd`, data layer): the columns along x and the
rows along y, each a `TileAxis` (`src/tile_axis.gd`) of tile sizes that repeat. Each `StreetSection` holds its own axis,
the `StreetLattice` joins the two (`StreetLattice.grid()`) and `WorldMap.grid()` hands the map's out, the even grid of
`Tuning.TILE_SIZE` px on a map with no streets. A reader asks `world_to_tile()`, `tile_to_world()` or the grid, and none
divides a place by the tile's size or multiplies a tile's number by it (`tools/check_tile_arithmetic.py`); what a body
closes (`GroundShape.tiles_under()`) is asked of the grid it is handed.

**How a length up the screen counts beside one across it is one object's, `GroundRule`** (`src/ground_rule.gd`, data
layer): made once from the run's configuration (`RunConfig.ground_rule()`, `--up-the-screen`), held by the
`StreetLattice` the composition root builds and handed out by the map (`WorldMap.ground_rule()`; the building's map,
which has no streets, is handed it by `main`). A reader names what its length is of, `travel()` for what a mover
covers, `reach()` for how far a reach goes and `drawn()` for a shape that matches a picture, and asks the `UnshortenedGround`
it gets. `Stroller`, `WalkPlan` and `EventDirector.is_under_way()` ask the first and `CarTurn` the third; every other length under `src/` is a vector's own, and
`tools/check_ground_lengths.py` lists each file that still has to ask, with its step, and each length that stays the
screen's, with its reason.

**The city's fixtures are one object's, `CityFixtures`** (`src/city/city_fixtures.gd`, model layer), a `Fixture`
(`src/city/fixture.gd`, data layer) for each, the street trees, the crossings' lamps and the main road's two kinds of light (a precinct's posts are in the map's
own record). The map lays it once when
it is finished (`CityMap.lay_fixtures()`, called by the generator, by `CityMap.restored()` and by the scene recipes' city
builder after it changes the trees) and `WorldMap.fixtures()` hands it out, one that holds nothing on a map that is no city.
It asks each placer once (`StreetTrees.planted()`, `StreetFixturePlan.laid_on()`) for the kinds it is told to lay, the game's
own (`FixtureKinds.laid()`) or the ones a suite or a probe hands to `lay_fixtures()`, and no reader asks a placer.
A street fixture's sizes and pictures are one row of `FixtureKinds` (data layer), which its placer sites it by and its
`FixtureSprite` (world layer) draws it by; a fixture in a junction's box says it is on no street. Whether a standing body reaches over a lamp's foot is asked of it in px (`has_a_foot_under()`),
by `FixtureGroundRule` (model layer) alone, which the day's placement asks of every plan and the resistance's
director asks of the van it stands for a task. Its lists and sets are read-only, so a
reader that takes something out of one duplicates it, and a copy of a map shares it.

**Whether the street lamps are lit, and how strong their light on the ground is, is one object's,
`StreetLamps`** (`src/city/street_lamps.gd`, world layer). The city holds it, tells it the day's light
(`City.set_daylight()`) and connects every lamp's sprite to its `glowing` signal; `Blackout` is handed it
through the world (`CityDressing.street_lamps()`) and cuts and restores its power. It speaks only on a
change, so a lamp is drawn again only when it comes on or goes out, and a stronger light is a `modulate`.
Every lamp's glass and light (`LampShine`) share two materials, which the boot draws once with the other canvas
shaders (`main._warm_the_canvas_shaders()`), and a fixture whose row has no light has neither.

## WorldContext

`Baby` never learns what a tile or an event is. It asks a `WorldContext` four questions —
`sleepiness_multiplier()`, `decay_multiplier()`, `is_alley()`, `excitement_sources_at()` — and that
is the entire surface between the meters and the world. Whether a point is calm ground at all is
the map's question (`CityMap.is_calm_zone()`), asked by the run log and the debug readout.
The debug world answers with hand-placed test data; the generated
city and the event manager answer for real. **No world sums its events itself**: it is handed the
sets of things that charge her (`WorldContext.use_excitement_sources()`, by whoever stands its
simulation, `SimulationBuilder`; each an `ExcitementSources` in the world layer) — the manager's events (`EventSources`) and the crowd's walkers and cars
(`CrowdSources`) — and `WorldContext.excitement_sources_at()` hands the baby every set's pairs, the
door rule stated once (`ExcitementSources.all_at()`). The world names no event and no crowd, so it
depends on nothing above it. `InteriorScene` (the escape's building) is a third implementor: its
set is the day's own `EventManager`'s, run on the building's map, it has no crowd, and its basement
gives no decay back. `WorldContext` is also the world's own service to what stands in it: the draw layers a node is
added on (`add_entity()`), a bang from outside the walls (`bang_outside()`) and what its ground does
to her each frame (`process_player()`, the building's doors and light), which the run flow asks of
the world she walks. `main` hands her the world she walks
(`Baby.set_world()`) each time it puts her into one. Adding an event type therefore never touches
the meter code, and the meters can be unit-tested against a fake world.

## Excitement aggregation

`Baby` does not know about event types. Each frame it asks the world for every source contributing
at her position, as `[source, contribution]` pairs, sums them, and hands each source its exact
share of what landed (`ExcitementSource.accumulate_landed()`). Every source is an
`ExcitementSource`, composed by its body — an `EventInstance` as `EventExcitement`, a `CrowdAgent`
as `CrowdExcitement` — which keeps once what the two have in common: the ledger and its window, the
walls, what she is doing, the cached present rate, the projection of the next five seconds and the
caret's strength. A type states only its own field, reach, course, clock and lethal course:

```gdscript
# ExcitementSource: the present rate for every kind of source (behind a cache for a kind that
# keeps one, as an event does on its age)
func contribution_at(at: Vector2) -> float:
	var field := _field(at)  # the type's own field, no wall asked
	if field > 0.0 and _walled_off_now(body.global_position, at):
		return 0.0
	return field
```

`EventInstance.field_at()` implements the falloff from `docs/MECHANICS.md` and applies the
telegraph fraction if the instance is still in its telegraph phase; `EventExcitement` caches its
rate on the instance's age. Adding an event type never requires touching `Baby`. The halo
(`ExcitementHalo`) is handed the same sets and reads each source's ledger back for the rims and
its projection for the carets; a set leaves out, before it is asked, a source that could answer
nothing to either (`ExcitementSources.every_source_with_anything_for()`).

The scan is linear. An earlier draft of this document called for a uniform spatial hash;
the day's live event count never grows past a few dozen, so a hash would have been more
code and more ways to be wrong in exchange for nothing measurable. Revisit if an act ever
wants hundreds of sources.

A far source is cheap in the scan without one. An event further from her than
`EventDef.silent_beyond()` answers zero before its intensity, speed or shape is read, and the crowd's
half skips a body past `CrowdSources.silent_beyond()` without calling into it. Each is a distance no
field can reach past, at any speed or heading, so the sums are the same to the last bit. Two kinds of
event are exempt and always work the field out: a flock, whose birds stand away from the node, and
an instance that is leaving (a guard walking away from his barrier), whose band stands away from it.

The projection leaves a far source out by the same distances: where she and it, each on its present
course, never come within it of each other in the five seconds, every sample would be zero, so none
is taken (`ExcitementSource.expected_gross_at()`), though the pair may be close enough to matter if
one of them turned. An event and a crowd body each state theirs for this
(`_projection_silent_squared()`), an event the same one its present rate reads.

## Determinism

Two independent RNG streams, both derived from `run_seed`:

- `RNG_CITY = RNG(run_seed)` — used once, at run start, for layout.
- `RNG_DAY = RNG(hash(run_seed, day_index))` — re-created every day for event selection.

Nothing gameplay-relevant may use the global `randi()`. A day replayed with the same seed
and day index produces the identical event set — required for the "learn the run" design.

Cosmetic-only randomness (leaf flutter, NPC idle animation) may use the global RNG, and is
kept strictly out of anything that touches the meters.

**Which events a street holds, and where, is the seed's, and so are the yes-or-no decisions about
when something comes.** The dawn's plan, a unit's draw as she comes near and the streaming read her
position and no camera. The fire counted as seen, a vehicle stopping and its men's raised hands, a
charger's warning, the checkpoint guard stepping out, a pursuer setting off, the director sending or
holding a row, lesson 3's dog walker, day 13's task guard, the chalk mark noticed, the poster crews
and where a thing is placed out of sight are decided against `VisibleView`, which `EventManager`
tells each tick from its `ViewFocus`: the place her camera held right after its own physics step
(`CameraTickPlace`, `StrollerViewFocus`). The engine takes the camera's smoothing on the tick with
its physics interpolation on, so that place is the tick's own and agrees across runs on every tick;
the drawn frames then overwrite the camera's own place with one between two ticks by the frame's
wall-clock timing, which no decision reads. The picture keeps the eased, interpolated camera, which is
drawn on the line through the last two ticks' places, up to about one and a half ticks of the camera's
travel past the earlier one. So the view a decision read stands that far from the picture, and placing a
thing out of sight and asking whether a point is on the view grow the view by a margin that follows how
far the camera travelled on its last tick (`ViewFocus.margin()`, `VisibleView.margin_after()`,
`VisibleView.placement_view()`): 1.5 times that travel plus twice how much it grew on the tick (a camera that
speeds up outruns the last tick's travel), and 6.5 px, the look-ahead's first step from rest, which also
covers an ease's first step from a standing camera at a checkpoint's distances.
A walk's margin is about 13 px, a run's about 18 and an ease's several times that. It is measured on every drawn
frame, with the camera moved inside the tick as the game's events move it, of a walk, a run, a reversal, dodges
every nine and every three ticks, the ease onto a hut and its release with her standing and running, a
checkpoint's moves at its own distances, and a day's start (`tests/test_camera_view_gap.gd`,
which fails a margin the camera outruns). The events run after her in the tick, once her camera's place
is held, so what they decide reads the place of that tick; the day's own step (`main`, with the
resistance), which runs before her, reads the view the events were told on the tick before. Two runs of a
day compare equal on every tick with their drawn frames put out of step on purpose
(`tests/test_repeatable_day.gd`).

## A device that falls behind

**A frame runs two physics ticks at most** (`physics/common/max_physics_steps_per_frame` in
`project.godot`), so real time is held down to fifteen frames a second and below that the world slows
down. Without the bound a tick that costs more than its thirtieth of a second makes every frame owe more
ticks than the last, and she is seen to jump by all of them (inbox #2808).

**Every second promised to her is counted on the world's time**: a tick's delta, or a frame's, which
the engine shortens by the ticks it leaves out, as it does for tweens and scene timers. So a
badge's warning, a line on the HUD, a fade, the opening shot and the day's clock slow down together.
What reads the machine's clock (`Time`) is what belongs to the person or the device and not to the
world: the timing of a press, the title's restart guard, the return window, the save's flush, the
work budgets, the frame record and the run log's `frame` and `spike` lines. A movie (`--fixed-fps`) is not bounded, since its frames are of one
length. A rig's `--after N` counts the same seconds of the world, and on a machine drawing fewer than
fifteen frames a second it takes longer to reach them, against the rig's own wall-clock limit.

## Rendering / 2.5D

- **One list of draw layers for both worlds**, `DrawLayer` (`src/world/draw_layer.gd`), from the
  bottom: the ground, the building's walls and the city's bridge, the building's
  doors, the street lamps' light on the ground, marks on the ground, the halo, the shadows drawn from the shadow page, the entities, what of
  the city's edge hangs over the street (the tunnel's front and dark, the bridge's towers), a figure warning and every
  mark over the street, the building's chandeliers, and the debug view. It is the only place a `z_index` is written
  (`tests/test_draw_layers.gd` reads `src/` and `scenes/` for any other). A world holds a node per
  layer it draws on (`WorldLayers`) and adds what it is handed through `add_entity(node, layer)`
  (`WorldContext`), `ENTITIES` unless another is named; the city's are `city.tscn`'s `Buildings`
  and `Entities`, both y-sorted, and the building's are its own. Whatever is not a world's own —
  the halo, a lamp's light, the debug view, the warning roadblock guard, a caret raised over something that hangs over
  the street — asks `DrawLayer.draw_on()` for its layer.
  Everything that stands on the ground goes in `ENTITIES`. **A city building is an entity like any
  other**, walls and roof in one, its feet the south edge of its lot: whatever stands beside or
  behind it is under it and whatever stands in front of its wall is over it. The marks that warn are
  drawn on `WARNING`, over the buildings; what of the world's frame hangs over the street says what it covers
  (`Overhangs`, `WorldContext.overhangs()`), and the caret over a car or an event there is drawn on a node of its own on
  that layer (`MarkNode`). See docs/CITY.md, "Rendering".
- **A footprint longer than a tile is drawn as slices**, each a node standing at its own feet
  (`DrawLayer.slice_feet()`, `DrawLayer.add_slices()`), so a run going away from the camera sorts
  slice by slice against her: an event's spread (`SpreadLook.Slice`, the roadblock's band among
  them) along its solid footprint, a protest or a firefight one figure a slice, a wide scene one
  tile of its run a slice, each drawing its band of the picture, what fills a closed street that runs across the screen one
  trestle, sign, cone or heap a slice at that thing's own feet (`StreetFilling.Picture.pieces()`), the barricades beside a burst
  water main cut the same way (`StreetFilling.one_under_the_other()`), a park's
  fence panel by panel, post to post, and day 12's cordon tape one
  tile-long stretch a slice. Broadside a slice stands at the middle of its share;
  end-on at its near end, the last exactly on the run's end, so a post there shares its feet.
- Ground: freeable `SceneryRegion` children of `SceneryGround`, fed by `GroundTiles`,
  which is the only place that decides which
  tile a cell gets. A region draws each tile's picture into the rectangle the map's grid gives the
  tile (`TileGrid`, so a street's tiles may be wider or deeper than a block's 32 px), by what the
  source is (`GroundPieces`, which has a row for every source): a floor repeats by its place in the
  city and is cut at the tile's rectangle (`RectCut`), an edge (the sea wall, the fence) lies flush on its side
  with the floor beside it, and a mark (a tile of grass) lies unscaled on the rectangle's middle over its floor.
  What lies on the floors is `GroundPaving`'s, one made for each painting of the city: it works out from the
  lattice's px what lies over a whole junction, street beside a block, alley or park, once, and lays the part over a tile
  on the tile's region (`SceneryRegion.put()`), so a region needs nothing of the one beside it. `GroundKit` is
  the table of the modelled pictures. `GroundSheet` says where each picture lies on the composed sheet. Source ids in
  `assets/ground_tileset.tres` are `ground_tiles.gd`'s, which mirrors them by hand; the modelled pictures that lie on a
  floor have sources of their own from `GroundKit.FIRST_SOURCE` up, added when the sheet is built.
  Each source names its picture's region on the baked `ground` page instead of holding a texture,
  and `GroundLayers` puts the page's pictures, the grass it composes and the tinted curbs on one sheet the `TileSet`
  holds. A picture the page does not carry is a `push_error` naming it. Grass atlas
  coordinates vary deterministically by seed and cell; the selected source and gameplay geometry
  remain the map's own.
- `SceneryResidency` prepares the view plus an offscreen margin and frees distant ground,
  water, shadow and decal chunks beyond a wider boundary. Buildings keep their identity,
  collision and poster-frontage facts; window patterns, roof layers and retained drawing are
  reconstructed from fixed seeds and current state on return. A building frees its roof
  objects, which are its children, and their rotors on eviction and stands them at their feet on
  its roof again on return. Props and closure markers retain
  placement facts and release renderer commands. The residency asks each of them through the
  `SceneryResidence` it is composed of, since a building, the home door and a scenery sprite
  share no class below `Node2D`. Shared atlas pages and ground composition stay
  at loading moments. `SceneryGround.Mode`, set by `--ground-mode`, schedules an off-screen
  ground region inside the soft CPU budget, which each frame applies afresh to what the last
  one left: mode 1 prepares every needed region whole in its frame, as many as the
  budget allows; mode 2, the default, at most one whole region a frame, the rest waiting; mode 3 advances
  each region at most one quadrant of four by four tiles per process frame, its incomplete regions separately owned until complete and paused
  between the load and retention boundaries. State edits and leaving retention cancel them.
  In every mode the safety guard completes a region synchronously. The camera's transformed viewport determines coverage, including rotation
  and overview; lifecycle relocations prepare their destination before play. A city clock drives
  the harbor's water, which every resident water surface draws from, and restores
  returning roof animation phases.
- Buildings: `StaticBody2D` whose collision is the whole lot, plus a `_draw()` that
  assembles that same lot out of 32px tiles — a front wall (the southern `Building.height()` px) and a
  roof (the remainder), whose far edge alone is drawn past the lot, a little over a sidewalk behind it
  (`Building.reach_over_the_sidewalk()`, docs/CITY.md, "Rendering"). Fitting the mass inside the lot keeps extrusions off the *ground* she
  walks on, which is not the same as keeping them off *her* — see the layer note above. A taller building therefore shows more wall and less roof, which is
  what an oblique view of a taller building should look like.
- Building heights are quantised to whole tiles, because a tiled facade cannot honour a
  float height without stretching a tile. `Building` clamps the requested height itself, so
  a caller cannot ask for a wall that eats the roof.
- Fills are authored near-white and drawn with the variant colour as `draw_texture`'s
  modulate; windows, plinth and parapets are overlays drawn at full colour on top. One set
  of assets therefore covers every building colour.
- The player's `position` is the *feet*, and drawing is offset upward from there. This
  keeps y-sort and collision consistent. `Sprites.draw_standing()` is the single place that
  rule is written down; everything that stands on the ground goes through it, and its shadow is a `GroundShadow` child drawn from the shadow page wherever it is a long shadow
  rendered from a model (the crowd, a park's people, the main road's traffic lights, the street lamps, the policeman on foot, day 12's cordon officers with him, the robber, the guard, and the police car) or a level oval (her, the pram, the props, the closure cause lying across the street, the other events) or the polygon
  `GroundShape.shadow_outline()` gives, filled inside its own drawing, where it is a capsule or a
  rectangle and under `--polygon-shadows`.
- A single `Camera2D` on the player, with `position_smoothing_enabled` and a small
  look-ahead in the movement direction, longer straight up the screen than down it by a grown figure's
  height (`Stroller.lead_for()`), since what comes down the screen is seen whole that much later; that
  further reach eases in more slowly than the rest (`CAMERA_UP_REACH_EASE`), to keep a turn soft. The
  smoothing and the eases are worked from her walking speed (`Stroller.CAMERA_SMOOTHING`,
  `CAMERA_LOOK_AHEAD_EASE`): from her first steps the view stands 28 px ahead of her sideways and 14 down the
  screen, up it that much further still, and a turn swings it over in the same ground, whatever her pace. The
  longer she keeps going one way, the further the lead reaches that way (`LeadGrowth`, which `Stroller`
  tells her way on every tick): how far is `Tuning`'s, or `--lead-grows`', handed by `main` from
  `RunConfig`, and how soon is worked from her walk too. The distance past which things are taken away
  (`Tuning.OUT_OF_SIGHT`) is derived from the
  view's size, the leads, the longest the growing one may be asked for, and the shake, so a longer lead
  moves it; whatever asks where her view can come to asks `Stroller.longest_lead_for()`. A run with no screen, or one given `--steady-camera`,
  has neither smoothing nor physics interpolation on it (`Stroller.use_a_steady_camera()`,
  handed by `main` from `RunConfig` and the platform); a scene recipe's headless walk asks for both
  back, since its observations read the picture. The steady camera has smoothing off, so it needs no
  switch before it enters the tree, which a camera with smoothing on and interpolation off would: the
  decisions read the place her camera held on the tick (`CameraTickPlace`), which a screen's eased
  camera and the steady one agree on.

## Testing

`tools/test.sh` runs `tests/tests.tscn` headless. It is run as a *scene*, not via
`--script`: `--script` replaces the main loop, which skips the autoloads, and every test
needs `Tuning`. The runner loads every `tests/test_*.gd`, calls its `run(t)`, and exits
non-zero on any failure. After each suite it compares the shared state (`InputMap` and the
actions `Input` holds pressed, the autoloads' variables, those of each part an autoload holds, and their signal connections, every `static var`
under `src/`) with what it was before, and a suite that left any of it changed fails, naming the
field with its value before and after (`tests/shared_state.gd`). Before the first suite it loads
every script under `src/` and ends the run, naming each, when one does not compile; `tools/test.sh`
kills a process whose log passes 50 MB.

- `test_meters.gd` — falloff shape, the telegraph fairness contract, and every meter rule
  in docs/MECHANICS.md, driven at a fixed timestep against a fake world.
- `test_generator.gd` — 200 seeds: connectivity, park count/spread, home-to-park distance,
  exact building coverage, and route redundancy under street closures.
- `test_power_station.gd` — the power station across a spread of seeds: exactly one, outside the
  home's region, its door a reasonable walk away on a real street, and reachable on its day only
  through a region door with that day's walls, seals and closures in place; and the station's
  hall lit only on the last night.
- `test_precinct_posts.gd` — a generated map's precinct posts: every gap in a row narrower than her
  body, and a post's tile closed to a pursuer's step, the walk field and the reachability grid.
- `test_monument_footing.gd` — a quiet square's statue or fountain: its body is its base's footing
  circle, covers exactly the footing tiles the map records, and stops her real rig from every side
  while she walks past beside it.
- `test_ground_floor.gd` — what a front shows behind another house, on buildings set up by hand: nothing
  under that house's roof, a door, a shop, a portico and a fire escape only in the open, and the roof in
  front carried up the wall; that a house is the same each time it is built, and that her block has no fire escape.
- `test_events_catalogue.gd` — the catalogue's own static contract, asked of the rows alone:
  the telegraph fairness contract, a spread body fitting its ground, one picture and one badge
  silhouette per row.
- `test_events_solid.gd` — anything that stands still is solid, and a lethal thing can still be
  reached.
- `test_events_costs.gd` — what a row costs her: running answers only what follows her, nothing
  is cheaper to walk through than around, and the rows free on purpose are named.
- `test_events_emission.gd` — a row's field asked of the row alone: its pulse and a two-part
  field's core.
- `test_events_scheduler.gd` — the dawn's plan on a real city: determinism, one-shot
  consumption, the usable-park rule and what a planned day holds.
- `test_repeatable_day.gd` — day 8 walked twice on real frames by the route rig: her place and
  every event's place agree on every tick, through the first thing sent in while she walks.
- `test_events_placement.gd` — placement by role: walls off the routes, friction on them, and a
  route's junctions and own sidewalk left clear.
- `test_events_fire.gd` — day 3's fire, sited by the director from her walk.
- `test_events_chat.gd` — a detainer's hold and what it charges by the baby's state.
- `test_events_scenery.gd` — rows that move on their own: a flock as birds, a mobile row on its
  path, a crouching row that holds still until it bolts.
- `test_events_pursuit.gd` — the chase on a rig that accelerates: the three answers she can
  give, a pursuer kept waiting, and one stopped by a wall.
- `test_in_view_rule.gd` — `InViewRule` over a fake of the pictures' boxes, and
- `test_placement_pictures.gd` — the boxes `PlacementPictures` answers for plans built on drawn
  streets.
- `test_event_manager.gd` — the manager over drawn streets, with plans of the case's own:
  retirement, successors, summed excitement, streaming. Its header says which cases stand it on
  the generated map (a day started through it) or in a city (the city's own dawn), and why: an
  instance freed but left in the list and a successor spawned but never tracked are invisible to a
  data-level test of one part, so the manager is real.
- `test_event_manager_units.gd` — the manager over a generated map, the day's units drawn as she
  comes near them: a unit draws before the streaming looks at its ground, a beat her walk lays
  stands in a unit before it draws (the one case in a city, for the blank walls a crew pastes),
  what the resistance swaps in or takes away draws the units round it first, and a day started
  twice or walked two ways draws the same units. Its header gives the reason it plans a day on a
  generated map: each rule is the order of two parts the manager owns.
- `test_walk_siting.gd` — the siting that lays the rows her walk places, over stand-ins for the
  route tree, the locations and the judge: the nearest free location on her branch, a
  unit's that has not drawn first (a location still open), takes a beat which the location then holds, a placed beat gives its
  location back only once it has another, a row a mark rigs takes the nearest free location
  straight ahead of her and out of her view, a mast near the mark and the fire lit at dusk take the
  first location offered; and
  `test_sited_ground.gd`, the tiles a row her walk lays may stand on.
- `test_blocks.gd` — block purposes and arcs: arcs only move forward, enough calm survives
  the whole run, a cause only fires where its arc expects it, and — the one that matters —
  pushing every block to the end of its arc moves no walkable tile.
- `test_crowd_traffic.gd`, `test_crowd_field.gd` and `test_crowd_streets.gd` (cases in `crowd_rig.gd`) — the crowd against a real city: population per act, determinism, agents
  staying on the right surface through a corner, and the emergent noise floor (a busy street
  never lets the meter fall; a back street does; a park is out of earshot).
- `test_tuning_fairness.gd` — the traffic, signal and return-patrol contracts over `Tuning`'s numbers.
- `test_tuning_fairness_table_64.gd`, `_96.gd` and `_128.gd` — the traffic contract asked of a car's own way at a
  table of places beside and in front of her, straight on and committed to turns, one suite a road width
  (`way_table_rig.gd`); they and `test_tuning_fairness.gd` let their cars go on `pull_off_rig.gd` (helpers the
  runner does not load).
- `test_vehicle_footprint.gd` — a vehicle's ground: one rectangle on the ground, asked point by point at every heading, and held to
  the pictures' length and width
- `test_car_before_a_shut_road.gd` — no car stands for good before a road shut close past a junction, or comes over a curb turning round there
- `test_event_car_past_the_curb.gd` — the patrol car and the fire truck go past her at the curb, touch her nowhere, and never wait there for good
- `test_lane_berth.gd` — how a car steers over for somebody at the curb, and back, and how far a wide one may
- `test_long_turn.gd` — the four turns of a vehicle longer than a road is wide, with no part of it over a sidewalk
- `test_road_share.gd` — how far an event's long car gets before one of the crowd's, and whose a junction is
- `test_long_car_in_traffic.gd` — the fire truck among the crowd's cars: behind them, at a junction's line and through it
- `test_car_past_the_curb.gd` — every car goes on past somebody who stands still at the curb of a crosswalk and touches her nowhere
- `test_vehicle_touch.gd` — how soon she could be where a vehicle goes past her, held against her walking there, and when she
  stays clear of all it could drive over
- `test_way_past_her.gd` — how fast a vehicle may go past her on its way, where it holds, and when it may set off
- `test_way_past_her_unchanged.gd` — the same answers to the bit as the question's meaning with nothing worked out beforehand
  (`fixtures/way_past_her_reference.gd`), over cases drawn from a seed
- `test_car_strike.gd` — the strike box in front of a car, and its straight way worked out against the box asked
  along it.
- `test_acts.gd` — act gating, protest growth, scar persistence, and walkability under
  accumulated street closures.
- `test_masts.gd` — the loudspeaker masts: fixed sites from `Tuning.MAST_FIRST_DAY`, none
  reaching the doorstep or a calm interior, the field's own edge, the shared broadcast clock,
  silencing one or all for the rest of the day, and a queued mast kept out of a planned lethal
  field.
- `test_day_loop.gd` — the two phases, all four day outcomes, nerves, ending selection.
- `booted_main.gd` — a helper the runner does not load, shared by the suites that boot the real
  `scenes/main.tscn`: it hands each boot a save at a scratch path, lets real frames pass until she
  stands in a world (everything after her is built in the same frame), finds what `main` built by
  the names it gives (`City`, `Interior`, `Day`, `Resistance`, `Entities/Stroller` and her `Baby`,
  the screens), and presses the title and the summary through the viewport. `main` has no public
  read surface: no game class reads anything back off the composition root, so a suite reads its
  tree rather than a query only tests would call. A boot handed `maps` builds its cities on what
  that source returns (`main.use_city_maps()`) rather than generating them.
- `test_start_times.gd` — the page's line of start seconds on a fake page
  (`start_times_page_fake.gd`, a helper the runner does not load): the word that asks, the two
  moments, the line and the saved file.
- `lattices.gd` — a helper the runner does not load: the street lattices a suite stands its ground on, the
  game's and one whose streets up the screen are a tile wider than those across it.
- `city_map_cache.gd` — a helper the runner does not load: each seed's city generated once per test
  process and kept, every caller handed its own `CityMap.copy()` of it, so the rigs that build the
  same seed's city again and again generate it once and nothing one suite does to its map reaches
  another. Its `source()` is what a booted suite hands `booted_main.gd`'s `boot()`.
- `test_resistance_*.gd` — the resistance subquest, one suite per subject over the shared rig in
  `resistance_rig.gd` (a helper the runner does not load), which can build a test's city in a run of
  its own and read what the director put in the street from the street (`steps`, `traps`,
  `reach_contacts`, `reach_marks`, `reach_narrow`, `reach_relocated`, `sent_places`, `crossing`,
  `replacement`, `placement_kinds`, `arrow` and `alley_siting` do; `reach_narrow` (through the
  rig's circle), `reach_relocated` and `sent_places` read the day's obstruction (`ResistanceReads.day_reachability()`) and
  the way home over it from `ReachabilityGrid`, in `tests/resistance_reads.gd` with the red arrow's
  tip and what stands under it): `steps` (the step table, touch-completion, a
  task activated the same day its mark is touched, the seeded dawn draws, an expiring step, a
  finished task shown by the world and the sabotage putting the city's masts out once she has
  walked away), `replacement` (an unseen mark moving to an alley she comes near), `alley_siting`
  (where a mark and its guard stand, asked of the director's public draws), `traps` (a task riding
  on a look-alike, and the robber or
  guard set on her from off screen), `placement_kinds` (the four placement kinds a perform step
  may use, each task's own site, a day built in its order), `arrow` (the red
  arrow: what it points at, chosen and swept by the director's ticks), `crossing` (day 9's door
  done by crossing it), `reach_marks`, `reach_contacts`, `reach_relocated` and `reach_narrow`
  (every mark and contact placed where she can reach it) and `sent_places` (whatever contact
  stands on days 6 to 13, a mark moved near her, a mast the arrow moves the contact to and a
  look-alike it rides onto: inside the ground drawn round her, with a way from home whose
  ground has drawn, or, for day 8's burnt building when no sidewalk below its door can be reached,
  on the facade with nothing asked).
- `test_destination_drawing.gd` — on every task day, the mark on offer draws its chalk and keeps
  its touched picture once read, and the task's destination draws none, untouched or done, while
  the red arrow ends on it.
- `test_blackout.gd` — the last night's blackout over the parts `Blackout` is handed (a map,
  buildings, signals, street lamps, the run's resistance and a fake event manager), no city built: nothing off
  without the sabotage or beside the station, every window, light, lamp and mast told off in one call
  past the distance, dark for as long as the sabotage stands and lit again on a retry, and the
  escape's blackout dark from its first frame. What the switched parts do dark is theirs:
  `test_traffic_light.gd` (a signal head in its dark picture), `test_traffic_signals.gd` (a dark junction
  left to the box rule), `test_fixture_sprite.gd` (a lamp's lit and dark pictures, its glass and light, and a kind with none) and
  `test_crowd_streets.gd` (the dark spine still carrying its traffic, on a real city and crowd).
- `test_street_lamps.gd` — whether the street lamps are lit and how strong their light is
  (`StreetLamps`): from which share of the day's light, how it grows to dusk, out with the power off,
  and said only on a change.
- `test_full_run_a.gd`, `_b.gd` and `_c.gd` — three seeds, one per part (`tests/full_run_rig.gd`), each
  played through all 14 days with the real City, EventManager and ResistanceDirector, each day started
  by the real DayDirector, with time actually advancing. This is the check
  that catches "day 12 throws", which no amount of unit coverage does.
- `test_events_start_clearance.gd` — no lethal row, a waiting charging dog included, stands inside its
  clearance of where she steps out, so no "!!" shows on her first frame: on a hand-drawn map for the
  dog, on a generated day 13 for the firefight and the roadblock (each phase of the dawn that can place
  a lethal row is handed her start), and over a few runs' days (`tests/day_starts.gd`, the one setup of
  a run's days that `tests/full_run_rig.gd` shares, each day started by the real DayDirector and read on
  its first frame).
- `test_resistance_traps.gd` — the guards and traps the resistance sets, including that the alley robber a
  chalk mark sets at dawn stays outside his clearance of where she steps out, on a door laid by hand
  where the doorstep rule alone lets him stand.

These are the places a bug is invisible until it ruins a run, so they are the places with
tests. Anything a screenshot would catch is checked with `tools/shot.sh` instead.

`tools/test.sh crowd balance` runs only the suites whose file name contains one of those words,
which is seconds rather than the whole run. A filtered run says `PARTIAL RUN` under its count,
because a partial pass that could be mistaken for a green build is worse than no filter at all —
a commit still rests on the unfiltered run.

**A rig that steps the parts is not running the whole.** Several suites walk the crowd by hand so
that a minute of traffic does not take a minute; what that skips is the frame *around* the agents,
which is where the traffic queue is resolved and the `TrafficIndex` emptied. `Crowd.step()` is that
tick, and it is what a rig calls — see the **verify** skill for what stepping only the
agents cost, in both time and truth.
