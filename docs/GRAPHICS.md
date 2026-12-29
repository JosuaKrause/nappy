# Graphics catalogue

This catalogue answers two separate questions: what drawable art exists, and what code currently
uses it. A file is **live** only when a runtime source or scene binds it. **Prepared** means the art
has the size and registration needed by an open design, but no runtime caller yet. A filename or a
mention in a design document is not evidence that a picture appears in the game.

The SVG set below supplies the editable source graphics, under `art/`, which the engine ignores:
nothing here is loaded by the game, and every path in this document is an authoring path. What
the game draws is the baked atlas page a picture is on, under the region name its path gives it —
`art/tiles/spoiled.svg` is the region `tiles/spoiled`. A sprite is on its page cut to the part of its canvas
that is not empty and drawn as the whole canvas (`docs/VISUALS.md`, "Baked atlases"), so a size or an
anchor in this document is the canvas's. Registered PNG replacements under
`art/illustrated/svg-transfer/` are what the default bake takes where one exists. SVG-first is
the default authoring rule; the player permits roof equipment, fallen trees and broken water
mains to be authored directly as PNGs, and the crowd's pedestrians, the policeman on foot and
the robber are rendered from models straight to PNG. Direct PNGs have their own atlas membership and retained
generation and registration sources.

Standalone roof vent stacks, industrial fans, exhaust fans and pipe manifolds draw uniformly at
two-thirds of their registered canvas size. The access room draws at four-thirds so its door
matches a regular building doorway. The housing transform also scales its separate rotor about
the roof foot, and placement reserves the displayed width. Water tanks, skylights, HVAC units,
condensers and connected ducts retain their scale. The
[native equipment comparison](evidence/roof-equipment-scale-2026-10-03/README.md) records these
proportions and the complete source outlines restored to the long skylight and pipe manifold.

Fallen trees currently render their SVGs. Their rejected PNG candidates, those of the burst water main
and provenance remain in [the obstruction generation record](evidence/obstruction-pngs-2026-09-30/GENERATION.md)
and rejected archive. They do not count as accepted catalogue conversions.

## Shared drawing contract

`src/sprites.gd` owns the ground-plane contract used by the player, crowd, events and props:
`draw_standing()` puts the bottom centre of a texture at the node's world position and mirrors
about that point. `GroundShape` (`src/ground_shape.gd`) shapes point shadows as vertically squashed circles,
segment shadows as capsules with circular ends along the ground axis, and building rectangles
with vertical squash after rotation. **The crowd's pedestrians
and cars, a park's people at rest and walking out of it, the policeman on foot and the robber wherever they
are, and the police car cast the long shadow of their own shape**,
rendered from the model they are drawn from (see "The long shadows" below). Any other vehicle casts one
squashed oval per wheel pair (`GroundShape.paired_shadow_ovals()` and the same ovals as polygons,
`paired_shadow_outlines()`, read by `EventVehicleLook`, and for `--polygon-shadows` by `CarLook` and
the police car),
the nearer pair on the bottom of its picture, so its shadow lies under its tyres and never above
its roof; the riot van and the moving van, whose ground shapes are the scene round them, lay theirs
under a body read off the length their side picture is drawn. Every shadow that is a level
oval, a point's or a wheel pair's, is a picture: hers, the pram's,
the props' (trees, a post, sacks), the
cause of a closure lying across the screen and the events' (a figure drawn by hand, the dog a walker
leads, a guard, a bird, a vehicle's wheel pairs). The atlas bake draws one circle onto the `shadows` page
(`GroundShape.shadow_oval_image()`) and each oval is that circle drawn into the oval's own
rectangle, by a `GroundShadow` child of its object on the shadow draw layer
(`DrawLayer.Layer.SHADOWS`), under every figure standing on the ground. The long shadows are on the same page and drawn by the
same node, so all the shadows are drawn one after another from one texture. A shadow that is no oval, a capsule
(a cause of a closure lying down the screen, a barrier) or a rectangle, is the filled polygon
`GroundShape.shadow_outline()` gives, inside its object's own drawing, since both are turned to any
axis and no picture on the page is; so is every shadow under `--polygon-shadows`, which gives the crowd
and the police car their ovals, the switch that reads the same build both ways (`AtlasLibrary.draws_shadows_as_polygons()`, which `GroundShadow.under()`
asks). A shadow node is cast between `begin_cast()` and `end_cast()`, so an event that puts down
several shadows in one drawing (a walker and his dog, or the policeman's long shadow beside the oval of
the passer-by he holds) casts them as one, redrawn only when they change. The generic
shadow SVG is absent; the car-accident scenes
retain their authored ground-contact shadow textures. Unless a row below says otherwise, an actor
or prop SVG is bottom-centre anchored by `draw_standing()`.

Some visible graphics are code rather than image files:

| Drawing | Owner and current use |
|---|---|
| Ground selection | `src/city/ground_tiles.gd` maps city tile types and their exposed edges to TileSet source IDs; `src/city/scenery_ground.gd` draws nearby cells into the rectangles the map's grid gives them, in freeable `SceneryRegion` children of the `Ground` chunk container (`src/city/ground_pieces.gd` says how a source fills a rectangle). |
| Building assembly | `src/city/building.gd` repeats wall, roof, edge and window textures into each generated footprint and tints the wall and roof fields. |
| Danger carets | `Sprites.draw_caret()` supplies the shared chevron used above live events and crowd traffic: filled, or hollow round a pale middle while its event is still in its warning. `src/ui/danger_edge.gd` separately draws screen-edge chevrons, a circular icon backing and an event's own silhouette. |
| Event composites | Each row's look (`src/events/simulation/views/`) arranges repeated barriers, café furniture, crowds, muzzle flashes, leads, shadows and state-dependent poses around each event's ground point. |
| Traffic lamps | `src/city/traffic_light.gd` draws the modelled head of the way it faces, in the state the signal phase gives it (`signal_<way>_<dark, red, amber, green>` of `art/illustrated/street-fixtures/`, 72px high), with the long shadow `signal_<way>`. |
| Player cues | `src/player/stroller.gd` assembles the selected parent and pram, then places the baby-state texture above the pram and the alert texture above the parent. |
| HUD and touch controls | `src/ui/meter_bar.gd`, `home_arrow.gd`, `danger_edge.gd`, `mode_button.gd` and `touch_controls.gd` draw bars, labels, chevrons, button plates and touch focus shapes; the button glyphs named below are SVGs. |
| Excitement halo | `src/ui/entity_halo.gd` applies `assets/shaders/excitement_halo.gdshader` to a duplicated source drawing. This is shader output rather than an SVG asset. |

An image whose motion changes only part of its pixels keeps the stationary pixels in a retained
static drawing and composites the moving parts separately. A city block's static drawing always
stays still. Static layers may overlap a moving layer where the source art supplies the background
it uncovers or foreground occlusion that belongs in front of it; the moving pixels themselves do
not appear in both owners. The roof rotor, south water, pipe spray, crash smoke, the street
musician's strum (the `busker` row), a poster crew's brush and a firefight's
muzzle flashes follow this contract. Two animations drawn in code are left whole, each for its own
reason: a burning building, whose every picture is another one ten times a second, so nothing of it
holds still, and a loudspeaker mast, whose lamp changes the mast's
picture twice a broadcast cycle and at no other time. The measured redraw work behind both
choices is in [the brisk-koala evidence](evidence/brisk-koala-figure-parts-2026-11-25/README.md).

## Live SVG assets

### City ground and buildings

The harbor's water south of the sea wall and its splash up the wall are worked out by the renderer while the game runs, and no
picture of them is stored. `HarborWater` (`src/city/harbor_water.gd`) holds four small pictures, each drawn from the ones before it by
shaders (`assets/shaders/harbor_*.gdshader`), 1280 world pixels of wall wide, where they come round. What the six shaders draw:

- **Wall** says how high the water stands at the wall and how fast it rises there, now and at 41 moments back, from the waves alone
  (`HarborWaves`, 27 of them, none of which come round together, so nothing repeats in time).
- **Field**, in one picture with the wall, is the water's surface, a texel for 2 by 2 px, and **foam** what the splash left on it near the wall.
- **Picture** is the water in its six colors (`HarborWater.COLORS`) and the splash, a texel a world pixel, 200 px south of the wall's foot,
  which is further than her view reaches, and 28 px up the wall. The whole water rises there, blue and white. Ten times a second every place of the wall
  throws a burst as fast as the water rises there, so a wave that comes in at a slant throws its splash along the wall from one end to the
  other as it runs along it, highest where it is highest, and between two waves the wall is calm.
- **Mark** remembers when water or splash was last drawn on each px of the wall, and **stone**, in one picture with the water, is how
  dark that leaves it: 0.35 at most, drying in twenty seconds, slower the drier it is. Stone she comes to only now is written as the waves mostly leave it.

**It is drawn only while the player's view reaches it**, and in the middle of the city nothing of it is worked out. The residency tells it
the view of every frame, once the camera has moved (`HarborWater.show_to()`). A moment of the water is drawn half on one frame and half on
the next: 20 moments a second at 60 frames a second, 15 at 30, and one every second frame where frames are longer. It is drawn over the view, 12 px
round it, and as far on as the view will move until the next moment is laid; where the view still leaves that, a whole moment is drawn on that
frame, so no sea is missing at an edge at any pace of the frames.
Every `SceneryWater` surface (the open water's cells of a region) and `SeaWallSplash` strip (over the foot of each wall cell that has open water
directly south of it) lays the pictures from the place it has in the world, so the chunks the ground streams in meet without a seam. The strips are
children of the region that lays the wall, so they draw over the wall's tile and under the bridge, the guard rail and
the lanterns. The wall and the water run the map's full width, so every wall cell has a strip but the bridge's columns,
the grass and forest bands at the corners included. The clock is the city's, so a pause holds it still, and the day's light dims it as it
does the ground. The pictures are made with the map and the boot draws each shader, and the blend they are laid with, once (`HarborWater.warm_materials()`), so nothing is
made or compiled as she comes to the shore. They have eight bits a channel, which every browser that runs the game can draw into.
The one stored part is `assets/shaders/harbor_noise.png`, numbers the shaders read and no picture, which the engine imports itself. How the
waves and the noise were chosen, what the water costs and clips of it are in
[its evidence folder](evidence/curly-walrus-the-harbors-water-in-a-shader-2026-12-25/README.md). Every other water keeps its own drawing;
the burst water main's is in the pictures of its model.

The sea wall, the bridge and other ground stay still. `art/illustrated/city-edge/sea_wall.png` is the sea wall, an opaque
picture that comes round every 320 px: the coping at the promenade's level in its rows 0 to 6 and the
wall's face below, three courses of cut stone going green at the foot, with a ladder, mooring rings and a drain. The water
surfaces start on the row south of it, at the wall's foot.
Roof rotors and the moving arms of the street musician and the poster crew likewise have separate retained
canvases, with their pixels absent from the static layers. [Runtime bursts](evidence/m159-scenery-animation-2026-09-26/README.md)
show a rotor.

| Assets | Runtime binding and behaviour |
|---|---|
| `art/illustrated/ground/*.png`, and the pictures named by `assets/ground_tileset.tres` | The ground of the streets, alleys, squares, courtyards, the precinct, her steps and a park's paths is the modelled family `art/illustrated/ground/`, a direct PNG family ("The modelled ground", below); the sea wall, the fence and the mountainside are of the family `art/illustrated/city-edge/` (the row below); the grass, the forest and the spoiled calm ground are SVG tiles (`art/tiles/`). `GroundTiles` chooses each tile's source, `GroundPieces` says which floor it is paved with, and `GroundPaving` lays what lies on that floor. A source of `assets/ground_tileset.tres` carries its picture's baked region name rather than a texture, and `GroundLayers` builds the one sheet out of the `ground` page. |
| `art/buildings/wall_edge_{e,w}.svg`, `roof.svg`, `roof_edge_{n,s,e,w}.svg` | `src/city/building.gd` composes a roof from these and tints it; the wall under it is put together from the houses' fronts (below), and the wall's edges stand on the power station alone. The roof is weathered membrane in neutral greys, white where the variant's colour is multiplied in, and seamless in both directions. The corner and parapet overlays are a dark outline with translucent light and shade inside it, so they read on any tint and on the power station's cladding. |
| `art/illustrated/roof-equipment/{water_tank,hvac_large,condenser,skylight_long,skylight_pyramid,vent_stack,duct_run,industrial_vent,service_bulkhead,exhaust_fan,pipe_manifold}.png` | `src/city/building.gd` seeds one roof-furniture table per district (`Building.district()`, the block's starting purpose): installed HVAC, vents and connected mounted duct networks on `INDUSTRIAL`; low skylights and a service bulkhead on `CIVIC`; water tanks, vents, exhaust fans, service bulkheads and pipe manifolds on `RESIDENTIAL`/`COMMERCIAL`. Ordinary equipment keeps its complete generated silhouette and bottom-center roof-foot anchor. Duct cells reuse registered straight spans of the accepted source. Each casts its picture's own outline, pressed flat, on the roof (`RoofSilhouettes`; `docs/CITY.md`, "What stands on a roof casts its shadow there too"), so no picture carries a cast shadow of its own. Roof objects stand on their building at that foot and sort with it at its lot's south edge, so full-height equipment reaching north of the lot is drawn over whatever stands behind the building. They are visual-only and retain the existing furniture density. Bases wider than 32px are centered in two reserved horizontal roof cells, while compact condensers, pyramidal skylights and exhaust fans fit one; a broad roll falls back to its district's compact kind when only one cell remains, so narrow and shuffled roofs keep their ordinary-unit count. A seeded connected tree reserves eligible interior cells, including extensions, before ordinary equipment; it leaves at least one ordinary roll, and tiny roofs retain compact furniture. Every rendered link corresponds to an adjacent reserved duct cell. The industrial housing remains stationary; a separate retained child draws only the two authored rotor phases at the existing 1.4s cadence and preserves phase across a roof rebuild. Scenery eviction frees the roof objects and reentry restores them at the city clock's phase. Their [generation record](evidence/roof-obstruction-pngs-2026-09-30/GENERATION.md) preserves approved sources, the rejected first connected duct, prompts, hashes and deterministic registration. The [network context still and crop recipe](evidence/roof-networks-2026-10-03/README.md) show reused components at native scale. |
| `art/buildings/power_station_{wall,base,clerestory,clerestory_lit,door,stack,yard}.svg` | `src/city/building.gd` draws the city's one power station (`CityMap.power_station_blocks()`, dressed by `City._dress_the_power_station`) as two parts. The hall covers the door's block and the street the mass was built across: in place of the ordinary wall, windows and ground floor, its facade is `power_station_wall.svg` steel cladding cells over a `power_station_base.svg` ground course (hazard-striped band on a concrete plinth), with a `power_station_clerestory.svg` (32×64, top-left at the top wall row's cell) tall unlit window per column filling the top two wall rows — its own colours, never the variant's tint. On the last night, while the city still has power, `power_station_clerestory_lit.svg` takes its place: the same frame registering exactly, with the wired glass dimly lit from inside, brightest at the top and dullest at the grimy bottom pane, and the blackout puts the unlit band back (`Building._clerestory_texture()`); the roof is the ordinary roof tiles. `power_station_door.svg` (64×64, ground anchor (32, 64), two facade columns) as an overlay on the ground line over `CityMap.power_station_door_tiles()`, and two `power_station_stack.svg` (32×192, anchor (16, 192) at the plinth's foot) standing on its roof and rising past the lot's north edge. Each stack is its own `Building.StationStack` standing on the station at that foot, and sorts with it, so it stands in front of her wherever she walks behind it, north of the station (`docs/CITY.md`, "Rendering (2.5D)"). The other block is `power_station_yard.svg` (256×256, drawn with its bottom centre on the lot's south edge) in place of wall and roof — fenced gravel with transformers — over the roof picture in the gravel's own colour (`Palette.STATION_YARD_GRAVEL`), which carries the ground on to the edges of the block, 320 px a side, and mirrored when it lies west of the hall so its lines run toward it. The collision is the whole lot either way. |
| `art/props/tree_{a,b}.svg` | `src/city/prop.gd` chooses a tree variant, scales it and may mirror it for forest, square, court and street trees; a park's own are `ParkThings.TREES`. Street-tree beds are drawn separately on the ground layer. |
| `art/props/tree_pit.svg` | `src/city/city_decals.gd` draws this tile-sized bed centered beneath the street tree, below buildings and upright entities. `src/city/street_trees.gd` decides placement on the residential/commercial street-tree runs. `City.refresh_street_trees()` refreshes both layers; a pit a fallen tree took is hidden for the day. |
| `art/props/bollard.svg` | `src/city/prop.gd` draws perimeter bollards, on `street_kit`. |
| `art/illustrated/park-people/`: `{sitter,stander,child}_{way}_{pose}_{coat,trim_{who}}.png`, `head_{way}_{who}_{open,shut,left,right}.png`, `child_{way}_{digs,smooths}_left.png`, and `places.json` beside them | `ParkPersonLook` (`src/city/park_person_look.gd`), held by each of a park's people (`src/city/park_figure.gd`), placed by `ParkPeople` and stood by `City.people_the_parks()`, and by a child walking out of a closed park (`src/resistance/park_leaver.gd`). One canvas and one ground point for each kind: who sits 18×33 at (9, 22), who stands 22×35 at (11, 30), a child at play 30×22 at (15, 12) and on foot 16×21 at (8, 17), a head 16×18 at its middle (8, 7), the bench 32×31 at (16, 25). See "The park's people" below. |
| `art/illustrated/park-swings/`: `swings_{0..31}_{coat,trim_{who}}.png`, `pushes_{0..6}_{coat,trim_{who}}.png`, `seat_{0..16}.png`, `swings_taken.png`, and `places.json` beside them | `ParkSwing` (`src/city/park_swing.gd`), laid by `ParkPersonLook` for who swings and who pushes, with the heads of `park-people/`; `swings_taken.png`, the frame and the other seat, by `ParkThing`. One canvas and one ground point for each kind: who swings 18×35 at (9, 32), who pushes 16×21 at (8, 17), the seat on its chains 12×40 at (6, 40). Their shadows are `art/illustrated/long-shadows/swings_*.png`. See "The park's people" below. |
| `art/illustrated/park-benches/`: `bench_{way}.png`, `bench_{way}_before.png`, `sitter_{way}_{pose}{,_in}_coat.png`, `sitter_{way}_{pose}_trim_{who}.png`, `head_north_{who}_{open,left,right}.png`, and `places.json` beside them | `ParkKit` (`src/city/park_kit.gd`), drawn by `ParkThing` while nobody sits there and by `ParkPersonLook` with who does: the park bench from four sides, 48px long, and who sits on it from three, on a page of their own that the city takes (`park`). One canvas and one ground point, under the middle of the bench, for each kind: the bench 50×49 at (25, 34), who sits 42×30 at (21, 24), a shadow 60×42 at (36, 15). See "The park's people" below. |
| `art/illustrated/park-things/*.png` and `places.json` beside them | `ParkThings` (`src/city/park_things.gd`), of which the game draws the trees, the small fountain with its water, the statue, the two flower beds, the lamp and the playground's swings, slide, seesaw and sandbox (`ParkThing`) and nothing else yet: the hedge in two heights, its gatepost, the park lamp dark, lit and its glass alone, two flower beds, two fountains and their moving water, the statue, swings, slide, seesaw, sandbox, six trees and the grate one stands in on paved ground, the pond with its ripples and reeds, and the gravel of a wide round and of a way in. On the page `park`, which the city takes; their shadows are `art/illustrated/long-shadows/in_park_*.png`. See "The things of a park" below. |
| `art/props/{statue,fountain}.svg` | `src/city/prop.gd` draws one at the centre of every quiet square (`Prop.Kind.STATUE`/`FOUNTAIN`, which of the two from the block's layout, dressed by `City._dress_block()`). 60×98 and 60×76, each in the city's 2.5D projection, the ground seen from above and an upright face rising from its footprint: drawn on its base's ground circle, 26px in radius round the square's centre (`Prop.MONUMENT_FOOTING_RADIUS`), which is the circle its body is, with the picture's bottom edge 2px below that circle's south point, so it is not bottom-centre anchored. The prop stands at the circle's centre, so it sorts against her at the middle of its base. The statue is a green bronze figure with one arm raised, on a square stone pedestal with a plaque on its south face, on two round stone steps; the fountain a round stone basin of water with a column carrying a small bowl whose jet falls back into it. Both are in the civic portico's stone, lit from the west, and each draws its own shadow round its base and casts no `GroundShadow`. |
| Garbage sacks and litter | `art/illustrated/garbage/`: four sacks, three heaps each along a wall that runs across and one that runs up, with their long shadows beside them (`_shadow`), and ten pieces of litter, rendered from models at 25 px to a meter; page `garbage`, held on the days that have any (`TrashKit.is_out_on()`), and for a scene recipe's stretch that lists any. `TrashKit` says where each stands on its picture, the ground it covers and what of the large heap stops her; `GarbageSacks` where a day's stand, drawn by `Prop`; `Litter` where a day's litter lies, drawn flat by `CityDecals`. The models: `docs/evidence/curly-walrus-garbage-sacks-and-litter-2026-12-24/`. |
| `art/illustrated/city-edge/{tunnel,bridge}_*.png` | The two ways out of the city, a direct PNG family rendered from models ([the record](evidence/curly-walrus-the-tunnel-and-the-bridge-2026-12-24/README.md), rendered and installed by `tools/render-models.sh city-edge`), on the page `city_edge`, resident. `src/city/city_edge.gd` draws them in six pieces, by the side of a car they are on: the tunnel's foot (`tunnel_west`, `_east`, `_feet`) and the stone the bridge comes ashore on (`bridge_landing_*`) among the entities; the walk inside the tunnel, the bridge's deck and its shadow on the water under them; the dark inside, everything of the tunnel's front more than 50 px up (`tunnel_over`), and the bridge's towers, cables and plate over them. The bridge comes round: the deck every 256 px, a tower every 680, the cables and the shadow with it, the shadow kept at half its size without what the deck hides. `*_glow_*` is the burning glass of a lantern alone, `tunnel_lamps` and `tunnel_dark` the lamps inside and the dark with their light in it, and the `_off` ones the same without power. |
| `art/illustrated/city-edge/{mountain,sea_wall,fence_west,fence_east}.png` | The land the city stops at, on the `ground` page and laid by the ground as any floor or edge is: the mountainside, 640×384, comes round every 640 px counted from the tunnel's middle, so that the tunnel's front, which has the same mountain round it, takes the place of one; above it, where only a view of the whole city reaches, the part over its wall repeats. The sea wall comes round every 320 px and the fence, 32 px wide and turned over at the east, every 64, over the grass. |
| `art/props/street_lamp_light.svg` | The light a lit lamp lays on the ground, one for every street lamp and every park's lamp: a level ellipse 96×64 on `street_kit`, a warm yellow (`#ffc46e`), 0.42 opaque at its middle and fading to nothing at its rim with no edge. The rim round what costs her (`EntityHalo`) is drawn over it, and late in the day the feet of its palest steps are lost on the lit road for a while. `LampShine` adds it to the ground's color, unshaded, on `DrawLayer.Layer.GROUND_LIGHT`, its middle under the lamp's head, its strength the lamp's `modulate`. |
| `art/illustrated/city-edge/{quay_rail,quay_lantern,quay_lantern_glass}.png` | The fittings on the sea wall, all standing in the bulkhead row outside the map with no body (`City._fit_out_the_bulkhead`), of the same family and page as the two ways out. `src/city/quay_rail.gd` lays the rail end to end, one run each side of the bridge and cut at the stone it comes ashore on, y-sorted with the entities on its posts' foot (4.5 px south of the map's edge, `QuayRail.FOOT_BELOW_EDGE`), since it rises over the promenade's last row. `src/city/quay_lantern.gd` stands one lantern half a px in front of it opposite every street's axis and every block's middle; it burns with the street lamps and lays their light round its foot. |
| `art/illustrated/house-fronts/her_door_{shut,open,sealed,sealed_open}{,_dark}.png` | `src/city/city.gd` places the home door as a `Sprite2D` (`City._spawn_home()`, `CityKit.her_door()`), the ordinary picture until day 10's raid actually arrives at her building out of her sight (`ResistanceHappenings._maybe_raid()`, `CityFronts.seal_home_door()`): sealed from then on, for the rest of the run, every dawn and every reload included (`City._sync_home_door()`, reading the scar `City.SEALED_DOOR_SCAR` leaves). The open ones are the door standing open before she steps out as every day begins (`City.HomeDoor.swing_open()`, `swing_shut()`, asked by `DoorOpening`, which day 1's `OpeningShot` ends in), and the dark ones have the lamps off with the city's power. Through the open door and the panes one sees the lobby of her building, modelled whole with the escape's layout, by the game's own camera, so what shows is its floor, on which she walks out; the model, the door's script and the pictures are in [her-lobby-behind-the-door-2026-12-23](evidence/her-lobby-behind-the-door-2026-12-23/README.md), and `tools/render-models.sh house-fronts` renders them. |
| `art/props/chalk_mark.svg`/`chalk_mark_touched.svg` | `src/resistance/contact_point.gd` (`ContactPoint._draw_chalk()`) draws a resistance pickup's mark, a folded paper boat in two strokes of chalk, from these two 32×32 centre-anchored regions of the `decoration` atlas group — `chalk_mark.svg` untouched, `chalk_mark_touched.svg` once the step is done (`ContactPoint.is_finished()`), the same boat in a greener chalk with the line she adds under it, a tidy wave that turns hasty from the middle on — centred on the mark's own ground position, its strength rising and falling between half and full until she touches it. The touched picture stands there whole and at full strength from the touch on, since it is her confirmation; the line is not drawn stroke by stroke. The boat stands high on the canvas, over the room its line takes. A perform step's contact draws nothing of its own, untouched or done, whether it rides on the event its task is built around or stands on a bare point (day 9's district door, day 11's mast foot, day 12's swing, the last night's station door): the destination is the item itself, with the red arrow on it, so this pair is read only for a pickup. |
| `art/illustrated/house-fronts/{shop_*,door_*,window_*,wall_cooler*,portico*,over_portico_*,notched*,head_*,lion*,gargoyle*,escape_*,bricks,plinth*,course*,cornice*,pipe*,pier*,her_*,poster_*,sign_*,stone_*,base*,balustrade*,quoins_*,entrance_*,surround_*,relief_*}.png` | **The houses' fronts**, part by part, for a bay and a floor of 64px: a direct PNG family with no SVG, rendered from models by `tools/render-models.sh house-fronts`. The five shops under an awning or a board, shut and boarded up, and the burnt one; four house doors, each a second time boarded up (`_boarded`), and the burnt one; the portico, whole, burnt, and burnt without soot for a public building of one floor; the rooms behind the windows, a kitchen, a bathroom, a living room and a bedroom, each modelled whole and seen through windows at two to four places of its walls (`window_{lit,dark}_{kitchen,bathroom,living,bedroom}_*`, the home across the stairs, the other way round and with other curtains, `_mirrored`), many with curtains, a blind, a box of flowers, a plant or a cat, and covered windows beside them, each with its lamp on and with it off, so a window keeps its room when the light goes; a window boarded up, broken and burnt; each of these but the boarded one a second time behind the iron bars of a ground floor (`_bars`), since its boards are nailed on before the bars and one picture serves every floor; the window with a cooling machine behind each of three cages in the place of those bars, of the same iron but for the black mesh (`window_{dark,lit}_cooler_{box,mesh,belly}`: a box of bars at the foot under flat ones, a screen of mesh with a box of it, and bars that belly out) and the machine that goes through the wall under a window that is no tall one, with a grille for the first floor over the ground one and without (`wall_cooler_caged`, `wall_cooler`), each blackened with a rusty grille for a house that burns or is burnt (`_burnt`), modelled after the photographs `ac-cage-*`; four tall windows, two rooms with two each, lit and dark, and the neighbor's sealed one; the burnt windows a second time with soot so low that it ends on the ledge, for a top floor, plain, barred and tall; a fire escape's pieces; the bricks, near white to be multiplied by a house's color, the stone and rain pipe that run along and down them, whole and burnt, and the dark line down a house's side; her door in its four states; every open shop, whole door and door of hers a second time with its lamps off, for the city without power (`_dark`); her two front gardens and their shadow (white, to be tinted), with the ground's steps between them; the six sheets whole and torn three ways; and the resistance's three signs in their four pairs of colors as paint on bricks, on a shutter, on boards and on paper, with the small sprout on paper. A half bay of blank wall is the first 32px of the strips and the bricks. **The public buildings' carved stone**, each whole and burnt: a relief for the wall over a portico (an ox skull between garlands and wheels, an eagle, a lion between two wreaths), straight on the bricks, the notched edge that stands in the ledge's place and goes round the roof, a tile of each side and of the back and of the two back corners, with the shade it throws on the roof to the south-west, a giant's head in two helmets with the pier under it, a lion's head and an eagle crouched on a carved base (`gargoyle`), one that looks to the west and one to the east, for the ledge. Each is a part without its wall, with the shade it throws on it, so it lies on a house of any color. The stone of a public building: smooth blocks for its lower floors, their round foot, corner stones, and a cornice or a balustrade where the brick begins (`stone_wall`, `base`, `quoins_*`, `stone_ledge`, `balustrade`), three entrances that belong to the window over them (`entrance_*`), heavy surrounds laid over a window (`surround_*`), two reliefs for a bay without one (`relief_*`) and the same two at their real size, the winged figure for the wall between two windows and the horns for the wall over a window (`relief_*_small`), each whole and burnt ([pebbly-sparrow-stone-fronts-2026-12-22](evidence/pebbly-sparrow-stone-fronts-2026-12-22/README.md)). `CoolingMachines` (`src/city/cooling_machines.gd`) has the shares the machines and the cages are dealt by; `WindowRooms` (`src/city/window_rooms.gd`) says which two pictures are one room, of what kind, and how strongly a kind keeps to its column of windows; `CityKit` (`src/city/city_kit.gd`) says where each stands, and `places.json` and `places_stone.json` beside the pictures have the models' own numbers and which room's model each window is of (`places_carved.json` those of the carved stone), written by the same render, which two suites hold the tables to. Every house, shop and public building is drawn from them (`HouseFront`, `Building.front()`; `docs/CITY.md`, "A front is put together from parts"), on the `house_fronts` page, held from startup. The public buildings wear the carved stone and the stone (`PublicFront`; `docs/CITY.md`, "A public building wears one of seven fronts"), and no house wears a machine through the wall. The models, the sheets and the recipe are in [sandy-penguin-the-fronts-as-pictures-2026-12-22](evidence/sandy-penguin-the-fronts-as-pictures-2026-12-22/README.md) and the folders it names, those of the rooms in [sandy-penguin-rooms-behind-the-windows-2026-12-22](evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22/README.md), those of the carved stone in [sandy-penguin-carved-stone-on-public-buildings-2026-12-22](evidence/sandy-penguin-carved-stone-on-public-buildings-2026-12-22/README.md), and those of the cooling machines in [curly-marten-cages-round-the-cooling-machines-2026-12-22](evidence/curly-marten-cages-round-the-cooling-machines-2026-12-22/README.md). |
| `art/illustrated/moving-rooms/{film_shelves,film_doorway,pot,shadow,cat,draft}_*.png`, with `straight_` or `mirrored_` for the other home on the floor and `barred_` behind a ground floor's bars | **What moves behind the houses' windows**: of each frame the part of the window that changes, laid over the window as the front has it (`src/city/room_moves.gd`). A direct PNG family with no SVG, rendered from the rooms' models by `tools/render-models.sh moving-rooms`, on a page the city holds while it stands. |
| `art/illustrated/front-fire/{window,window_tall,window_barred}_{a,b,c,alight}_<0..7>.png`, `{door,shop,porch,roof}_<0..7>.png`, `window_open_{,barred_}{a,b,c,alight}_<0..7>.png`, `entrance_{vase,framed,face}_<0..7>.png` | **The fire in the new fronts**, one loop of eight pictures for each opening of the row above: a window, a tall one and a ground floor's behind its bars, each with two tall flames, a small one and a fire that stays in the room; a door; a shop; what is open between a portico's columns; and a burning hole in the roof with its smoke. A direct PNG family with no SVG, made by `tools/render-models.sh front-fire`: the burning building's simulated fire at the size of these openings, behind the fronts' own burnt frames, rendered with nothing where one looks in. A window's loop is its light on the wall, its frame, the room and the flame in one picture and serves every floor; a barred window's has the fire in the room behind the bars and a flame that licks out before them. That is the rule for every opening: a fire that stays inside is wholly behind the bars or the shop's frame, and where flames come out of a window the inner layer is behind the bars and the outer in front. In a public building's heavy stone a window burns with the `window_open` loops, the same fire and its light with no lintel, sill or soot of their own, so the burnt surround, garland or frame under them stays whole, and an entrance's doorway shows its hall burning, one leaf gone and no boards ([pebbly-sparrow-stone-fronts-2026-12-22](evidence/pebbly-sparrow-stone-fronts-2026-12-22/README.md)). The smoke along the wall's head is `art/illustrated/burning-building/smoke_<0..7>.png`. `KitFire` (`src/city/kit_fire.gd`) says which loop belongs to which part of `CityKit` and where the part's ground point lies on it, and `places.json` and `places_stone.json` have the scripts' own numbers, which a suite holds the table to. `BuildingFire` lights a burning building with them ("Burning building", under the events), on the `front_fire` page, held from startup. `BuildingFire` asks for the loops in a public building's stone where its facade says a window or its way in is of it. The clips, the counts and the recipe are in [crisp-toad-the-fire-in-the-new-fronts-2026-12-22](evidence/crisp-toad-the-fire-in-the-new-fronts-2026-12-22/README.md). The barred windows' loops with the grille flat before the wall, in the running game, are in [quiet-koala-fire-flat-bars-2026-12-23](evidence/quiet-koala-fire-flat-bars-2026-12-23/README.md). |
| `art/illustrated/street-fixtures/{street_lamp_{south,east,north,west}{,_lit,_glass},signal_{south,east,west}_{dark,red,amber,green},signal_north_dark,walk_{south,east,west}_{dark,stop,walk,stop_glow,walk_glow},walk_north_dark,hydrant_{way},post,mailbox_{way},relay_box_{way},news_boxes_{way},bike_stand_{across,up},bicycle_{way},bin_{empty,half,full},bin_over_{a,b,c},bin_trash_{a,b,c}}.png` | The things that stand at a street's curb, a direct PNG family of 73 pictures with no SVG, 63 of them rendered from models and installed byte for byte as rendered: the street lamp in four ways, dark and lit, with the glass of each lit one by itself (`_glass`, the lit pixels that differ from the dark picture, on the same canvas, cut by the script in [the light's evidence folder](evidence/spotted-moose-lamps-light-the-ground-2026-12-22/README.md); a lamp rendered anew needs its glass cut anew); the traffic light (72px high) in three ways and each of its lamps, and the back it shows from the north; the light for people on foot (54px high) in three ways, stop and walk, and its back, each figure on a square lens that stands out under a short hood, and each lit lamp's glass by itself with a soft light of its own color a pixel or two round it (`_glow`, cut by `walk_glow.py` in [the lights' evidence folder](evidence/spotted-moose-lights-for-people-on-foot-2026-12-22/README.md); a light rendered anew needs its glows cut anew); the hydrant, its post, the mailbox, the relay mailbox (the box with no slot), the three newspaper boxes in a row, the bicycle stand across and up the street, the bicycle on it, each in the four ways it can face (`way` is south, east, north or west); and the litter bin nearly empty, half full and full, overflowing in three lay-outs of its heap, and the three lay-outs of the trash that lies round its foot. Each picture's ground point, the ground its foot covers and its height are in the table of the family's evidence folder, [spotted-moose-the-fixtures-as-pictures-2026-12-19](evidence/spotted-moose-the-fixtures-as-pictures-2026-12-19/README.md), which also has the sheets and the recipe; their sources are the three folders it names. They are on the `street_kit` page. `TrafficLight` draws the traffic light's, one for the way a head faces and the lamp it shows (`signal_<way>_<state>`; a head facing up the screen, whose back is seen, is `signal_north_dark` in every state, and the power out draws `_dark`), its foot (`TrafficLight.FEET`) on the head's own position. `FixtureSprite` draws the street lamp at a corner of every ordinary crossing, its picture of the way it faces, the `_lit` one with its `_glass` over it in its own color while the lamps are lit (`StreetLamps`), its foot where the lamp's row of `FixtureKinds` says it lies; `WalkLight` draws the light for people on foot at the main road's crossings, `walk_<east or west>_<stop, walk or dark>` by whether the walk is open, with the lit figure's `_glow` over it in its own color. The glass of a lamp that is off, on these lights and on the traffic lights, is near black and of no hue. No code draws any other picture of the family, so the game shows no other. A picture carries no shadow: each shape casts the long shadow of its own, 39 of them in `art/illustrated/long-shadows/` on the shadows' page (see "The long shadows"). The fire alarm, the telephone, the parking meter and the street sign are not installed. |

### Player, crowd and interface

| Assets | Runtime binding and behaviour |
|---|---|
| `art/illustrated/{mother,father}/walk_{east,east-south-east,south-east,…,east-north-east}_{0..31}.png`, `run_{…}_{0..7}.png`, `stand_{…}.png` | `PushingFigure` (`src/player/pushing_figure.gd`), held by `src/player/stroller.gd`: the run's parent pushing the stroller, in the folder of the one the run draws. A picture for each of `SixteenDirection`'s sectors (`SixteenDirection.WAYS`), none mirrored. They stand up to a twentieth of the walking speed, run whenever `Stroller.run_excess_ratio()` says she runs (any speed over a walk), and walk between. The frame follows the ground covered: walking, 32 frames to a cycle of two steps, 47px long for the mother and 48.5 for the father, and running, eight to one of 76px, which is 2.64, 2.56 and 2.97 cycles a second at full speed, and going from one gait to the other keeps the step. Walking, the parent and the stroller are drawn on the ground where the frame shown belongs, up to half a frame's ground (0.7px) from where they are. Every canvas is 50 high with the ground six rows over its lower edge and in the middle across: the mother's 34 wide from the side, 28 in the diagonals and 14 from the front and behind, the father's 36, 30 and 16, and both 40 in the eight ways between those. See "The modelled parents and the stroller" below. |
| `art/illustrated/{mother,father}-carrying/walk_{east,…,north-east}_{0..31}.png`, `run_{…}_{0..31}.png`, `stand_{…}.png` | `CarryingFigure` (`src/player/carrying_figure.gd`), held by `src/player/stroller.gd` while she carries the baby (`Stroller.is_carrying()`), which `Main` sets for the whole of the escape — see "Interior (the escape scene)" below for how a run reaches it. The same parent as pushing, with the baby in the left arm; a picture for each sector, none mirrored. The walk is the pushing walk, step for step; the run has 32 frames to a cycle of 73px for the mother and 75 for the father. Every canvas is 52 high with the ground seven rows over its lower edge and in the middle across. The baby's cue (`baby_{zzz,fuss,cry}.svg`) draws just above the parent's head on every facing (`Stroller.baby_cue_lift()`: her `FIGURE_HEIGHT` plus 6px), with no pram sprite. See "The modelled parents carrying the baby" below. |
| `art/illustrated/stroller/{east,…,north-east}.png`, `{east,east-south-east,…,east-north-east}_{1,2}.png` | The stroller, the same for both parents: a picture for each of `SixteenDirection`'s sectors, none mirrored, and but for north and south two more with the wheels rolled on, picked by the ground covered (`RollingWheels.rolled()`). `PushingFigure.stroller_place()` puts its ground ahead of the parent's by the offset of the view drawn: 27px ahead and 2 up east or west, 19 across and 6 down or 10 up in the diagonals, 10 down south and 13 up north, and between those in the ways between. It is drawn over the parent, and under them going up the screen. Every canvas is 41 high with the ground seven rows over its lower edge: 38 wide from the side, 40 in the diagonals, 24 from the front and behind and 44 in the ways between. The thought bubble's pram on the crosswalk is `east` or `south`. |
| `art/props/baby_{zzz,fuss,cry}.svg` | `src/player/stroller.gd` chooses sleeping, awake/fussing or crying state above the pram. Their transparent canvases keep each outlined glyph inside its own source bounds: zzz is 32×28, fuss 26×25 and cry 28×35, each with its artwork 2px inside the left, top and right edges and a registration line 2, 3 or 7px above the canvas bottom, below which only the bottom of the lowest stroke falls. `Stroller._indicator_anchor()` puts that line, not the canvas bottom, on the cue's bottom-center anchor (`Stroller.INDICATOR_BOTTOM_PADDING`). |
| `art/props/alert.svg`, `art/props/alert_close.svg` | `src/player/stroller.gd` draws the exclamation over the player when an event is about her, using the close variant at the nearer threshold. |
| `art/illustrated/crowd-taxi/taxi_{front,back,side,front_diagonal,back_diagonal}_{body,trim}.png` | `CarLook` (`src/crowd/car_look.gd`) draws these in place of the crowd car's body and trim for a car dressed as a taxi (`CarLook.TAXI_BODY_BY_VIEW`, `TAXI_TRIM_BY_VIEW`), one car in `CarLook.TAXI_ONE_IN` (ten), decided when the car is dressed and afresh each time the traffic brings it in. The body is white and the game tints it in `Palette.TAXI_PAINT` (`e3a21c`, the one yellow), and the trim carries the rest of the car: the cream sign across the roof, two black rails, mirrors, black bumpers and sills, blank plates, glass and lamps. A direct PNG family, on the crowd car's own canvases and ground rows but for the side view, which is 100×61 for the 100×57 of the crowd car, the sign standing over the roof's far edge. It draws the crowd car's wheels, bob, anchor and long shadow, so ten pictures are all it owns. West is the east mirrored. See "The taxi" below. |
| `art/illustrated/crowd-walkers/walker_{front,back,side,front_diagonal,back_diagonal}_{body,trim}_{by_hand,library}_{0..31}.png`, `walker_{front,back,side,front_diagonal,back_diagonal}_body_{stand,stand_on_left,stand_on_right}{,_out}.png`, `walker_{…}_trim_{stand,stand_on_left,stand_on_right}{,_out}{,_looks_left,_looks_right}.png` (none `_on_` a leg from the side) | `WalkerFigure` (`src/crowd/walker_figure.gd`), one held by each crowd walker's look and by each grown-up walking out of a closed park. `WalkerLook` (`src/crowd/walker_look.gd`, installed with a walker's kind) chooses one of `EightDirection`'s eight sectors from applied travel, including steering across the lane; west sectors mirror their east-authored partners, half a cycle on in the walk so that the same leg stays forward, and a stopped walker keeps its last view. Each walker keeps one of the two walks, posed by hand or from a motion library, picked from its own seed as its coat is rolled. The frame follows the ground covered: one cycle of 32 frames is 34.9px in every direction (`WalkerFigure.CYCLE`), so a slower walker steps less often, and it is the ground truly covered: pushed back a walker steps backward, and one whose way is held stands after a fifth of a second (`WalkerLook.advance()`, `WalkerLook.WAITS_IN_MID_STEP`). Walking on the screen, a walker is drawn anew in every drawn frame, on the ground where the frame that shows belongs (`WalkerFigure.show_between_ticks()`). At or below `WalkerLook.IDLE_SPEED` it shows a standing picture, both feet down, the same for both walks, and which one is its small motion's (`StandingMotion`): the breath let out (`_out`), the weight on a leg, the head turned. One view, walk and frame name both layers, one coat serving the head wherever it looks, the body tinted from `Palette.COATS` and the trim (head, hands, legs, shoes) above it in its own colors. Every picture shares a 26×42 canvas with the ground point at (13, 35), so it is drawn seven rows lower than one anchored on its bottom edge (`WalkerFigure.BELOW_THE_GROUND_POINT`). See "The modelled pedestrian" below. |
| `art/illustrated/long-shadows/walker_{east,south-east,south,south-west,west,north-west,north,north-east}_{by_hand,library}_{0..31}.png`, `walker_{…}_stand.png`, `car_{…}.png`, `{policeman,robber,guard}_{stand,alert,lunge}_{…}.png`, `{policeman,guard}_{walk,hold}_{…}_{0..15}.png`, `robber_{creep,walk}_{…}_{0..15}.png`, `{policeman,robber,guard}_sprint_{…}_{0..7}.png`, `robber_flee_{…}_{0..7}.png`, `guard_jog_{…}_{0..7}.png` | `GroundShadow` (`src/world/ground_shadow.gd`), the picture named by `WalkerFigure.cast_on()`, `CarLook.cast_on()` and `ModelledFigure.cast_on()`: the long shadow of a modelled pedestrian, car, policeman, robber or guard, white with its coverage as alpha and tinted `Palette.SHADOW`, a picture for each of `EightDirection`'s sectors (`GroundShadow.WAYS`) and never mirrored. See "The long shadows" below. |
| `art/illustrated/crowd-car/car_{front,back,side,front_diagonal,back_diagonal}_{body,trim,wheels}.png`, `car_{side,front_diagonal,back_diagonal}_wheels_{1,2}.png` | `CarLook` (`src/crowd/car_look.gd`, installed with a car's kind) chooses one of `EightDirection`'s eight sectors from the car's own `velocity()` — `heading()` (cardinal in a lane, the tangent of its own arc mid-turn) times its actual speed — so a turning car's picture sweeps through the diagonal for the length of the manoeuvre and a car stopped at a light, a gate or a give-way keeps its last view. Body, trim and wheels are bound with one transform and one anchor on one canvas per view: tinted body first, the untinted trim (glass and lamps) above it, and the untinted wheels last, over both, the order the tyres had when they were part of the trim. **A moving car's body and trim ride a bob over wheels that stay put** (*"cars could bop up and down while the wheels stay in the same place"*): `CarLook.bob()` is `RollingWheels.lift()` (`src/visuals/rolling_wheels.gd`), which is `WheelBob.lift()` (`src/visuals/wheel_bob.gd`) of the ground the car has covered, read where its wheels last took a step — about a pixel (`WheelBob.HEIGHT`, 1px) once every `WheelBob.WAVELENGTH` (64px) of road, a smooth rise and fall — at full height from `CarLook.BOB_FULL_SPEED` (the 60px/s turn speed) up and fading to nothing as the car slows, so a stopped car sits on its wheels. `CrowdAgent._draw()` lifts the whole drawing by the bob and `CarLook.draw_body()` draws the wheels back down by it, while the long shadow, the agent's own `GroundShadow`, is not lifted at all; `EntityHalo` asks the car for the same bob (`CarLook.bob()`) and lifts its ring by it, so the rim traces the body where it is drawn. **The wheels roll on through three pictures** (`RollingWheels.picture()`; see "The modelled car" below), one step in 8px of road (`RollingWheels.STEP`), and the redraw key carries that step (`RollingWheels.drawing()`), so a car in a lane is drawn again once a step and a stopped one never. Below `CarLook.BOB_FULL_SPEED`, where the bob settles, the key moves with each quarter pixel it settles by as well. West-of-centre sectors mirror their east-authored partner. One registration rule serves the family: a picture's lowest drawn row is its nearest tire's foot, and it lands where the render says that foot stands south of the car's middle, 13.9px heading across the screen, 22.5px heading up it and 22.7px halfway between (`CarLook.FOOT_ACROSS`, `FOOT_UP`, `FOOT_ASLANT`, the render's own `middle` in `shadows.json`), and every value between while a car is on an arc, plus that canvas's own bottom alpha margin (`CarLook.CANVAS_BOTTOM_MARGIN`: 2px for the 58×86 front and back and the 100×78 diagonals, none for the 100×57 side). **It is read off the live heading rather than off the quantised view**, because the eight views swap at a sector boundary and a turn does not: a per-view anchor moved the body by the whole difference between two views' ground lines in the frame the texture changed. The ground the car stands on, which its strike, its gap and its lane read, is `VehicleFootprint`'s (`src/vehicle_footprint.gd`) and turns with the same continuous heading the picture reads; a suite holds it to the pictures' length and width. **Because that heading is continuous, the redraw gate reads it too**: `CrowdAgent.end_the_frame()` keys on the live heading, quantised by `CarLook.HEADING_STEPS` to a step far under a pixel of anchor, alongside the sector, the mirror and the gait frame — a retained draw list invalidated on the quantised picture alone freezes a turned car's registration at the anchor it had at the last sector boundary, while the halo `EntityHalo` traces from the same body every frame stands where the car belongs. A direct PNG family of twenty-one with no SVG, one car modelled in Blender and rendered in these parts (see "The modelled car" below). `car_end_{body,trim}.svg`, the old two-view family's foreshortened top-down picture, is unbound — see "Unbound, with nothing to bind them" below. |
| `art/ui/{pause,run,restart,continue,joystick,tap}.svg` | `src/ui/touch_controls.gd` draws `pause.svg` top right and, in `Mode.JOYSTICK`, `run.svg` on the focal point opposite the steering side the title chose, at the steering ring's painted radius (its chevrons point up); `src/ui/mode_button.gd` selects the other four for pause, summary and the title's control-mode buttons, `joystick.svg` on both of the title's joystick buttons. |
| `art/ui/save.svg`, `art/ui/save_unavailable.svg` | `src/ui/save_indicator.gd` draws one in the bottom-right corner of every screen, in its own blue/silver-gray/paper colours and faded (never tinted) by `SaveIndicator`, while a save is being kept and for at least a second after it starts (ten when it was not kept). `save_unavailable.svg` is the same disk struck through — one diagonal, top-left to bottom-right, a red core (`#e04a3f`) edged in the outline dark (`#221f28`) — and is swapped in for the plain one when the save was not kept: the file could not be written, the page's storage was refused, or the browser's copy failed on its retry or never answered. Both are 128×128 on the same grid and share the disk's geometry and colours, so a change to one owes the same change to the other. |
| `icon.png` | `project.godot` uses the root 256×256 raster as the application icon, including the window/dock icon and the web export's generated favicon (`export_presets.cfg`'s `html/export_icon=true`). |

### Interior (the escape scene)

The escape is the run's ending: a won day 14 with every task complete
(`DayDirector._hands_over_to_the_escape()`, the same test as the good ending) reloads the scene onto it,
and `--start-escape` boots straight into it for a rig or a person.
`src/interior/interior_scene.gd`, `src/interior/interior_tileset.gd` and `src/interior/building_rooms.gd` own this entire family;
see `docs/ARCHITECTURE.md`, "`src/interior/`" for how the plan, the TileSet and the scene divide
the work. The building is one map holding six parts — two hallways, two stairwells, the lobby,
the basement — spaced well apart and joined by doors that teleport rather than by shared floor; see
`InteriorMapPlan`'s own doc. Floor and wall modules are 32×32; standing sprites are bottom-centre
anchored at their own tile.

| Assets | Runtime binding and behaviour |
|---|---|
| `hallway_floor_edge_{n,s}.svg`, `stairwell_floor.svg` | The ground of the lobby, the one part drawn in tiles. `InteriorTileSet.build()` binds one atlas source per kind, keyed on `InteriorTile.Kind`'s own enum values; `InteriorScene.build()` paints a `TileMapLayer` cell for every position of it. `stairwell_floor.svg` is the tread under its doors. |
| `hallway_wall.svg`, `hallway_wall_window.svg`, `hallway_wall_window_flash.svg`, `wall_lamp.svg`, `lift_door_dead.svg`, `entrance_door.svg` | `InteriorScene._rebuild_walls()` draws these at their cell's north edge. `hallway_wall_window_flash.svg` is the same window with the street outside it lit: `InteriorScene._flash_windows()` swaps it into **every** window in the building, the lobby's included, at once for `InteriorScene.FINALE_WINDOW_FLASH_SECONDS`, and they all go dark together. There is one call and no way to light a subset — *"all windows always need to flash together. a single window cannot flash by itself"* — and both the near bangs and the far flashes between them make it; what tells them apart is how often they happen and what they cost, never which windows they reach. The 34px lift and 42px entrance use their own half-width origins and draw after the repeating strips, so their wider frames remain centered and uncut. `wall_lamp.svg` is unlit, its bulb dead grey glass under the shade, since the escape is the night of the blackout and nothing in the building has power. |
| `entrance_barricade.svg` | Drawn in front of the lobby entrance in `InteriorMapPlan.entrance_tiles`; the lobby has no central chandelier, which keeps the piled furniture readable. |
| `open_threshold.svg` | The lobby's doors are recessed open thresholds at their floor tile's south edge, on the doors' layer, always under her. |
| `art/illustrated/escape-rooms/` | **The two hallways and the two stairwells, each one picture and no tiles** (`BuildingRooms`, on the atlas group `escape_rooms`, held only while she is in the building). `hallway_{top,lower}` with their `_flash`, `stairwell`, `stairwell_burning` lie under her; `chandelier` hangs over everything; `stairwell_rails` and the burning stairwell's `rail_{upper,lower}` stand on the floor and sort with her by their feet. `*_firelight` is the fire's light, added, its strength breathing slowly; `smoke`, `sparks`, `haze` and `fire` are loops, ten pictures a second and the haze a third of that. The smoke's pictures are half its size. `FireLook` draws the `fire`, which sorts by its foot: before the upper rail, behind the lower one, over her as she comes down to it. What shines wears the inverse of the building's light and so keeps its own color. Rendered from the models in `docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24/`, whose `install.py` makes them; `tools/render-models.sh escape-rooms` does it all. |
| `art/illustrated/escape-basement/` | **The basement, one picture and no tiles**, on the same atlas group as the rooms above. `basement` is its floor, its walls, the stair she comes down, the exit with its lit sign, the three grates, the puddle and the bricks, all under her (`BuildingRooms.lay_basement()`); `rat` is the loop of the one that sits by the wall and gnaws, laid on it. `rat_run_<way>` is the rat that crosses before her, six pictures to a bound in each of eight ways, and `rat_wait_<way>` the same rat sniffing before it sets off, its nose up and its nose down (`RatLook`). `steam_rise`, `steam` and `steam_end` are one blow of a grate: what comes up while it warns, the cloud, and what thins out once it is over (`SteamLook`), at half the size they are drawn at. Rendered from the models in `docs/evidence/curly-walrus-escape-basement-2026-12-24/`, whose `install.py` makes them; `tools/render-models.sh escape-basement` does it all. |

### Closures

What stands and lies across a closed street is a picture from wall to wall, rendered from a model
(`src/city/street_filling_sprite.gd`, "What shuts a whole street" below). `src/routes/closure_marker.gd` owns what a kind with no such
picture yet leaves in the road, and `park_fence_marker.gd` draws the
connected park fence. These are separate from the event pictures with similar nouns.

| Assets | Runtime behaviour |
|---|---|
| `art/closures/barrier_across.svg` | A panel of the shut park's fence, 22×24, laid edge to edge along a run that goes left to right on the screen and stretched to its share of it. Two white rails with amber diagonal stripes on posts, broadside on, one post per panel. The rails run edge to edge and the stripes repeat on a period that divides the panel, so the line reads as one continuous barrier. The turn-back thought at the fenced park shows three of them with the park's sign (`HintPictures.the_parks_fence()`). |
| `art/illustrated/street-fillings/` | A closed street's barriers and the road dug up in one, on `street_kit`: "What shuts a whole street" below. |
| `art/closures/park_rail_along.svg` | The park's end-on rail, 6×22, on `street_kit`. `ParkFenceMarker` repeats its narrow top surface along the ground and keeps the near face's 5.6px height fixed. Both rails share X; their top edges stand 21px and 12.6px above the same ground line, matching `barrier_across.svg`. The upper rail occludes most of the lower in a long side run. No elevation picture is rotated. |
| `art/closures/park_post.svg` | The park's upright support and corner joint, 18×27, bottom-center anchor, on `street_kit`. A square shaft, cap, two mounting collars and broad foot show the upright structure. Side rails mount 4px inward of the pole center so the shaft remains visible, with supports spaced about 44px apart. One post joins both axes at each corner; unjoined runs end on the same post. |
| `art/closures/park_sign.svg` | The park's closed plate and its support as one 22×36 composite, bottom-center anchor, on `street_kit`. One stands at the exact midpoint of each run. The sign is drawn after the nearest rail panel that can overlap its plate, with an offset preserving the sign's ground point; later panels cannot cross its face. |
| `art/closures/cordon_tape_{across,along}.svg` | Day 12's police cordon (`CordonTape`, laid by `ParkCordon`), on `street_kit`. A ribbon of police blue and white in diagonal bands 8px apart, so stretches meet on the same phase. `across` (32×22, bottom-center anchor) is the ribbon broadside, 13.6 to 17px above the ground with the faint line of its shadow under it, stretched to a north or south stretch's own length; `along` (6×32) is the same ribbon end-on, an upright band drawn 13.6px up the screen from the ground it runs over, stretched to a west or east stretch's length from its near end, with no shadow of its own, since it is drawn in the air. |
| `art/closures/cordon_post.svg` | The cordon's stanchion, 12×22, bottom-center anchor, on `street_kit`: a slim dark pole on a weighted round base with a soft contact shadow under it, the tape's reel housing at the ribbon's height in its blue and white, and a pale cap. One stands at every stretch end the officers reach, dropped there from an officer's hand (`CordonPole`). |
| `art/closures/fallen_tree{,_vertical}.svg` | Centre marker for a fallen-tree closure: the root plate torn up on edge, the trunk along the road with a snapped branch, and the crown on its side, the same clumped olive broadleaf as the illustrated street trees. `fallen_tree` (98×40) lies across a north-south street; `_vertical` (44×122) lies across an east-west one, the root plate at the far end with its torn face to the camera, the trunk down the screen and the crown at the near end. |
| `art/closures/crashed_car{,_vertical}.svg` | Centre marker for a crash closure: two cars nose to nose, drawn at half the size of the crowd's cars and not from their model ("The modelled car" below). The crash that shuts a street from day 2 on (the `car_accident` seal) draws the same two cars modelled ("Car-accident seal" below); this closure does not. In the drawings, both fronts crushed, the red one's hood sprung, steam, glass, a bumper and a hubcap on the road. `crashed_car` (80×38) is the two profiles across a north-south street; `_vertical` (40×84) is the two in the crowd cars' end view, slewed, across an east-west one: the blue car far and facing the camera, the red one near and facing away. |
| `art/closures/rubble{,_vertical}.svg` | Centre marker for a rubble closure: a heap of fallen facade — a slab of brick wall, a window in its frame, a concrete slab, a timber beam, bent reinforcing bars and loose bricks over dusty concrete. `rubble` (86×34) lies across a north-south street; `_vertical` (44×106) is the heap lying north to south across an east-west one, its crest down the middle, lit on the left and shaded on the right, its near end facing the camera. |

`ClosureMarker.cause_picture()` picks a cause's picture by the street's axis: `CAUSES` for a
north-south street, `CAUSES_VERTICAL` for an east-west one. Each `_vertical` picture is drawn again
in the game's projection, never the across one turned, because turning it would lay its upright
parts on their sides. Every cause is drawn feet-anchored with its own shadow under it
(`ClosureMarker._draw_cause()`): across, a point shadow at the street's middle; down the screen, a
band down the screen. A `_vertical` picture lies along the bottom of its canvas over the same
length of road its across picture spans, and stands half that below the street's middle
(`ClosureMarker.cause_feet()`), so both are centred on the street they close.

### What shuts a whole street

What stands or lies across a closed street from house wall to house wall is one picture, rendered from a model at 25 px to a
metre, for a street running across the screen (240 px from wall to wall, the last 16 of them under the roof of the house below) and one for a
street running up (288 px). The pictures and their long shadows (`_shadow`) are in `art/illustrated/street-fillings/`, on the
page `street_kit`, which the game holds for the whole run, since any day may close a street. `StreetFilling` names them,
with where the middle of the street lies on each, the pieces it stands in and what ground it covers; `StreetFillingSprite`
draws one piece. **On a street running across, a picture goes away from the camera and stands in pieces**, each at its own feet, so that whoever
walks up to it is over what stands further away and under what stands nearer: a trestle of the barriers a piece, the sign, and of the road
dug up each cone, the ladder, the bag, the heap, the pieces of the road and the pipes, with the trench itself under everybody. On a street running up it is one
piece. The models are in `docs/evidence/curly-walrus-what-shuts-a-whole-street-2026-12-23/`, the family is `street-fillings` of
`tools/render-models.sh`.

- **The crane** (`crane_across`, on a page of its own, `crane`, held, as the two pages of what hangs from it are, only while a crane stands in a street): a red truck crane on its four feet, its
  arm over the house above. On the upper sidewalk lies what goes up after the tank, on the lower one what came down and what the crane
  brought. It is one piece but for the cones at its ends, which stand beside the signs of the barriers. **What hangs from it swings**
  (`CraneLoad`, drawn by `CraneLoadSprite`): the water tank with its ropes, and what it shades of the street, 84 pictures of 50 ms each in
  `art/illustrated/crane-load/`, by number (`docs/VISUALS.md`, "Colors by number"), on the pages `crane_load` and `crane_load_shadow`.
  A round is one swing of a pendulum on a rope that long, 4.2 seconds, 2 degrees to either side. The tank lies right behind the crane, so that
  only the arm is before it. The models are in `docs/evidence/curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24/`, the family is
  `crane` of `tools/render-models.sh`.
- **The barriers** (`barrier_{across,up}_{far,near}`) stand in one straight row across each end of every closed street, whatever
  closed it: red and white boards on folding legs with amber lamps, and behind them, on the shut side, the sign
  ROAD CLOSED at an angle. `far` is the upper or left end, `near` the lower or right one. The two differ, since the sign is on
  the other side of the row and the row is seen from behind at the far end of a street running up.
- **The road dug up** (`roadworks_{across,up}`) lies in a street closed for roadworks: the cut edge of the asphalt and the
  concrete under it, a rusty main and a green one with their flanges, a bank of white ducts, cables, timbers across the trench and a
  ladder in it, a heap of sand and gravel, a bag of gravel, a steel plate, new green pipes, a row of cones, and the road that was taken out, in
  a few flat pieces with their yellow line. Where in the
  street it lies, and in which streets it does not, is `RoadDugUp`'s (`docs/CITY.md`, "The road dug up").

### Events and seal pictures

`EventPictures` (`src/events/simulation/views/event_pictures.gd`) names every asset in this table by its
region of the baked `events` page (`AtlasLibrary.region()`), but for the policeman, the robber and the guard, whom
`ModelledFigure` names and who are on a page of their own, `men`, and the dogs, which are on `dogs`; the look `EventLooks.for_row()` picks
by `EventDef.Look` draws it, and `EventPictures.icon_for()` supplies the same row-specific
silhouette to the screen-edge danger badge.
Every unqualified filename in this table is relative to `art/events/`.
Most families with a front, back, side and two diagonal views share `EventLook._draw_eight_view()`:
the view comes from the row's own travel heading if it is mobile or its placement heading if it is
stationary, and the mirror is `EightDirection.is_mirrored()` except for the few families whose side
picture is authored facing west rather than east, where `side_faces_west` corrects it (see that
function's own doc comment, and `docs/evidence/svg-vehicles-2026-09-10/facings.csv`). A handful of
rows with only one or two pictures still mirror a plain side view east/west (`mouse`), and
the whole-street seal scenes and the moving-van pair still pick an east-west/vertical pair from the
street axis without rotating the pixels.

**Some vehicles have wheels of their own.** The police car's and the fire engine's are rendered from their models
and turn (`RollingWheels`; "The modelled police car" below). The unmarked van,
riot van, army truck and lorry (`EventPictures.WHEELS_BY_LOOK`) each have a
`<picture>_wheels.svg` beside every one of their five views — `unmarked_van_wheels.svg` beside
`unmarked_van.svg`, `unmarked_van_front_wheels.svg` beside `unmarked_van_front.svg`, and so on — on the
same canvas and bottom-centre anchor, holding the tyres alone; the view's own picture is the body.
While such a vehicle covers ground, `EventLook.current_bob()` is `WheelBob.lift()` of it, the same
1px rise and fall a crowd car rides, in place of the taller stride bob a walking event takes;
`_draw()` and `EntityHalo` lift the drawing by it, and `_draw_eight_view()` draws the wheels and
the shadow back down by it, so only the body moves. The wheels go over the body, except the end
views of the 34×50 vans, army truck and lorry (`WHEELS_BEHIND_THE_BODY`), whose tyres
along both flanks were always under the body's edge — at rest every split view is the same picture
it was before the split. The screen-edge badge draws `EventPictures.silhouette_of()`'s wheels over
`icon_for()`'s side body in the same rectangle. The riot van and the lorry are parked, so their bodies
never bob. The delivery and ice-cream vans never move either and keep their tyres in their one picture.

| Event look or composite | Live SVG assets and behaviour |
|---|---|
| Cat | `cat_{crouched,running}_{front,back,side,front_diagonal,back_diagonal}.svg` (the `side` pair is the existing `cat_{crouched,running}.svg`): crouched while telegraphing, running afterward, `EventLook.select_view()` picking the view from the cat's own `_heading` the same way `CrowdAgent` picks a walker's. The running posture also has a `cat_running_{view}_b.svg` stride frame — legs only, no coat or head to lift on a quadruped's low silhouette — alternated by `gait_is_stepping()` on the distance actually covered; the crouch holds one picture, since it is the telegraph, held still. Every view is the same gray tabby drawn in the dogs' idiom — outlined and shaded, dark stripes across the back, a pale chest and muzzle, yellow eyes, pink inner ears. Crouched, it is low and coiled with the head down and the tail laid along the ground; running, it is stretched long with the ears back and the tail streaming. `cat_crouched.svg` (30×20) faces east with its paws on the canvas bottom and `cat_running.svg` (46×20) faces east with its lowest paw a pixel off the ground, mid-dash; the cardinal views are 30×24 and the diagonals 38×24. The running side frame throws the legs front and back and its `_b` frame gathers them under the same body. |
| Mouse | `mouse_{front,back,side,front_diagonal,back_diagonal}.svg` (`side` is the existing `mouse.svg`), its view read from the dash's own crossing heading through `EventLook._draw_eight_view()` — the same helper every other moving family in this table uses, no `side_faces_west` override since `mouse.svg` is east-authored (`docs/evidence/svg-vehicles-2026-09-10/facings.csv`) — see `docs/EVENTS.md`'s `alley_mouse` row. `mouse_b.svg` and its own `mouse_{front,back}[_diagonal]_b.svg` siblings are the dash's own second frame — the tail curls differently rather than crossing legs it has no room to draw at this scale — alternated by `gait_is_stepping()`. The old unsuffixed `mouse.svg`/`mouse_b.svg` stay live as the `side` view and, for `mouse.svg`, as `icon_for()`'s own badge silhouette. |
| Neighbor | `neighbor_{view}.svg` and `neighbor_{view}_b.svg` (`{view}` as above): the `neighbor` row, the neighbor down the hall in work clothes — the body of a passer-by as he was drawn (18×42, anchor (9, 42)) in steel-blue coveralls from collar to ankle, a yellow reflective band across the chest, and a dark work cap over the passer-by's hair with its brim to the front, so the figure reads as the same person from every side and as nobody else in the street. `_b` is the passer-by's own feet-passing frame, alternated by `gait_is_stepping()` as it walks; `icon_for()` names `neighbor_front.svg`. The same cap is on the wanted notice's `neighbor_slot`. |
| Busker; poster crew | `busker_{view}.svg`, `poster_crew_{view}.svg` (`{view}` is `front`, `back`, `side`, `front_diagonal` or `back_diagonal`): each a stationary figure whose view comes from its own site facing — the same `_heading` that used to only decide `_heading_is_west()`'s mirror of one picture, now read as a full octant through `EventLook.select_view()`. The unsuffixed `busker.svg`/`poster_crew.svg` are only `icon_for()`'s own screen-edge badge silhouette. The busker has `busker_{view}_b.svg`, the strumming hand raised, alternated on a half-second timer (`idle_is_stepping()`, `BUSKER_STRUM_PERIOD`) rather than on distance, since he never moves. `poster_crew` has one second frame, `poster_crew_back_b.svg`: the back view with the paste brush raised to the wall, alternated on the idle timer (`POSTER_CREW_PASTE_PERIOD`) — a crew on her way always faces the wall it pastes, so the back view is the one that is drawn. **Only the arm moves**: the strum changes the busker's arm alone in every view, and the paste the crew's brush arm and the sheet with the arm that holds it, so `tools/split-scenes.py` cuts each of those pictures into cropped `_static_*` and `_motion_*` spans, and `FigureLook` stands them as `EventScenery` layers on the event, mirrored about the feet for a west-facing view, over the shadow the event draws; a swap redraws the moving span's layer and nothing else. A crew view whose two frames are one picture has no layers. The complete pictures remain the halo and badge sources. |
| Poster crew on a square | `poster_crew_square_{view}.svg` (`{view}` is `front`, `back`, `side`, `front_diagonal` or `back_diagonal`), bound through `EventDef.Look.POSTER_CREW_SQUARE` and drawn by `EventLook._draw_eight_view()` exactly as the sidewalk crew above is. Its own family rather than a second binding of that one: the square crew pastes onto a free-standing advertising column, which a square has instead of a wall, and the column is what a player can see the difference in. Canvas 44×44, bottom-centre anchor (22, 44) where the sidewalk crew's is 30×44 — the worker is that family's own figure on the same anchor, and the extra width is the column beside him, which carries its own baked contact shadow because the runtime draws one only under the row's 11px point body. The column is a cylinder, so it is the same picture in all five views and only the worker turns. `poster_crew_square.svg`, unsuffixed, is `icon_for()`'s badge silhouette for the row. The row is sited with no pavement side, so its facing stays due east and the `side` view is the one it always draws; the other four exist so the family is whole. |
| What fills a sidewalk | `art/illustrated/sidewalk-fillings/`: the restaurant's tables, the dumpster, the scaffolding, the dug-up sidewalk and the market stall, rendered from models at 25 px to a metre, one picture for each sidewalk it may stand on (upper, lower, and left and right or one for both; for the stall one for each way its front looks) and its long shadow beside it (`_shadow`). The dug-up sidewalk's two workers are pictures of their own (`crew/`, page `dug_up_crew`), one a step of their round, with a shadow each (`SiteCrew`). The restaurant and the stall are drawn without anybody and their guests, waiter and seller are laid on them, one picture a step of 100 ms (`people/`, page `sidewalk_people`, `SidewalkPeople`), under the one shadow of the whole place; the two sidewalks of a street share the people, but for the waiter of the left one. `restaurant_whole` and `stall_whole`, with everybody in them, stand for the two in a badge or a thought. `SidewalkFilling` says where the middle of its ground lies on each; `SidewalkFillingLook` draws it. The models: `docs/evidence/sandy-penguin-the-market-stall-and-the-restaurant-2026-12-23/` and `docs/evidence/sandy-penguin-the-dumpster-and-the-scaffolding-2026-12-23/`; the people's steps: `docs/evidence/curly-walrus-the-guests-the-waiter-and-the-seller-move-2026-12-24/`. |
| Delivery van | the pictures of its model under `art/illustrated/event-vehicles/`, one of `delivery_van`, `boxy_truck` and `mail_truck` picked by the place it is parked at: it stands on its real footprint along its street, heading the way the lane beside it goes (`EventVehicleLook._draw_parked_vehicle()`). |
| Fire engine | the pictures of its model under `art/illustrated/event-vehicles/`, `fire_truck_<heading>.png` for eight headings, with its rolling wheels and the two men in its cab (`VehicleKit`): `fire_truck` is mobile, so its view is read from the way it faces (`_heading`), on its real ground, 185 by 56px. Its lamps' pictures are laid over the view while it is on its call ("The lamps that flash" below). |
| Burning building; burnt shell | The building the row stands at burns out of its windows, in the loops of `art/illustrated/front-fire/` (above): the fire the player said yes to as `clip-2.webp` in `docs/evidence/burning-building-fire-2026-12-14/`, at the size of the houses' openings. `BuildingFire` (`src/events/simulation/views/building_fire.gd`) says where each stands, from what the building answers of its front (`Building.facade()`, a `BuildingFacade`): every window the city draws but a boarded or sealed one and one with a cooling machine behind bars, whose boards and cage are wider than the burnt frame; the door, every shop, what is open in a portico; one place on the roof clear of its equipment, where the front is two bays wide or more and the roof two rows deep; and a column of smoke from the head of every opening that burns on the top floor, before the wall and its ledge and behind the flames, its sides faded (`EventDrawer.paint_faded()`), off a strip of two columns, `art/illustrated/burning-building/smoke_<0..7>.png`. The last window of a floor has the small flame, which the wind does not carry past the wall, and so have those under the hole in the roof. A fire escape is drawn again over the fire. Ten pictures a second, and `FireLook` draws it anew only then. It is drawn at the foot of the wall and not at the row's own feet out on the sidewalk (`FireLook.OnTheFront`), so whoever walks along the wall passes before the burning shop. Nothing scales with what the row emits. A fire with a body, the finale's in the stairwell, and one with no building behind it are five of `flame.svg` where they stand, scaled by what they emit. `flame.svg` is the row's badge silhouette. The burnt shell draws nothing in the street: the building behind its scar is drawn burnt (`Building.Condition.BURNT`, see the burnt building pictures under "City ground and buildings"), and `rubble.svg` is only its badge silhouette (`EventPictures.icon_for()`). |
| Food cart | `food_cart.svg` and `food_cart_end.svg` (36×44, ground anchor (18, 44)): a dark green two-wheeled cart with a cream band lettered in red along its side, a steaming pan on its plank top, the vendor behind it in a cream shirt and a green cap, under a yellow and green striped umbrella with a scalloped rim on a pole. `food_cart.svg` is the long side, for an east-west street, one wheel and the front leg on the ground; `food_cart_end.svg` the same cart end-on, its two wheels edge-on, for a north-south street, so the cart's long side always lies along the kerb. Drawn by `FigureLook` from the street it stands on (`EventInstance.runs_vertically()`). Each meets the ground inside 28px, twice the row's 14px body; only the umbrella overhangs above. Still: the steam does not move. Told from the ice-cream van (pale blue, a cone on its roof) and the market stall (a red-and-cream awning over crates) by the umbrella on its pole and the green. `food_cart.svg` is the row's badge silhouette (`icon_for()`), though the row raises no badge. |
| Repair van | the pictures of its models under `art/illustrated/event-vehicles/`: `repair_van` (the sewer crew), `repair_van_cable` and `repair_van_power`, each a van with its work site behind it and the man who works there (`VanCrewClock`), and `repair_van_cones`, the row of cones on the road beside the curb that all three have. |
| The man who shouts; the man with the leaf blower | No SVG: pictures rendered from their models ("The man who shouts and the man with the leaf blower", below) |
| Birds | `pigeon_{view}.svg` and `pigeon_down_{view}.svg` (each `side` is the existing `pigeon.svg`/`pigeon_down.svg`): each bird alternates its own wing phase — `pigeon_*` on the upstroke, `pigeon_down_*` on the downstroke and whenever it stands on the ground — and holds its own eight-view sector from its own `heading`: a flock is eleven bodies wheeling independently, not one actor with one facing, so the hold is per bird rather than shared with the instance. Every view is the same rock dove, outlined and shaded: blue-gray with a darker head, a green and purple sheen at the neck, two dark bars on each wing, a dark band at the end of the tail and pink feet. Within each view the two phases share the body, head, tail and feet paths exactly and only the wings move, so a flapping bird does not jump; the feet stand on the canvas bottom (18×14 side, facing east; 22×18 for the other views). |
| Squirrels | `squirrel_sitting{,_front,_back,_front_diagonal,_back_diagonal}.svg` and `squirrel_running{,_front,_back,_front_diagonal,_back_diagonal}{,_b}.svg` (the unsuffixed view of each is `side`, facing east): each animal holds its own eight-view sector from its own heading, as a pigeon does, sitting while its group waits and is alert and running while it leaves, the stretched bound and its gathered `_b` frame alternated by `gait_is_stepping()` on the distance covered, every other animal on the other foot; each draws its own 3px shadow, since the row casts none. Every view is the same red squirrel in the dogs' idiom, outlined and shaded: russet with a pale belly and muzzle, dark eyes, tufted ears, and a plume of a tail as tall as its body, which is what keeps it from reading as the alley mouse. Sitting it is upright on its haunches, forepaws at the chest and the tail curled up behind, its feet on the canvas bottom (18×18 side and diagonals, 16×18 front and back); running it is stretched long with the tail streaming, its lowest paw on or a pixel off the bottom (27×14 side, 16×16 front and back, 22×18 front diagonals, 22×16 back diagonals). `icon_for()`'s silhouette is `squirrel_sitting.svg`. |
| Schoolchildren | `schoolchild_a{,_front,_back,_front_diagonal,_back_diagonal}{,_b}.svg` and `schoolchild_b{...}{,_b}.svg` (the unsuffixed view of each is `side`, facing east): one pack of five drawn by `FigureLook._draw_schoolchildren()` at five slots behind the leader, each where the leader stood that much ground ago (`EventTrail`), so the pack runs round a corner as the leader ran it; the two children alternate down the slots, the leader in the view of its heading and each child in the view of the way it runs where it stands, each on its own running frame (the stride and its `_b` opposite, the satchel bounced up) and weaving up to 3px across by the ground covered, each over its own 4px shadow, since the row casts none. Two children on a 14×30 canvas, ground anchor (7,30), against a walker's 18×42, in the walkers' idiom (flat fills, the shared outline): child A has dark hair, a navy coat and a yellow satchel; child B ginger hair in a ponytail, a green coat, grey shorts and a red satchel. Each is mid-run, arms and legs swung, mouth open, the satchel on the back. `icon_for()`'s silhouette is `schoolchild_a.svg`. |
| Cyclist | `cyclist_{view}.svg` (`side` is the existing `cyclist.svg`): one moving picture, the view read from the rider's own travel, with a `_b.svg` stride frame, in which the two pedal positions swap (rider and bike are one picture, so one phase swaps both), alternated by `gait_is_stepping()`. One cyclist in 400 of a run's one shared bag (at most one a run) is drawn instead from `pelican_cyclist_{view}.svg` and its `_b.svg` pedal frame (`side` is `pelican_cyclist.svg`), chosen per rider as its warning goes up (`EventSpawner.rolls_a_pelican()`, one marble from the bag) and kept for its whole ride: a great white pelican on the cyclist's own bike, path for path, on the cyclist's canvases, so wheels, ground contact and registration are shared and only the rider differs — white with black wing tips gripping the bars, a long yellow bill over an orange pouch, which carry the read at game scale, and orange webbed feet on the pedals. The front view tucks the bill down its chest and the back view turns the head to show it in profile. Both diagonal views use a 40×44 canvas with a (20,44) ground anchor: both northeast wing roots are hidden behind the torso, with their reaches emerging toward the bars, the southeast face shows both eyes, and each orange leg bends forward from its hip to a webbed foot through both pedal phases. In the diagonals and east-facing side view (`pelican_cyclist.svg` and `_b.svg`, 40×42, anchor (20,42)), the whole far leg is painted behind both wheels and every frame part, and the near leg in front of all of them. Each northeast leg keeps its hip and depth across A/B as its pedal position changes; the east-facing near shin or raised foot overlaps the vertical pedal bar. Western views mirror these sources. These pictures are SVG only by the player's word *(minty-hedgehog: "converted to PNG during atlas creation but otherwise it will always stay SVG never become a converted PNG")*: both bakes rasterize them, and no illustrated PNG is made of them. The badge keeps the cyclist's silhouette: the roll changes the rider's picture and what the logs call it, never the warning. |
| Ice cream truck; backing truck | the pictures of its model under `art/illustrated/event-vehicles/`: `ice_cream_truck` with its seller at the window (`VanCrewClock`), and `backing_truck`, its nose at the curb and its tail cut at the wall of the house it backs into. |
| Chatting mother | `chatting_mother_{walking,talking}_{view}.svg`: switches when conversation begins, the view read from her own pacing travel. The old unsuffixed `chatting_mother_walking.svg` stays live only as the badge silhouette; `chatting_mother_talking.svg` is unused once the named views cover it. The walking posture also has `chatting_mother_walking_{view}_b.svg`, a stride frame alternated by `gait_is_stepping()`; the talking posture stays single, since `is_chatting()` freezes her `_process()` for the whole of a conversation and the gait freezes with it. |
| Police car | `art/illustrated/event-vehicles/police_car_{east,south-east,south,south-west,west,north-west,north,north-east}.png` and each one's `_wheels.png`, with `_wheels_1.png` and `_wheels_2.png` for the wheels rolled on in the six ways that show the inside of them, with a picture for each lamp that shines (`_bar_…`, `_grille_…`), with its two front doors open (`_door_…`), and with its long shadow `art/illustrated/long-shadows/police_car_{…}.png`: rendered from a model and drawn by `EventVehicleLook._draw_modelled_vehicle()` in the way `police_patrol` actually heads as it turns along its route, with no picture mirrored. See "The modelled police car" below. |
| Roadblock and closing roadblock | `art/illustrated/barrier-kit/{police,army}_{sidewalk,road,road_open,alley}_{up,across}.png`, and the police's `sidewalk_beyond`: the pieces of the row, laid out over the ground its body closes (`RoadblockPieces`). The man at each end of it is the modelled policeman, and from day 9 the modelled guard. The region's wall is the same row in three bodies: its road body has no guard (`SealPlanner.place_hard_on()`), and at an alley's mouth one stands on the side that faces out (`docs/CITY.md`, "Regions and the wall"). See "What the police and the army put across a street" below. |
| Checkpoint booth and boom (the region door) | `art/illustrated/barrier-kit/hut_{upper,lower,left,right}.png` and `hut_{upper,left,right}_open.png`, by the sidewalk the booth stands on (`EventFootprints.hut_place()`), with the modelled guard on the boards laid for him, his hand raised while he warns her; `boom_{up,across}_{0..5}.png`, from lowered to raised, by the way its street runs. Each has a `_dark` picture, its lamps out, for a city with no power. See "What the police and the army put across a street" below. |
| Abduction | `unmarked_van_{front,back,side,front_diagonal,back_diagonal}.svg` (`side` is the existing `unmarked_van.svg`) and each view's `_wheels.svg`, the tyres the body rides over — see the paragraph above the table. The van is drawn through the same `EventLook._draw_eight_view()` every other vehicle family above uses, `side_faces_west` set since `unmarked_van.svg` is west-authored, and it drives (`EventDef.drives()`), so its heading follows its route and every one of its five views is seen in play, the wheels drawn under the body like the other cars'. The man it lets out is the day's pursuer on foot in his raised-hand picture, and walking back with the passer-by he took he is drawn gripping them, with the passer-by beside him (the next row). |
| Abduction, the held passer-by and the grip | Drawn by `HeldPasserByLook` and `PursuerLook._draw_beside_the_held()` for the man a van lets out walking back to its door with a passer-by he has grabbed (`EventInstance.is_holding_someone()`), the held passer-by first drawn where the walker stood (`EventInstance.where_the_held_stood()`, at most the man's 22px reach from him) and walked from there to its place by the ground he covers, 0.3px for every pixel (`HeldPasserByLook.follow()`, in whole pixels; no clock), which is also how it comes to the next view's place where he turns. Its place is 12px from him: behind him along his heading, except when he walks toward the viewer, where it stands to his near-hand side, 10px over and 6.6px behind (`EventPictures.HELD_AT_BY_VIEW`, an orchestrator's pick, open to the player's overturn). The held passer-by is `art/events/held_passer_by_{front,back,side,front_diagonal,back_diagonal}_{body,trim}{,_b}.svg` (18×38, bottom-centre ground anchor (9, 38), the crowd walker's own canvas, coat and head): a `body` layer in the walker's tintable white and greys, drawn in the coat the taken walker wore (`EventInstance.held_coat()`), and an untinted `trim` layer above it, pulled backward off balance, heels dug in, arms flailing, mouth open; `_b` is the frame with the feet scrabbling, alternated with the first by the ground he covers, as his own is. It faces against the way it is dragged and each file is named for the way it travels, as a walker's is, so `front` shows its back and `back` its face; the side and diagonal views are east-authored and a west sector mirrors them with the man. The men who grip are the modelled policeman and the modelled guard in `hold_{way}_{0..7}.png`, walking with one hand where the held passer-by is drawn, the policeman with the baton in the other. The held passer-by steps as one of the man's legs passes the other (`ModelledFigure.is_passing()`). The pair is drawn with the figure nearer the viewer over the other (the passer-by over him in the back views, under him in the others), and in the side view, where neither is nearer, the man over the held passer-by (the order follows from where its feet stand: over him where they stand lower on the screen than his, the orchestrator's pick, open to the player's overturn). A walker's own 7px shadow goes under the held passer-by. The box a row whose man takes a passer-by draws holds the passer-by anywhere within the man's reach of him and in every view's place (`EventFootprints.drawn_box_of()`). The [review sheet](evidence/brisk-marmot-held-pictures-2026-12-05/README.md) shows every view at game scale and 4×. |
| Robber | `art/illustrated/robber/{stand,alert,lunge}_{way}.png` and `{creep,walk}_{way}_{0..31}.png` and `sprint_{way}_{0..7}.png` in the five ways that are not west, drawn mirrored for the three that are, and `flee_{way}_{0..7}.png` in all eight, and `stand_out_{way}.png` and, but from the side, `stand_on_{left,right}{,_out}_{way}.png` in the five (see "Whoever stands at a barrier" below): 460 pictures on one 46×50 canvas with the ground point at (23, 43), `way` one of `GroundShadow.WAYS`, with the long shadow of each in `long-shadows/robber_*.png`, in all eight ways. `ModelledFigure.robber()` names the picture from his pose, his way and the ground he has covered. `PursuerLook._pose_now()` says the pose for `alley_robbery` and `robber_giving_chase`: standing, hands in his coat, while he waits, breathing and shifting his weight and never looking aside; walking at her slowly with both hands out through his notice, and both held out low while he stands for it; sprinting while he is after her; the lunge once he is within his 38px lunge of her (`EventInstance.is_at_her()`); walking fast once his chase is over. Once he has noticed her, `EventPursuit` keeps `_heading` pointed at her; before that he has nothing else of his own to face, so he faces where she is (`EventInstance.sight_line_to_her()`, through `EventLook.robber_waiting_heading()`), since a man only watching the street is worth nothing next to a man watching her, wherever nothing built stands between them; with a building in the way he has not seen her (his notice needs the same clear line) and keeps the facing he was sited with. The resistance's chalk-mark guard and day 13's roadblock-task guard are this row and are drawn the same. His badge silhouette is `lunge_south-east` for the alley robber and `lunge_east` for the one sent at her. See "The modelled robber" below. |
| Policeman on foot | `art/illustrated/policeman/{stand,alert,lunge}_{way}.png` and `{walk,hold}_{way}_{0..31}.png` and `{jog,sprint}_{way}_{0..7}.png`, and the pictures he stands in with a small motion (see "Whoever stands at a barrier" below), 798 pictures on one 44×50 canvas with the ground point at (22, 43), `way` one of `GroundShadow.WAYS`: one man rendered from a model in each of the eight ways he can face, none mirrored, with the long shadow of each picture in `long-shadows/policeman_*.png`. `ModelledFigure.policeman()` (`src/world/modelled_figure.gd`) names the picture from his pose, his way and the ground he has covered; who draws him says the pose. `PursuerLook._pose_now()` for `policeman_giving_chase`, the pursuer on foot through day 8 (`docs/EVENTS.md`, "The pursuer on foot"): running while he is after her; the lunge once he is within his 38px lunge of her (`EventInstance.is_at_her()`); walking once his chase is over; holding the passer-by he took; standing while he stands with her through a stop; and for the one man a vehicle lets out as a policeman, the cold unmarked van's on day 8, his raised palm for the second before he runs. The one a torn poster sends arrives running and never shows the palm. `FigureLook` draws him running behind day 3's robber, and `CordonOfficer` draws day 12's officers with him, walking and standing. A peaked cap, a police-blue tunic, a black duty belt and a baton, with the police car's own white in his collar and badge. His badge silhouette is `lunge_east`. See "The modelled policeman" below. |
| Robber fleeing | `ModelledFigure.robber()` in his run with the bag, `art/illustrated/robber/flee_{way}_{0..7}.png`: the same man with a snatched red handbag (`#c4503c`, a brown flap and strap, a gold clasp) clamped under his left arm, his hood glancing back over his shoulder. Drawn by `FigureLook._draw_street_chase()` for `street_chase` in the way the chase heads, each picture by the ground covered, with his own long shadow; the policeman behind him is the torn-poster policeman in his run, drawn 64px back along the ground the robber ran. `flee_east_3` is the row's badge silhouette (`icon_for()`), though the row raises no badge. |
| Door guard | The modelled guard (`ModelledFigure.guard()`), running from his first frame, since he charges at once (`PursuerPose.of()`); his arm out once he is within his 38px lunge of her. His warning is drawn before he exists, at the huts: while her walk across a door's line is warning her (for every charger's warning, `ChargerTiming.warning()`; `CheckpointController.warn_at_the_doors()`), the guard standing at the hut across the road raises his hand, palm out (`EventInstance.is_its_guard_warning()`, `CheckpointLook._draw_its_guard()`). He is in the world only once she has crossed a door's line, so the guards standing at the huts' posts stand for his rest, *proposed, not asked for*. His badge is `lunge_east`. The masked man and the guardsman a vehicle lets out share his pictures and his raised hand; the van's guard a task sends and the guardsman a torn poster sends arrive charging and never raise it. See "The modelled guard" below. |
| Guardsman on foot | The modelled guard, posed as the door guard is, for `guardsman_giving_chase`, the same pursuer from day 9; standing through a stop, and walking once his chase is over. The one a vehicle lets out first stands where he got out with his hand raised, for the second before he charges; the one a torn poster sends arrives charging and never shows it. His badge silhouette is `lunge_south-east`, the one picture of the guard no other look's badge already stands for. |
| Night raid | the pictures of its model under `art/illustrated/event-vehicles/`, `riot_van`, parked on its real footprint; its page is held on the day of the raid alone. |
| Army truck | `army_truck_{front,back,side,front_diagonal,back_diagonal}.svg` (`side` is the existing `army_truck.svg`) and each view's `_wheels.svg`, the tyres the body rides over — see the paragraph above the table: `military_convoy` is mobile and follows its own street route, so `EventLook._draw_eight_view()` reads its actual travel heading, `side_faces_west` set since its `side` picture is west-authored. The old `army_truck_end.svg`, drawn for both north and south headings alike, is superseded by the two-way `front`/`back` split and stays on disk unbound. |
| Barricade | `barricade_pile.svg`: repeated improvised debris across the obstruction. |
| Protest | `protester_{view}.svg`, its view read from the rank's own site facing, whenever there is nothing to point at — a mark step or no step at all, `protester_texture()`'s own `PROTESTER` sentinel. The eight `protester_point_*` poses stay exactly as M65 bound them: unmirrored, selected by bearing to the resistance's own objective rather than by this family's view table, and single — they never gained a `_b` frame. The plain rank does: `protester_{view}_b.svg` is its own stride frame, alternated by `gait_is_stepping()`; the row never actually moves today, so it is never reached in play, the same as the leaf blower's above. The old unsuffixed `protester.svg` is both that sentinel and the badge silhouette, so it stays live on both counts. |
| Firefight | `gunman.svg`: mirrored figures form both sides; muzzle flashes are drawn circles, each on its gunman's slice front (`SpreadLook.Front`), redrawn on every frame while the gunmen and their shadow wait for the picture's key. The `gunman_{front,back,front_diagonal,back_diagonal}.svg` views stay unbound: the two shooters face along a fixed local axis by construction (the line between them), which the side view already draws, and `gunman_side.svg` is the same picture as `gunman.svg` — there is no heading a firefight's own composite could ever turn to reach the other three. |
| Fallen-tree seal | `fallen_tree.svg` and `fallen_tree_vertical.svg`: authored whole-street scenes chosen by street axis and fitted to the obstruction. A broadleaf down kerb to kerb, the same species and clumped olive crown as the illustrated street trees: the root plate torn out of one pavement, the trunk across the carriageway, and the crown filling the rest of the street to the other kerb. On a north-south street it lies broadside, root plate on edge; on an east-west street it has fallen towards the camera, root plate face-on at the far end and crown over the near half. Neither file carries a shadow; the row's own body shadow is drawn under it. |
| Car-accident seal | `art/illustrated/car-crash/`, rendered from models at 25 px to a metre, one scene for a street running up and one for a street running across: the two cars nose to nose on the road, each along its street, their long shadow, what lies on the road round them (the marks of the wheels, water, oil, glass, a hubcap and a bumper), and the steam in a loop of 24 pictures. Beside them, in `people/`, the two drivers arguing (7 and 8 pictures) and somebody looking on from each sidewalk (4 each), each picture with a long shadow of its own. `CarCrash` says where everybody stands and which picture shows when; `CrashLook` stands the cars and each person at their own feet, so she passes before or behind each of them. The cars alone are the badge and what the halo traces. The models and how to render them again are in [the evidence folder](evidence/sunny-trout-the-crash-in-the-game-2026-12-24/README.md); the drawings that stood here are in the archive of rejected graphics. |
| Burst water main | `art/illustrated/burst-water-main/`: an old main sprung apart where two of its lengths meet, in the hole it washed out, its water shooting out of the gap and standing a little on the bottom, and a row of barricades with lamps from house to house on either side of the hole, rendered from a model at 25 px to a metre ([the record's folder](evidence/curly-walrus-the-main-washes-out-the-street-2026-12-24/README.md)). For each of the four streets it may stand on, across the screen and up it, with a road and paved (`StreetLoop`), there is a picture of the hole (`across_hole.png`) and a loop of 48 pictures of 50 ms of the water alone, as large as the hole; the rows are the same on a street with a road and on a paved one (`barrier_left.png` and `barrier_right.png` across, `barrier_above.png` and `barrier_below.png` up). The water's pictures hold numbers in place of colors ([VISUALS.md](VISUALS.md), "Colors by number"). `StreetLoopLook` lays each part on a node of its own: the hole and its water sorted from their picture's top, under her, and each row where it stands, on the event's own clock: no two are in step, and one out of view turns none. Nothing of it casts a shadow (its look casts none, `casts_a_shadow()`), the barricades included. In a thought bubble and in a badge it is `icon.png`, the hole with its water, in its colors on the events' own page. |
| The fence round street works | `art/illustrated/works-fence/`: two rows of steel mesh panels on concrete feet from wall to wall, with orange banners and the white plate STREET CLOSED, and between them the street being paved anew: new stones laid up to a line, more on pallets, a plate compactor, the bed of sand drawn off level, a heap of sand with a shovel and a wheelbarrow. Rendered from a model at 25 px to a metre ([the record's folder](evidence/curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24/README.md)), and rendered again by `tools/render-models.sh works-fence`. It stands on a street with no road alone, so it has one picture for a street running up (`up.png`, one part) and one for a street running across (`across.png`), cut into the works on the ground, a part a foot of either row and a part a sign (`StreetLoop`), each with its long shadow. Nothing in it moves. The two pictures are on `street_kit`, the page of the lamps, the lights and the bollards that stand among its feet, so that all of it is one draw call where nobody walks between, and the shadows on the page of all shadows. `icon.png`, one panel with its banner and the plate, stands for it in a thought and in a badge. |
| Moving-van pair | the pictures of its model under `art/illustrated/event-vehicles/`, `moving_van` with its back open and its ramp down: a pair closes both sidewalks of a street, each van along its street. |
| Burnt-out-car seal | the pictures of its model under `art/illustrated/event-vehicles/`: `burnt_out_car_{shut,hood,trunk,rusted}`, four wrecks in turn in a row from house to house, seen from an end on every street, side by side or nose to tail as the street runs. |
| Collapsed-frontage seal | `art/illustrated/house-falls/`, rendered from a model at 25 px to a metre ([the evidence folder](evidence/curly-walrus-the-fallen-house-front-2026-12-25/README.md)): for each side of a house its heap across the street with a long shadow, the gap in the roof's edge (for a west and an east wall also one torn down to the heap, for houses of three floors), and the open front of a house of one, two and three floors with the empty windows beside it. Each is two pictures, the bricks, laid in the color of that house's wall, and everything else over them, so one pair serves all six colors. `StreetLoop` has the heaps and `FallenWall` what is left of the house. In a thought bubble and in a badge it is `icon.png`. The debris segment it takes the place of is in the archive of rejected graphics. |
| Impact crater | `art/props/impact_crater_2x2.svg` (64×64, the seals' crater, `impact_crater`) and `art/props/impact_crater_1x1.svg` (32×32, the crater an explosion leaves, one lane wide, `lane_crater`), not `art/events/`: a hole in the road drawn flat and **centred** on its own ground point through `EventLook._draw_at_anchor()`, which is what makes the two the looks in the catalogue that are ground rather than an object standing on ground. They carry **no drop shadow** for the same reason — a shadow under a hole reads as a mound. The explosion leaves the one-lane hole so that the street's other lane stays a truck's. The `impact_crater_3x3.svg` source stays unbound: no row leaves a crater three tiles across. |
| Explosion badge | `art/events/explosion.svg` (40×40): a burst on the ground and its mushroom of smoke, drawn **only in the screen-edge badge** (`EventDef.Look.EXPLOSION`, `LookSpec.is_drawn_in_the_world()` false), pointing at an escape explosion about to go off out of her sight. Nothing of the explosion is drawn on the street; what she meets there is the crater. |
| Masked pursuer | The modelled guard, running from his first frame and turned to his own travel heading, his arm out within his 38px lunge of her (`PursuerPose.of()`). His warning is his badge before he exists, `lunge_south`, which is what keeps it distinct from the huts' guard (`stand_south`). |
| Steam | `art/illustrated/escape-basement/steam*`, from its model (`SteamLook`): wisps come up over the grate through the 1.2s in which it warns, the cloud stands from wall to wall for the 2s in which it shuts the passage, and its last puffs are off the grate 0.15s after it is over and thin out in at most half of the time to the next blow, so the bare grate is seen in between at every vent. They are on a node of their own, since the event is gone by then (`SteamLook.LastPuffs`). It sorts by the middle of its grate, which is in the room's picture, so the vent is on screen blowing or not. |
| Rat | `art/illustrated/escape-basement/rat_run_*` and `rat_wait_*` (`RatLook`), pictures for every way it goes: its bound by the ground it has covered, and while it waits its nose up and down by the clock: the row `alley_mouse` in the escape's basement (`EventCatalogue.building_rat()`). |
| Loudspeaker mast | `mast.svg` (20×58, bottom-centre anchor): one standing picture, pole and horns, no heading to select — `FigureLook._draw_mast()` draws it through `_draw_simple()` the way `EventLook` draws any single picture. `mast_lamp.svg` (8×8, centre anchor) is a small overlay near the horn housing, tinted by `Sprites.draw_standing()`'s own `modulate` argument rather than baked as a second picture: `Palette.SIGNAL_AMBER` during the repeating telegraph, `Palette.SIGNAL_GREEN` while it speaks, undrawn when `silenced` — the player's 2026-09-23 amendment asking for a visible live/silenced and telegraph/speaking indicator. `sound_pulse.svg` (48×32, source anchor (24, 32)) is drawn above the lamp while the mast speaks — see "Sound lines" in `docs/EVENTS.md`, "The visual vocabulary". |

### Rendering a family again

`tools/render-models.sh` makes the game's pictures of a modelled family again from its model: with no name it lists
the families and the scripts that make them, with names or `--all` it renders them, installs what differs into
`art/illustrated/` (the long shadows and their entries of `shadows.json` with them) and bakes the sheets, and with
`--check` it only says how the render differs from what is installed. A few pixels one step of 255 apart are a
renderer's noise and no difference, in every family (`--help` has the bound): such a picture is named, and stays as installed. The scripts stay in the records under
`docs/evidence/`; the table of families is `tools/render_models.py`. Blender is found on the `PATH` or by `BLENDER`.
The pictures of the street fixtures, of the houses' fronts and of the fronts behind the fire in them are rendered on an
NVIDIA graphics card through CUDA, which the tool asks for unless `--no-card` says otherwise; the processor's render of
them differs by a few levels in some pixels.
The sections below say what each family is.

### The modelled car

The crowd's cars are drawn from one car modelled in Blender:
`art/illustrated/crowd-car/car_{front,back,side,front_diagonal,back_diagonal}_{body,trim,wheels}.png`,
each rendered by one camera, 40 degrees down from level, with only the car's heading turning. It stands
at its **real size beside people**: 88.5 long, 46.4 wide and 34.6 high on the ground, seen 88.5 by 29.8
heading across the screen and 56.9 by 46.4 heading up it (`VehicleFootprint`). The model gives the shape and keeps the car one size through a turn; **the line and the
colors are the drawn street's**: a line 0.8 pixels wide in `#3b2d32` round the car, three steps of
paint, and the glass, lamp and tire colors of the drawn cars.

The three parts are cut so that laid over each other at rest they are one whole picture:

- **The body** is white and gray, and the game's paint colors it, its lines included. It goes on
  under the trim.
- **The trim** is the glass, the lamps, the bumpers and the light strip, and the dark of the wheel
  arches, which goes on behind the wheels so that the body at the top of its bob uncovers
  tire-black and not the road. A wheel on the far side shows only as a sliver over the body's edge,
  and that sliver is trim too, since the wheels are drawn over the body.
- **The wheels** are what is to be seen of the near ones, their outline included: five muted spokes
  over dark gaps in a dim rim. From the side and in the diagonals they come in three pictures, each
  rolled on by a third of the way from one spoke to the next (`_wheels`, `_wheels_1`, `_wheels_2`).
  From the front and from behind nothing inside a wheel shows, and there is one.

**A step of a third reads as rolling forward at every speed the cars drive at**, since the next spoke is
nearer ahead than behind. That holds while the game draws at least 30 frames a second, one for each
tick. Below that a fast car can take two steps in one frame, which look like one step back, so its
wheels flicker or seem to roll backward for a moment. The step is not the true road's: a car is drawn
again at most thirty times a second, and wheels turned by the true road would flicker, or run backward on a fast car.
`RollingWheels` is not the crowd's alone: a vehicle of another kind rendered with these wheels takes
its picture, its bob and its redraw key from there, as the police car does.

The event vehicles that drive, but the police car, keep their drawings, and so do the two crashed cars of a crash
closure; all of these stand at about half their real size beside the crowd's cars. The police car and the vehicles that
park, back into a building or stand burnt out are at real size ("The vehicles at real size", below). The script that
renders the car and the taxi at real size is `render.py` of the
[real-size vehicles' record](evidence/art-real-size-moving-vehicles-2026-12-15/README.md) (`tools/render_models.py`
runs it). The scripts it is made from, the settings, the parts at sixteen times the
size and the captures are in the
[modelled car's record](evidence/tiny-badger-blender-car-parts-2026-12-13/README.md), and those of
the wheels and the arches closed over them in the
[rolling wheels' record](evidence/busy-koala-wheels-in-the-game-2026-12-14/README.md).

### The taxi

One car in ten that the traffic brings in is a taxi: the modelled crowd car with yellow paint, a cream sign and two rails
on the roof, mirrors, black bumpers and sills, and a blank plate at each end, and with no band of checks, no words and
no number. It is modelled on the real cab in `docs/reference/street-fire-escape-yellow-cab-01.jpg` and after the toy one,
whose color is paler. `docs/evidence/busy-koala-blender-taxi-2026-12-14/taxi.py` models it, and `render.py` of the
real-size vehicles' record ("The modelled car" above) renders its ten pictures at the crowd car's size.

- **It is a car in everything but its picture and its paint**: the lane, the speed, the body, the strike, the horn, the
  rim, the marks, the turns and the bob are the crowd car's, and so are its wheels and its long shadow. A taxi on a
  screen is a car's footprint with a taller roof on the side view, and the shadow of its mirrors and its sign is not drawn.
- **Which car is a taxi is read from the agent's own random state when it is dressed** (`CarLook.dress()`, from the state
  `CrowdAgent._dress()` hands every look), and never drawn from it: the paint is rolled all the same, so every other car
  of a seed keeps its paint, place and speed. The yellow replaces the rolled paint (`AgentLook.paint()`), which is why
  `CrowdAgent.clothing_colour()` is the yellow for a taxi.
- **A car is a taxi or not afresh each time the traffic brings it in** (`CarLook.come_in_anew()`, from the same state, no
  further draw), and the paint it rolled when it was placed stays under the yellow, so a car that is not a taxi wears it.
- **The sign dims at dusk with the city**, since the one light of the day (`City._daylight`, a `CanvasModulate`) multiplies
  everything drawn there, windows and a taxi's sign alike; a lit street lamp's glass and light, the glow of a lit
  light for people on foot (`LampShine`) and a vehicle's lamps that shine ("The lamps that flash" below) are the
  exceptions. A sign that stays lit through it would be far brighter than the danger mark over a car, and is not
  drawn.
- **Where a taxi shows**: wherever the live crowd draws its cars, which is the streets of a day, the pan under the title
  and the opening shot (the crowd's own cars driving), a car that has been struck and stands, and the cars of a scene
  recipe, which are dressed as any placed car is. It looks as a crowd car does there. Nothing else draws a crowd car or
  reads its paint: the hints and the thoughts draw glyphs, the crash closure's two cars are drawings, the finale
  has no crowd, and the run log names a car by its kind (`traffic`), never by its paint.

### The modelled police car

The car that patrols, paces at her door in the raid and stops to let a man out is the crowd's modelled
car with measures, paint and a light bar of its own: `art/illustrated/event-vehicles/`, a direct PNG
family with no SVG, rendered by the same camera in the same line and colors.

- **All eight ways have a picture of their own, and none is mirrored**: the light falls on it from one side, and the
  lamps on its roof come on in an order that a mirror would turn round.
- **Its light bar is a black rack on feet, as wide as the roof, a caret whose tip points ahead**, after the
  photographs of real cars in `docs/reference/` (`police-car-side-01.jpg` and the other `police-car-*`): five lamps along it, dark
  they are clear and red by turns, and two small red ones stand in the grille. The
  arms run back, so from the side the lenses are seen one behind the other.
- **Each lamp has a picture of its own for each color it shines in** (`police_car_<way>_bar_<number>_<color>.png`, numbered from the
  car's left, and `_grille_left`, `_grille_right` in the three ways that show the front), the lamp and the light close
  round it, laid over the body while the car is on a call ("The lamps that flash" below). How they are made: `docs/evidence/lilac-lemur-flashing-lights-2026-12-22/`.
- **The body and the wheels are two pictures on one canvas**, the wheels over the body: they stay on
  the ground while the body rides its bob. Two rows below what is drawn are empty
  but heading east or west. The canvases, and where each small picture is laid, are in `police_car_places.json` beside them.
- **Its wheels and their arches are the crowd's cars'** ("The modelled car" above): five muted spokes
  that roll, in three pictures but from the front and from behind, with the arch closed down to the
  tire. `EventVehicleLook` asks `RollingWheels` for the picture, the bob and the term of the redraw
  key, so driving on it is drawn again once in 8 px of road, and one that stands shows the picture it
  stopped on.
- **How big the game takes it to be is not read off the picture**: its ground is `VehicleFootprint`'s, and its side with no
  roof over it decides when it counts as in her view (`ModelledVehicle.standing_size()`).
- **Its front doors have a picture each, open** (`VehicleKit.doors()`), which nothing in the game lays over it yet.
- **It casts a long shadow of its own shape** in place of the ovals (below).

**The lamps that flash.** The police car and the fire engine flash while they are on a call (`EventInstance.is_on_a_call()`;
[EVENTS.md](EVENTS.md), "The visual vocabulary", says when that is). `VehicleLamps` says which lamps shine at a moment of the
vehicle's own clock and how brightly, and `EventVehicleLook` lays each one's picture over the body at that strength: a lamp comes on
at once and at full. After its turn one on the police car's roof fades evenly until just before it comes on again, the fire engine's roof is one
run of eight, four on each side, in the order `5 7 4 2 6 8 3 1`, 0.1 s apart, each with the same long fade. Of its two in the middle of the roof, the two over the headlights and the two at the
back, one comes on every 0.3 s while the other fades; of the two in the police car's grille the other is off. The fire engine's are
`fire_truck_<heading>_lamp_<name>.png` on the canvas of their view (`VehicleKit`): `1` to `8` on
its roof, `m_left` and `m_right` in the middle of it, `front_left` and `front_right` over the headlights, and
`rear_red` and `rear_blue`, each the lamps of both sides, at its back. They are left off the canvas its rim is traced on (`EntityHalo`),
since the light round a lamp is no part of its silhouette.

**A lamp that shines keeps its color at dusk and on the darker days.** The shining lamps are on a canvas item of their own over the body
(`EventVehicleLook.Shine`) with the material a lit street lamp's glass has (`LampShine.laid_material()`), which the day's light does not dim.
A dark lens is part of the body's picture and dims with it.

**The next vehicle of the events comes in through the same door.** `EventPictures.modelled_vehicle()`
answers a look's `ModelledVehicle`: the name of its pictures, the wheels' rolling ones included, its
empty rows, its shadow's ground point and its size. The drawing, the badge, the bob, the measurements and the shadow all ask that one object,
and `tests/test_modelled_vehicle.gd` holds every row that has one to the same rules, and
`tests/test_event_vehicle_wheels.gd` the rolling of those that are cars that drive (`EventDef.drives()`),
and `tests/test_event_vehicle_lamps.gd` the lamps of those that have some,
so a vehicle adds its pictures, its lines in `assets/atlases/membership.json` and in `shadows.json`, one entry there, and
takes its drawings out of the tables.

The model's script, its settings and its measurements are in the
[modelled police car's record](evidence/brisk-toad-blender-police-car-2026-12-14/README.md). The
commands that render its pictures with these wheels, and the captures of it in the game, are in
[its rolling wheels' record](evidence/busy-koala-police-car-wheels-2026-12-15/README.md).

### A door somebody comes out of

**A door somebody comes out of shuts as soon as they are there** (inbox #2673), for every door the game draws somebody
coming out of: it stands open in the first picture they are seen outside in, so that nobody comes through a shut door, and
begins to shut with the next. A door of two pictures, shut and open, is shut in that next picture. Which picture is the first
depends on the clock that draws them, so the rule is counted in pictures and not in seconds or ticks. Her street door keeps it
by the process frame (`DoorOpening`). She is drawn over that door, standing south of it, so the leaf is behind her and nothing
shuts across her.

### The doors of the vehicles

A vehicle that lets somebody out opens a door for them where it is in view. `VehicleDoor` is the one rule: which door the fire
truck, the police car, the riot van and the unmarked van have for the way they head, which picture of it shows, when whoever
goes through it is outside and where they stand then. A door on hinges is shut or open; a sliding one takes 0.15 seconds in
three pictures. It stands open in the picture in which whoever got out is first seen outside and
begins to shut with the next, so it is shut before they run or walk off (a `VehicleDoor.Passage`
follows each opening on the clock that draws it), and two who get out of one door are there together,
side by side and clear of each other's raised hand. The two vans slide a side door on a street running across. On one running up that side is seen edge on, so
heading up the screen their two back doors open, and heading down it the van hides them and there is no picture. A door is a
patch laid over the shut vehicle, wheels and all. The two firefighters in front of the fire truck are a patch too, in every
heading one sees them in, and wear what those outside wear.
The patches, the scripts that make them and `doors.json`, which says where each is laid, are in
[the doors' record](evidence/brisk-toad-the-doors-open-2026-12-22/README.md). **The game draws no door**: each vehicle's
install puts its own in.

### The modelled pedestrian

The crowd's pedestrians are drawn from one person modelled in Blender, by the modelled car's camera and
in its line: `art/illustrated/crowd-walkers/`, a direct PNG family with no SVG, since a striding person
needs a wider canvas than the standing drawing it took the place of. What is drawn is what that drawing
was, one figure with short dark hair, a coat in one of `Palette.COATS` and dark trousers.

- **Two walks of 32 frames**, one posed by hand and one fitted from a motion library, and the
  standing pictures, which both walks share.
- **Whoever stands has a small motion** (inbox #2418 in speckled-marmot), by waits of their own
  (`StandingMotion`): a breath, the chest and the head a pixel down and up again; the weight on one leg and
  then the other, over both; and now and then the head turned a little to a side. The first standing picture
  is the one every stop begins in. The motion is told the time and never where she is, no hand lifts, and
  both soles lie where they are in every picture. There is no blink, since the person wears dark glasses, and
  from the side no weight on a leg, which does not show there. The long shadow stays the standing one.
- **A foot going sideways stays where it is put down.** One cycle of two steps is 34.9px, the ground the
  model's own legs cover, and each frame is drawn on its own place of the ground, at most 0.55px from where
  the walker is. Up and down the screen the foot slides 6px a step and on a slant 4px, since the camera
  shortens the step there and the step rate is the same.
- **From behind the hair covers the ears and reaches the collar**, on the back view and both back
  diagonals; the other views show the ear and the short hair.
- **The canvas is the smallest that holds every stride**, 26×42, and is the same for every picture. How
  big the streets count a walker is not read off it: `WalkerLook.HALF_WIDTH` and `WalkerLook.HEIGHT`.

The passer-by a van's man holds and the people of the events but for the
policeman and the robber keep their drawings. The script that models the pictures and the settings are in the
[modelled pedestrians' record](evidence/teal-osprey-modelled-pedestrians-2026-12-13/README.md); the one that renders
the walks and their shadows in 32 frames, the measurements and the captures are in
[the crowd's walk's record](evidence/leafy-stork-crowd-walks-in-32-2026-12-21/README.md); and the one that renders the
standing pictures, with clips of them in the game, in
[the standing walkers' record](evidence/jolly-penguin-walkers-who-stand-2026-12-22/README.md).

### Whoever stands at a barrier

The policeman and the guard posted at a roadblock, the guard at a checkpoint's booth, the policeman of day 12's cordon who
stands and the robber who waits in his alley **have a small motion while they stand** (inbox #2880; `StandingMotion`, which the crowd's
standing walkers have too, its lengths the parks' people's): a breath, the chest, the arms and the head a pixel down and up again; the weight on
one leg and then the other, over both; now and then the head turned 28 degrees to a side, the body and the feet as they
were; and the policeman's eyes shut for a moment. **The robber never looks aside**, since he faces her while he waits, and nobody does who
has noticed her or whose partner has gone after her (`StandingMotion.keep_the_head_still()`).

- Each has waits of his own, by a clock that is told the time and never where she is, so two at one barrier are not in step.
- What he does next, his raised hand, his run, his walk, is drawn in the frame it begins, whatever he was at.
- The pictures are `stand`, `_on_left` or `_on_right` for the weight, `_out` for the breath, `_looks_left`, `_looks_right` or `_blinks` for the
  head, and the way: 73 of the guard and 21 of the robber in the five ways that are not west, mirrored for the three that are with left and right
  exchanged, and 134 of the policeman in all eight. From the side no weight shows, and only the policeman has eyes to be seen. The long shadow stays the
  standing one.
- The policeman who carries a barrier's poles round the park stands as he is: he has no other picture with them.

The script that renders them from the men's own models, the clips and the measurements are in
[their record](evidence/jolly-penguin-the-guards-who-stand-2026-12-25/README.md).

### The park's people

Who sits on a park's benches, who stands on its grass and the children on its playground are drawn from the
modelled pedestrian and from a child modelled beside it: `art/illustrated/park-people/`, a direct PNG family
with no SVG. Four grown-ups (`ParkPersonLook.GROWN_UPS`: short brown hair, short gray hair, long hair, black
curls) and two children (`CHILDREN`: short fair hair, brown pigtails), dealt in each park once the
places are found (`ParkPeople`), so that the person of their kind nearest to anybody is never their own double and
everybody is there once before anybody is there twice. A double further off is possible: the two at a large
playground's swings look like the two in its sandbox, and a third child there like one of them
(`tests/probes/park_people_places.gd` counts them over thirty cities). None wears glasses, so that a blink shows.

- **A person is three pictures, one over the other**: the coat in grays, the same for everybody and tinted
  from `Palette.COATS`; one person's hands, legs and shoes; and one person's head, which a blink or a turn of
  it alone changes and a breath lifts by a pixel. All three are drawn on the figure's one canvas item.
- **Everybody has a small motion** (inbox #2418 in speckled-marmot), by a clock of their own
  (`ParkPersonClock`, which holds every wait): a blink, a turn of the head, a breath, the weight on the other
  leg, another way of sitting; a child digs or smooths a heap. Each wait is drawn anew from a seed of the
  person's city and place, and the clock is told the time and never where she is, since a person who stirred
  as she came would be a warning. No hand goes over the elbow and nothing flashes.
- **It is drawn anew only when something of it changes, and only on the screen** (`DrawnView`): away from it
  a person keeps their time, and is run on to now on the first frame back in the view's margin.
- **Who sits faces as their bench does, any of the four ways; who stands and who plays faces south, east or west.** Nobody
  who stands shows their back, so there is no picture of it. None is mirrored. A child kneels
  in the sand of a sandbox, where all that it digs lies inside the planks (`Playground.children()`), or is at the swings.
- **At every playground's swings one child swings and another pushes it** (inbox #2847 in gentle-sparrow; `Playground.at_the_swings()`,
  `ParkSwing`), from `art/illustrated/park-swings/`: the child, the western seat and its two chains are one movement, a pendulum of the
  model's own length, 1.7 m from the beam to the seat, 2.6 seconds there and back, slow at both ends, in 32 pictures. The hands of the
  one behind meet the back at the farthest point. Both take the time from one number of their own park, so no two parks swing in step.
  While somebody has the seat, `ParkThing` draws the swings without it.
- **The bench stays when the person gets up**; so do a child's pail and dug sand. A child on a swing gets up only once the seat hangs
  straight down, so it steps off rather than drops, and the empty seat swings out and comes to rest within seconds, its shadow with it.
- **On day 12 the cordon walks the swing park's people out**: a child on their own feet, in two steps and a stand from
  four sides, with the head they played with; a grown-up as the crowd's walker (`WalkerFigure`) in their own coat.
- **The bench beside a path is 48px long and faces any of the four ways** (`ParkKit`, `art/illustrated/park-benches/`);
  `ParkFurniture` says where each stands, and an empty one is drawn by `ParkThing`. Who sits there is the same four people in the same
  poses and motions, seen from the three sides `park-people/` does not have. What of the bench stands before them (the
  near arm rest from a side, the back rest from behind) is a picture laid last. From behind a blink does not show. A
  bench's shadow is one picture with its sitter's.
- **How much room somebody who stands or plays is given is no picture's size** (`ParkPeople.ROOM_FOR`), so a new picture
  moves nobody.

`people.py` renders the pictures and, given `--game art/illustrated`, installs those the game shows with
`places.json`, the ground points and the places of the heads, which `tests/test_park_person_look.gd` holds the
code to. The script and what the motions are is the
[park's people's record](evidence/jolly-penguin-the-parks-people-move-2026-12-19/README.md); the captures, the
placing compared and what it costs are in
[their record in the game](evidence/jolly-penguin-park-people-in-the-game-2026-12-19/README.md).
The two at the swings are `swinging.py`'s, in
[their record](evidence/pebbly-raven-a-child-swings-2026-12-25/README.md), which lists what each part of a swing does and has the clips;
`tests/test_park_swing.gd` holds the code to its `places.json`.
The benches from four sides are `benches.py`'s, in
[the benches' record](evidence/dappled-gecko-benches-as-pictures-2026-12-22/README.md).

### The things of a park

`ParkThings` names each picture and holds its ground point; the parks' trees, the small fountain, the statue, the beds, the lamp and the playground's pieces are drawn from it (`ParkThing`), and nothing in the game draws the rest yet; a park's trash can is the streets' nearly empty one (`ParkBin`). All are rendered from models at
25px a metre, a direct PNG family with no SVG.

- **The hedge fills its tile**, 32px deep and as long as the tile is, 1.2m high, or 60cm round a square. A piece is asked for by
  the sides on which the hedge goes on and the tile's length: 32px in a block, and in the street that a larger park has taken in
  that street's own tiles, 40 and 44 wide or 36 and 48 high. Any two join. An end of the high one stops short of its tile's end, where a gatepost stands. Its shadow is
  cut by the tile, so that no two pieces' shadows lie over each other; the post's is part of the end's.
- **The fountains' water moves** in six pictures laid over the still fountain. The small one is 2.56m across, the larger one, for the
  middle of a large park, 4.8m; its foot is 120 by 77px in a round of gravel of 256 by 176.
- **The pond** lies flat, 301 by 168px with its rim of stones. A breath of wind on it is one of seven patches of ripples, eight
  pictures from still to still, laid over it; `ParkThings` holds how long a picture stands and how often a breath comes. Its two clumps of reeds are pictures of their own, sorted by their feet.
- **The lamp's glass** is a picture of its own, the lit lamp's pixels that differ from the dark one's, so that
  it can be laid over the lamp in its own color at dusk.
- **A way in** is a strip of gravel from gatepost to gatepost, with a row of dark setts on the sidewalk's edge, in parts that fill a
  gap of any length: an end for each post, a middle that repeats and is cut, and the path that leaves it.
- **The bin** is the streets' (`art/illustrated/street-fixtures/`).

`tools/render-models.sh park-things` makes them; the models and the sheets are in
[their record](evidence/sandy-penguin-the-parks-things-as-pictures-2026-12-22/README.md).

### The vehicles at real size

The event vehicles as modelled, 25 px to a metre beside her, stand in the game's pages: the unmarked
van, the army truck, the riot van, the delivery row's delivery van, boxy truck and parked mail truck,
the moving van with its ramp down, the ice cream truck with its seller, the three crews' repair vans with
their sites, their workers and their cones, the truck that backs across a sidewalk, and four burnt-out cars.
**The ones that stand are drawn from them**, as each event's body names them (`BodySpec.vehicles()`); the unmarked
van and the army truck, which drive, are drawn from their look's picture in the table above until the step of
golden-pelican's plan that brings them to real size takes their rows.

`VehicleKit` (`src/events/data/vehicle_kit.gd`) is their table, one row a vehicle: the names of its
pictures, its page, the point its shadow is laid by, and where its doors and the person who moves in it lie
on it. No size is written in it: the box a vehicle is in her view by is worked out from the one table of the
vehicles' sizes, `VehicleFootprint`.
`VehicleKit` names a modelled vehicle's body, wheels and shadow, the police car's included
(`ModelledVehicle`); the police car's numbers are its row of `VehicleKit`, and how large it is taken to be is `VehicleFootprint`'s.
`art/illustrated/event-vehicles/<name>_<way>.png` is the whole vehicle, or the body of one that drives
(the unmarked van and the army truck, in all eight ways, with `_wheels`, `_wheels_1` and `_wheels_2` as
the police car has), `<name>_<way>_door_…` and `_seller_…`, `_worker_…` the small pictures laid on it,
`<name>_places.json` the numbers the table is held to, and `art/illustrated/long-shadows/<name>_<way>.png`
its long shadow, on the vehicle's own page. `tools/render-models.sh <family>` renders one again; what
lays a model's renders out under these names is
[collect.py](evidence/golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23/README.md), and
[the sheet](evidence/golden-pelican-the-vehicles-pictures-at-real-size-2026-12-23/sheet.png) sets each
beside her and beside today's picture. The cable crew's and the power crew's vans are made and laid out by
[their own scripts](evidence/quiet-bunny-cable-and-power-crews-2026-12-23/README.md).

Each family has a page. `vehicle_delivery_and_moving`, `vehicle_ice_cream_truck`, `vehicle_repair_van`,
`vehicle_backing_truck` and `vehicle_burnt_out_cars` are held on every day (`EventPictures.VEHICLE_PAGES`),
`vehicle_riot_van` on the day of the raid alone (`ResistanceHappenings.pages_of()`), and
`vehicle_unmarked_van` and `vehicle_army_truck` are read by nothing until their rows are drawn from them. The long shadow is on the
vehicle's page and `GroundShadow` holds only the shadow page, so what draws a vehicle holds its page for as
long as its shadow is drawn.

### What the police and the army put across a street

Rendered from models at 25 px to a metre, beside her: 56 pictures in `art/illustrated/barrier-kit/`, each with a long shadow (a
booth's two share one, and what has its lamps out has that of its lit picture), on a page of their own held for the whole run (`BarrierKit.PAGE`). `BarrierKit` names each picture and
the point of its canvas that lies on the middle of its ground.

- **Whose it is follows from the walk she is on** (`EventSurroundings.on_the_walk_of()`, `BarrierKit.force_on()`): the police's until day 12, the army's from day 13 and in the escape, however that was begun. The police's are low barriers of pale concrete, end
  to end, with two dark blue stripes that the word POLICE interrupts, and the sign POLICE, ROAD CLOSED; the army's are a wall of
  concrete that reaches her chest with ARMY stenciled on it, a fence of chain link standing on it as high again, posts that end in a Y
  of two arms with two straight strands of barbed wire along each, and the sign ARMY, KEEP OUT. So the two are told apart by the fence and by the stripes. One sees
  the street and a man behind the army's through its mesh.
- **A row is laid out of pieces** (`RoadblockPieces.on()`): sidewalk, road, sidewalk for the one that closes its street, its own
  sidewalk and the road for the open one, one piece at an alley's mouth. **The sign stands on the one that closes its street
  and never on the open one** (`BarrierKit.Piece.ROAD`, `ROAD_OPEN`), so it tells the two kinds apart. On a street running up it stands behind
  the row, to the right of the man there, so that neither hides the other; on one running across one stands on either side, each turned to whoever comes along its own side, who reads it before the barrier; the army's on a street running up hangs on the fence itself, beside the man behind the row. On the lower sidewalk of a street running across the
  piece goes on under the roof. A row lying down the screen is cut into a slice a tile, so that it sorts against her bit by bit,
  and at its men's feet too, so that nothing that lies behind a man is drawn over him (`tests/test_roadblock_men.gd` counts it in every form); behind the army's fence only its mesh and wire lie before him, and nothing over his head.
- **Its men** are policemen until guards walk the city, and guardsmen from day 9, as every pursuer on foot is
  (`EventSurroundings.guards_walk_the_city()`), so from day 9 to day 12 guardsmen stand at the police's barriers. They stand 23 px to either side of a row lying down the screen, and 32 behind and 46 before one
  lying across (`EventFootprints.guard_post_offset()`), level with its middle. How late she may still turn and run from a raised hand
  hangs on these places, since he sets off from his.
- **The booth** shows its front on the upper sidewalk and on both of a street running up, and its back on the lower one, whose foot
  is under the roof. Its guard stands on the boards: before the front on a street running up, beside it on one running across. The
  door stands open for `BarrierKit.DOOR_OPEN_SECONDS` when a guard comes out after her.
- **The boom** goes up and comes down in six pictures of 50 ms (`BoomLook`), from the moment its body goes or comes. On a street
  running across it turns on the upper curb, so the raised arm stands behind what is on the road. A thick yellow beam with red and white
  plates let into it carries a shorter one that hangs 16 cm over the road, so nothing goes under it; between the two hangs the STOP sign,
  fixed in the arm's own plane and turning with it, so it lies on its side when the arm is up. The arm turns on a steel cabinet that begins at the
  curb, a short counterweight behind it, and rests in a fork; a signal beside the cabinet shows red until the arm is wholly up and then
  nothing. On a street running across the arm is seen from its end, with red and white round its outer edges, and is cut in three
  (`BarrierKit.BOOM_CUTS`): what hangs over the upper lane lies before a car in it and behind one in the lower, and the fork at the
  lower curb stands before both. On a street running up it is cut in two (`BarrierKit.BOOM_FOOT`): the cabinet and the counterweight stand
  before the booth beside them and are drawn over it, and the booth's sandbags leave the weight the ground it sinks to.
- **With the city's power off** (`Blackout`, `EventManager.switch_power()`) the booth's lamp and window and the signal beside
  the boom are dark.
- **What counts as having met one** is a size of its own (`EventPictures.BARRIER_STANDS_AS`, `BOOTH_STANDS_AS`,
  `BOOM_STANDS_AS`), so a stove pipe or a sign above it does not say when she has seen it.

The script is `render_kit.py` in [the record of the army's barriers and the boom](evidence/curly-walrus-the-army-barriers-and-the-boom-2026-12-24/README.md),
which takes the booths and the frame from `docs/evidence/curly-walrus-the-roadblock-and-the-checkpoint-2026-12-24/`, whose README has the bodies
beside the feet of the pictures.

### The modelled policeman

The policeman on foot is one man modelled in Blender, in the uniform, the size and the line he was drawn
with, wherever the game shows him: `art/illustrated/policeman/`, a direct PNG family with no SVG.

- **Eight ways and no mirror**: his badge and his baton are on one side of him.
- **Six poses**: standing, the raised palm and the lunge, one picture each; the motion library's walk and the walk
  with a hand on somebody, 32 pictures each; and its sprint, eight.
- **A gait's picture is the ground he has covered**, so nothing lifts him in a bob: one cycle of two steps is
  38px in both walks, what his legs cover, whichever way he goes (`ModelledFigure.WALK_CYCLE`), 2.1 cycles a second at a
  cordon officer's 80px/s, and 117px in the sprint, three steps a second at a chase's 175.5px/s
  (`ModelledFigure.SPRINT_CYCLE`). His sprint was picked at three, and the pictures show a foot that covers 86.7px, so it
  slides forward by a quarter of the way while it is down.
- **Walking sideways, a foot stays where it is put down until it lifts** (inbox #2499 in plush-beaver), as the crowd's
  and the parents' do: he is drawn anew in every drawn frame, between two ticks as well, on the ground where the
  picture that shows belongs, at most 0.6px from where he is (`ModelledFigure.off_his_ground()`). Up and down the
  screen the pictures show less of a step than he covers, and the foot slides 11px a step, on a slant about 4.
- **A walk has half as many shadows as pictures**, and each is laid on the ground its own picture belongs on, so
  the shadow's foot is the one he stands on. A run is eight of both, drawn on the tick and where he is.
- **His arm is out only as he lunges**, the last 38px before her (`EventDef.standoff_reach()`), and he
  reaches with the hand that is seen, so the baton changes hands as he lunges south-east, west or
  north-west.
- **He is put down out of sight by everything he draws, his long shadow included**
  (`ModelledFigure.shadow_box()`, read by `EventFootprints.footprint_of()`). Whether enough of him is in view
  for her to have met him is asked of a size of its own (`EventPictures.MODELLED_FIGURE_STANDS_AS`, 34×44), not
  of his canvas.
- **`ModelledFigure` asks nothing about who he is.** One figure is one set of data: the word in his files, his
  ground points, his gaits (how many pictures and shadows, the ground a cycle covers), and the poses that are the same from both sides, which are
  drawn mirrored going west. The policeman names none of those, the guard all of his.
- **On day 12 he carries the barrier's poles** (`CarriedPoles`, `art/illustrated/policeman-carrying/`): the same man in
  the same 32 pictures of his walk and standing, with the bundle under one arm. His other arm, which drops the poles and
  fetches the next, is a picture of its own laid over him, at seven moments of its way (`DroppingArm`), so that it moves
  while his legs walk on in their own time. Four ways, since he goes along a park's four sides, with the barrier at his
  right (`right_`) and at his left (`left_`), none mirrored: `{side}_{way}_{0..31}.png` him, `{side}_{way}_{state}_{0..31}.png`
  the arm, and `stand` for a number where he stands. Where each arm's picture is laid and where its hand is, the render
  writes into `assets/cordon_hands.json` (`HandPlaces`). His shadow is his plain walk's. The pictures have a page of
  their own, `cordon_men`, held on that day alone (`ResistanceHappenings.pages_of()`). `carrying.py` and `cut.py` in
  [their record](evidence/silver-elk-police-drop-the-poles-2026-12-22/README.md) make them, by
  `tools/render-models.sh policeman-carrying`.

`render.py` in the [record of putting him in the game](evidence/quiet-puffin-policeman-in-game-2026-12-14/README.md)
renders every picture and every shadow but the walks', which `render.py` in the
[record of the men's walks](evidence/leafy-stork-men-walk-in-32-2026-12-21/README.md) renders from the same model, his,
the robber's and the guard's; the model itself is in
[its own record](evidence/quiet-puffin-blender-policeman-2026-12-14/README.md).

### The man who shouts and the man with the leaf blower

Two men modelled in Blender on the body of the crowd's people, at the crowd's size, each a direct PNG family with no SVG.

- **The man who shouts** (`art/illustrated/shouter/`) is an old man: as tall as the crowd's men and thin, a hood up over gray hair, a
  short gray beard, one long worn coat in the hood's own dark brown. He is a `ModelledFigure` with two gaits: **he mutters** over
  one walk of 32 pictures (`Pose.WALKING`) and **he rants** over two (`Pose.RANTING`), his mouth open and shut, his fist and then his
  finger shaken beside his head, the other hand at his coat. One walk covers 30px, a second at his pace.
- **He rants while his noise is loud**: `Rant` begins a rant at the end of a walk in the rising part of his beat, so its two walks lie about the
  top of it (`FieldSpec.into_a_beat()`), and once he walks off for good, silent, he only mutters. Five ways are rendered and the western ones mirrored **in the same picture**
  (`Gait.going_on_as_he_turns()`), where the others go half a cycle on, so his hand does not jump as he turns round at the end of his beat.
- **The man with the leaf blower** (`art/illustrated/sweeper/`) has a look of his own
  (`LeafBlowerLook`). He stands and sweeps the tube there and back in 40 pictures of 50 ms on the event's own clock, so a
  paused game holds him; four ways, the ones a street runs, and none mirrored, since the blower is on his right. He faces the way the
  traffic beside him goes, and on a junction's corner away from the road (`PlanBuilder.parked_heading()`). No leaves lie before him and none
  fly (inbox #2809 in grassy-pelican).
- **A pale puff of air comes out of the tube** (inbox #2825 in bouncy-bunny): it begins at the tube's mouth, follows the sweep, widens and thins out within a
  tile. It has a picture for each of the 40 steps, since it goes away from him on both ways of the sweep, drawn by the same look over him, or
  behind him where he faces up the screen. It has no body and no shadow, and his rim does not trace it.
- Their badge and thought pictures are one picture of each (`EventPictures.YELLER`, `LEAF_BLOWER`).

`tools/render-models.sh shouter leaf-blower` makes both: `render.py` in [the old man's record](evidence/curly-walrus-the-old-man-who-rants-2026-12-24/README.md),
in [the leaf blower's](evidence/curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24/README.md), and `air.py` in
[the air's](evidence/jolly-wombat-the-air-out-of-the-blower-2026-12-25/README.md).

### The dogs and the man who walks one

One dog modelled in Blender, three breeds of it, and a man on the body, the size and the walk of the crowd's people, each a
direct PNG family with no SVG and a `ModelledFigure`. **The three dogs are told apart at a glance**: the walked one is tan with a
red collar, the loose one white and brown and drags its leash, the one that comes at her is larger, black, with ears that
stand and no collar.

- **A paw or a shoe stays where it was put down whichever way they go**: a cycle covers as much less of the map up and down
  the screen as the camera shortens it (`Gait.as_the_camera_sees_it()`), and the picture is the ground covered, so a faster
  dog steps faster. As they turn their legs go on in the step they are in (`ModelledFigure.Legs`). A dog's western ways are mirrored; the man holds the leash in his right hand and is rendered in all eight.
- **The dog walker and his dog** (`art/illustrated/dog-walker/`, `walked-dog/`; `DogWalkerLook`): the dog goes ahead of him
  and a little to his right, and comes round a corner over the ground he covers. It barks when its noise is loudest
  (`DogLook`). Neither is ever drawn standing: the event never stops.
- **The leash is a line in code** (`Leash`), from his hand to the collar, or from the loose dog's collar to the ground and
  along the ground the dog ran (`EventTrail`). The places of hand and collar are the render's own.
- **The loose dog** (`loose-dog/`; `LooseDogLook`) runs in 24 pictures to a bound.
- **A dog that runs covers more ground in a bound than its legs do** and flies the rest: it goes 2.9 bounds a second, the
  one that comes at her 2 (across the screen; half as many again up and down it, where the camera shortens the ground). While a
  paw is down the pictures go by with the ground, so that it stays where it was put, and in the two parts of a bound in which
  all four are in the air they go by more slowly (`ModelledFigure.Gait.flying_farther()`). The picture is the drawn frame's and not
  the last tick's.
- **The dog that comes at her** (`charging-dog/`; `ChargingDogLook`) says by its stance what comes: it sits, stands up and
  comes round to her, warns with its head low, its teeth bared and its hackles up, runs flat out, and trots off once it lets
  go. Where something stops it in its run it stands, and never hangs in the air in a bound. **Coming down the screen it is posed for the camera** (`coming_at_her()` in `dog.py`), head up and forelegs wide, or a
  low head hides the legs and leaves a dark oval. Sent at her, its long shadow comes out from under it over its
  first 32 px, so that no tip of it is in her view as it is put down.
- **What each is in play is not what its picture fills**: the sizes play reads are constants (`EventPictures.stands_as()`,
  `CHARGING_DOG_WARNS_AS`, `CHARGING_DOG_ARRIVES_AS`).
- **On a badge and in a thought** each dog is one of its own pictures, `badge.png` in its folder, cut to what is drawn on it so
  that it is shown as large as there is room for (`EventPictures.WALKED_DOG`, `LOOSE_DOG`, `CHARGING_DOG`). The black dog's
  has a pale line round it: the badge's ground is dark too. The walker's badge is a picture of his walk (`DOG_WALKER`).

`render.py` and `pack.py` in [their record](evidence/curly-walrus-the-dogs-and-the-dog-walker-2026-12-24/README.md) make all of
it, by `tools/render-models.sh dog-walker walked-dog loose-dog charging-dog`.

### The modelled robber

The robber is one man modelled in Blender, in the dark hood and coat he was drawn with, wherever the game shows
him: `art/illustrated/robber/`, a direct PNG family with no SVG.

- **Seven poses**: standing with his hands in his coat, both hands held out low, and the lunge, one picture each; the slow
  walk at her with both hands out and the fast walk he leaves at, 32 pictures each; the sprint and the run with the
  handbag, eight each.
- **Five ways and the west mirrored, but for the run with the handbag**, which is under his left arm whichever way he
  runs and so has all eight. Nothing else about him is on one side; he reaches with the near hand, so his
  reach changes arms with the mirror. A mirrored picture laid over the one
  rendered for real differs by at most 12 of 255 levels. A mirrored gait is half a cycle on, so the leg that steps is
  the same one in his picture and in his shadow. **His long shadow has all eight ways in every pose.**
- **One cycle of two steps is 38px in both walks**, two steps a second at the slow one's 40px/s, and 117px in both
  runs, and his foot stays put going sideways, all as the policeman's.
- **His hands are out only as he warns her and as he lunges**, from 38px of her until he has her at 26, about a tenth
  of a second; between the two he sprints.
- **He is put down out of sight by everything he draws, his long shadow included**, as the policeman is, and the
  resistance's own placing of the man at a chalk mark takes it in too (`ResistanceDirector.GUARD_BOX`).
- **How big his warning stands is not read off his canvas**: 26×44 (`EventPictures.ROBBER_WARNS_AS`) decides when his
  warning would stand in her view, which is when it may start.

`render.py` in the [record of putting him in the game](evidence/quiet-puffin-robber-in-game-2026-12-15/README.md)
renders every picture and every shadow; the model itself is in
[its own record](evidence/quiet-puffin-robber-changes-2026-12-14/README.md).

### The modelled parents and the stroller

The run's parent pushing the stroller is drawn from models in Blender, by the crowd's camera and in its
line: `art/illustrated/{mother,father,stroller}/`, a direct PNG family with no SVG. She wears a red coat and jeans, her
brown hair in a ponytail, he a blue overshirt, and his brown hair is short.

- **The stroller is one solid thing that only turns**, seen by the same camera as the parent, and both
  hands are where its bar is in every picture. So it stands at the place of the view that is drawn and never
  between two of them, and its shadow, the baby's cue and the debug overlay stand there with it.
- **Sixteen directions, none mirrored** (`SixteenDirection`; inbox #2485 in teal-ferret): her hair and his are combed to one
  side, and the light comes from one side. The crowd and every other family have eight. By the keys a turn shows each way
  between in its order, a tick each; one begun off the middle of a way, on a stick or a thumb, can pass one by, a step of
  45 degrees, since the hold of 5 degrees keeps a way that much longer.
- **Standing, a walk of 32 frames and a run of eight.** The head nods 12 degrees, over a neck that stays
  upright, and the ponytail hangs still.
- **Walking sideways, a foot stays where it is put down until it lifts** (inbox #2515), in both parents: the cycle is the
  ground each model's own legs cover, the frame is picked anew for every drawn picture and not once a tick, and the
  two are drawn where that frame belongs. Going up and down the screen the frames show a step at 0.42 of its length
  and the cycle is the same, so there a foot slides about 14px a step, and on a slant about 10px (worked out, not
  measured). The player allows some sliding up and down the screen ("the planting requirements are less strict",
  inbox #2515 in olive-hawk), and how much is theirs to judge; `--step-rate` tries other rates.
- **Her back is upright from the side**, leaning a little into the push, with the hood flat on it and the coat cut
  straight behind (inbox #2363 in silver-rabbit).
- **The wheels have spokes and roll as the crowd's cars' do** (`RollingWheels`): three pictures, each a third of
  the way from one of the four spokes to the next, one step in 8px of ground, so a tick never skips one, at a run
  either. The spokes are muted and a wheel is 8px wide, so it hardly shows, and going north and south not at all.
- **From the side the near wheels and the shoes end on one height** (PLAYTEST-65), with the bar in the hands: the camera
  looks down a little, so the stroller is modelled small enough for it, and its ground is two pixels up the screen from
  the parent's.
- **Going south the stroller has no bar**, which would stand as a black edge over the hood (minty-hedgehog #442). The
  hands show at the hood's upper edge. In the ways beside the south it has one: it stands before the parent's coat there, with a
  hand on either end.

The walk's 32 frames, how they are rendered and what they cost are in
[their own record](evidence/leafy-stork-parents-walk-in-32-2026-12-21/README.md). The scripts, the settings and the captures are in the
[record of the parents in the game](evidence/golden-magpie-parents-in-game-2026-12-14/README.md), and the model her
pictures are rendered from, with her back upright, is in
[a record of its own](evidence/amber-tapir-her-torso-upright-2026-12-15/README.md). The eight ways between are
rendered by [another](evidence/polite-raven-sixteen-ways-2026-12-26/README.md).
### The modelled parents carrying the baby

In the escape the run's parent has the baby in their arms: the same model as pushing the stroller, with the same face, hair,
clothes, legs, walk and size, and arms as long; only the arms, the lean of the back and the turn of the head are posed
anew. `art/illustrated/{mother,father}-carrying/`, a direct PNG family with no SVG.

- **The baby lies in the bend of the left arm, its feet ahead, the right hand under it**, in the stroller's blanket and cap. Both palms lie on
  the blanket in every picture; the script measures it and stops where one does not.
- **The baby's face looks out at whoever sees it**: its head is turned by up to 28 degrees from view to view, less than the
  parent turns, so that both its eyes show from the south, the south-east and the south-west. From behind one sees the bundle past the arm.
- **She looks down at the baby as she stands**, walks with the nod she has pushing, and runs leaning over it, her eyes ahead.
- **The run has 32 frames**, as the walk has, for eight pushing: each is put down on its own ground, so the whole parent goes on by
  2.3px at a time, and with fewer that shows as a jerk beside the camera.
- **Each parent's carrying pictures are a page of their own** (`mother_carrying`, `father_carrying`), held in the escape in
  the place of the pushing page.

The model, the script and the captures are in the
[record of the parents carrying the baby](evidence/golden-magpie-parents-carrying-the-baby-2026-12-24/README.md).
### The modelled guard

The guard is one man modelled in Blender, in the green coat and the dark visored helmet he was drawn with,
wherever the game shows him: `art/illustrated/guard/`, a direct PNG family with no SVG. He is posted at a roadblock and at a
checkpoint's hut and door (`RoadblockLook`, `CheckpointLook`), and he is everybody who comes after her on foot but
the policeman and the robber, the masked man of the escape among them (`PursuerLook`).

- **Seven poses**: standing, the raised hand and the lunge, one picture each; the motion library's walk and the
  walk with a hand on somebody, 32 pictures each; its sprint and its jog, eight each.
- **Five ways and the west mirrored, in every pose**: nothing about him is on one side. A mirrored gait is half a
  cycle on, so the leg that steps is the same one in his picture and in his shadow. **His long shadow has all eight
  ways in every pose.**
- **One cycle of two steps is 38px in the walk and with somebody in his grip, 117px in the sprint and 164px in
  the jog**, which is two steps a second at 175.5px/s (`ModelledFigure.JOG_CYCLE`). Walking, his foot stays put going sideways, as the policeman's.
- **What he does is chosen in one place**, `PursuerPose.of()`: his hand raised while he stands for his notice, the
  sprint while he is after her, his arm out from 38px of her, and once his chase is over the way he leaves. A
  roadblock's guard leaves at the jog, his partner of the far post with him, since they go at the pace he chased her
  at; every other guard walks off.
- **Each posted guard stands on his own feet over his own shadow**, at a node of his own at a roadblock and beside
  the hut at a checkpoint.
- **How big he stands is not read off his canvas** but is a size of its own: 22×44 posted
  (`EventPictures.GUARD_STANDS_POSTED_AS`), which is how far from the band he is posted, 26×44 with his hand raised
  (`GUARD_WARNS_AS`), which is when his warning may start, and 36×44 for one who comes after her
  (`CHASING_GUARD_STANDS_AS`).

`render.py` in the [record of putting him in the game](evidence/quiet-puffin-guard-in-game-2026-12-15/README.md)
renders every picture and every shadow, from the model of
[its own record](evidence/quiet-puffin-blender-guard-2026-12-14/README.md).

### The long shadows

What the modelled people, cars and street fixtures cast, the crowd's, a park's, the policeman, the robber, the guard, the police car and the lamps, lights, boxes, hydrants, bicycle stands and bins of the street:
`art/illustrated/long-shadows/`, pictures rendered
from the same models, a direct PNG family with no SVG. A shadow is the model pressed flat onto the
ground along the light, half its height to the west and half to the south, and drawn in `Palette.SHADOW`,
so it falls the way a building's does and starts at the feet or the wheels.

- **A picture for each of the eight ways somebody faces, and none is mirrored**: a mirrored one would
  fall toward the light. `GroundShadow.cast_picture()` has no mirror to ask for.
- **The parents and the stroller are modelled and have none yet**: they cast ovals (the queue entry golden-magpie
  keeps it).
- **A picture for every frame of a walker's two walks**, and one a way for standing, so the shadow steps with the
  walk. `WalkerFigure.cast_on()` names it from the same walk and frame as the body.
- **A park's people cast one for each pose, or each way of playing** (`park_*.png`, `ParkPersonLook.cast_on()`),
  the bench, the pail and the heaps in the same picture as the person, since two shadows over each other are
  darker than one. Between two ways of sitting it is the nearer one's. Canvas and point stand in `places.json`
  beside their pictures.
- **One canvas for all of a kind**: 38×31 with the feet at (26, 7) for the crowd's walkers, 49×32 with the
  feet at (35, 6) for the policeman and for the robber, 51×31 with the
  feet at (37, 6) for the guard, 48×33 with the middle of its ground line at (27, 24) for the police
  car, and 94×63 with the middle of the car's ground line at (53, 48) for the crowd's cars, which
  `CarLook.cast_on()` lays on `CarLook.ground_line()`, the line the car's own picture stands on, through a
  turn too. Canvas and point of the crowd's and of the police car stand in `shadows.json` beside the
  pictures, and the suites hold the three points in the code (`WalkerFigure.GROUND_POINT_ON_THE_SHADOW`,
  `CarLook.GROUND_LINE_ON_THE_SHADOW`, `ModelledVehicle.ground_point_on_the_shadow()`) to it.
- **Another length** is the constant `LENGTH` of `shadows.py`, which `car_shadows.py` and, through it,
  `police_shadows.py` read too, and the policeman's, the robber's and the guard's renders' own `LENGTH`, and `FALL` of
  the corner's `corner.py`, by which `people.py` presses those of a park's people; the fixtures' `shadows.py` (below),
  which reads the `LENGTH` of the walkers' script, is the eighth. Then a run of all eight scripts, so that nobody keeps
  the old length, **the fixtures' last**: `shadows.py` of the walkers writes a whole new `shadows.json`, so the entry
  `car` is put back with the canvas and the point that `render.py` writes, and `police_car` with those
  `police_shadows.py` writes, and the fixtures' script puts its eleven entries into it with `--into` and keeps every
  other one. Their pictures go in the place of these, the walkers' from `render.py` of the crowd's walk's record (below), since `shadows.py` alone renders eight frames of each walk, the crowd's cars' from `render.py` of the real-size vehicles' record and the police car's from
  `police_shadows.py`, since `shadows.py` and `police_car.py` render them with open arches. Then the points in the
  code, and `RoofSilhouettes.FALL`, the length of the shadows on the roofs, which is this one seen in the picture.
- **The street's fixtures cast one too**, 39 pictures named as the picture they stand under but for its state, a lamp's `_lit`, a light's colors and the bin's three fillings sharing one: `street_lamp_<way>`, `signal_<way>`,
  `walk_<way>`, `hydrant_<way>`, `mailbox_<way>`, `relay_box_<way>`, `news_boxes_<way>`, `bicycle_<way>`, `post`, `bike_stand_{across,up}`, `bin` and `bin_over_{a,b,c}`; the trash on the ground has none. They are made by `shadows.py` of
  the [fixtures' record](evidence/spotted-moose-the-fixtures-as-pictures-2026-12-19/README.md), which runs the walkers' two scripts on the fixtures' models, one canvas to a kind with the middle of the foot at its `anchor` in `shadows.json`
  (`street_lamp` 76×67 at (69, 4), `signal` 61×57 at (56, 4), which `TrafficLight.SHADOW_FOOT` holds and the head's `GroundShadow` lays on its foot, as a street lamp's does by its row of `FixtureKinds`, `walk_light` 48×44 at (43, 4), which `WalkLight.SHADOW_FOOT` holds, `hydrant` 18×14 at (14, 2), `mailbox` and `relay_box` 31×26 at (23, 5), `news_boxes` 50×37 at (33, 11), `bicycle` 47×34 at (28, 12), `post` 16×14 at (13, 2), `bike_stand` 33×24 at (20, 8), `bin` 31×27 at (24, 5)).
  The shadow of a lit lamp is the unlit lamp's, 13 pixels of 532 apart. Under `--polygon-shadows` a traffic light, a light for people on foot and a street lamp each fill one oval under the foot.
- **Two shadows over each other, and a shadow inside a building's, are darker than one.**

Everybody who is not drawn from a model keeps the oval. `shadows.py` renders the walkers' pictures, and
`render.py --only shadows` of [the crowd's walk's record](evidence/leafy-stork-crowd-walks-in-32-2026-12-21/README.md)
has it render the 32 frames of each walk that the game has; the
script, the settings, the measurements and the captures are in the
[long shadows' record](evidence/coral-hedgehog-long-shadows-2026-12-14/README.md). The crowd's cars' are rendered with
their pictures, by `render.py` of the [real-size vehicles' record](evidence/art-real-size-moving-vehicles-2026-12-15/README.md), and `police_shadows.py`
the police car's, in [its rolling wheels' record](evidence/busy-koala-police-car-wheels-2026-12-15/README.md).

## Prepared SVG assets without runtime bindings

These files are intentionally available to their named designs, but a search of runtime sources,
scenes and resources finds no binding. Keep them here until the owning implementation selects them;
moving them into the live tables early would hide unfinished integration.

The [vehicle diagonal source sheet](evidence/svg-vehicle-diagonals-review-2026-09-10.png)
shows the authored front/rear diagonals at native size and 3× for human review. It is a source
comparison, not a gameplay capture.

The [complete vehicle, animal and rider source review](evidence/svg-vehicles-2026-09-10/README.md)
adds all eight facings, tint composites and wing phases. Its `facings.csv` records exact source
paths, mirrors, canvases, anchors and alpha bounds; several canonical van side pictures face west.

The [environment source review](evidence/svg-environment-2026-09-10/INVENTORY.md) lists the
interior, ground, roof, frontage and prop sources it reviewed in `sources.csv`, with native
canvases, anchors and alpha bounds. It includes tile repetition, facade overlays and chalk on
pavement.

**These reviews and the people matrix below record sources, not bindings.** Each gives a source's
canvas, anchor and alpha bounds as it was reviewed; which of them the game reads is this
catalogue's to say and nobody else's, and a source redrawn since its review carries its current
registration in the live tables above.

The stair kit's own live binding is documented in "Interior (the escape scene)" above; this
paragraph is its history. Stair construction followed the supplied lateral-flight references,
`docs/reference/stairwell-switchback-interior-01.jpg` and `fire-escape-switchback-exterior-01.jpg`,
walked one 32×32 tile at a time rather than drawn as a single picture — the player rejected a
whole-module stair, a 64×64 picture of both flights and both landings of one shaft, in PLAYTEST-54
because a tile is what a `TileMapLayer` can make walkable, and one picture cannot be (see
`docs/evidence/archive/rejected-graphics/stair-down-module-superseded-2026-09-10/README.md`, the
archived module and the reasoning). **The archived module is called `stair_down.svg` and is a
different picture from the basement's**: that was the 32×32 front-facing stair
of the time, the archived one is the 64×64 whole switchback. The
[stair source and assembly review](evidence/svg-sideways-stairs-2026-09-10/README.md) documents
the retired module's own sources; the [M112 stair tile review](evidence/m112-stairs-2026-09-10/)
shows the kit at native and 3× scale and one assembled flight.

The [people source matrix](evidence/svg-people-2026-09-10/PEOPLE-MATRIX.md) names every body,
trim, gait and action source and its registration. Native/3×
sheets show each layer and all eight composed facings. A pointing pose's suffix describes the
arm direction; ordinary movement suffixes describe the body's facing.

| Owning design | Prepared assets, dimensions and registration |
|---|---|
| dotted-lemur, three cues on one screen (the alley's own tile picture) | `art/tiles/alley_draft.svg` is a 32×32 paving alternative for comparison; the live alley tile is the runtime alley. |
| grassy-beaver, a day one that teaches (the thought bubbles over her) | **In the game in Rust the bubbles are the street signs of the next row; these pictures are the old game's**, and there a loud van's bubble alone still draws the cloud, the slim and the U-turn arrow and the sound lines (`figures/src/thought_look.rs`). Drawn by `ThoughtBubble` over her: the frame, one picture and at most one sign beside or on it. `art/ui/thought_bubble.svg` (66×46, bottom-centre anchor (33, 46), the lower trailing dot's foot) is the bubble's frame, a paper-white cloud in the vocabulary's near-black outline; its paper is 44×20 centred on (33, 18). A picture alone is fitted in the paper's middle 34×20; with a sign beside it, in what the paper leaves of two pixels and the sign's seat (28×20 for a seat of 14), the sign in a seat as wide as itself and never under 14, two pixels from the picture, the pair centred on the paper (beside the slim arrow lying sideways, 18 wide, the picture's box is 24×20 and a wider picture, the dog at 26×20, shrinks to fit it). A sign is laid at its own size, never scaled, and is a region of the same `ui` page (`HintSigns` says which hint carries which): `art/ui/hint_sign_question.svg` (10×16, a question mark in the outline's near-black, beside the chalk mark) `art/ui/hint_sign_noise.svg` (12×20, three open amber arcs over their dark backing, the loudspeaker's sound pulse drawn for a small seat, beside the thing under the amber caret in the walk-wide bubble) and the two arrows, in the same blue (`#3d78b8`) over the outline's near-black, one picture each laid in clockwise quarter turns so it points up, down, left or right (`SceneryDrawer.draw()` is told the turn): `art/ui/hint_sign_turn.svg` (14×14, a U-turn arrow drawn with a large head pointing left and a small hook on the right, beside the barrier in the turn-back bubble and beside the park tree in the wrong-way bubble, the head pointing the way to go and being what reads at bubble size) and `art/ui/hint_sign_move.svg` (18×8, a slim arrow drawn pointing right), which is laid **on** the crosswalk of the cross-the-street bubble, at the picture's middle, which stays fitted as it is alone, and **beside** the thing of a *cross* thought in place of the sound lines, pointing across its street (the U-turn arrow where the far sidewalk lies behind the way she walks). An arrow beside a picture that points left stands to the left of the picture, any other sign to its right. The picture is the thing as the street draws it, taken from where the street takes it (`HintPictures`), the crosswalk excepted: the park tree (`props/tree_a`, the way to the park and the wrong way), for the crosswalk its stripes, a glyph of their own on the `ui` page, laid the way the street runs on the screen and one picture on every street, a signalled crossing on the main road included, each 68×40 (twice the bubble's scale, fitted at 0.5, one texel to a screen pixel at the game's zoom of 2) in the crosswalk tile's asphalt and bars and the kerb tile's sidewalk and curb: use the crosswalk shows the pram she pushes, the stroller's own region as the bake draws it (`illustrated/stroller/east` in profile where the street runs up the screen, `illustrated/stroller/south` from the front where it runs across it), at its own size and centred, standing on a short band, its wheels on the stripes, `art/ui/hint_crosswalk_band_upright.svg` (five upright stripes with a curb and a strip of sidewalk at either end) and `art/ui/hint_crosswalk_band_stacked.svg` (the sidewalk's edge and its curb above three short stacked stripes), the paper showing above each band; cross the street shows the crosswalk's stripes with no pram, its arrow lying on them in the pram's place, `art/ui/hint_crosswalk_upright.svg` (four upright stripes between their curbs) and `art/ui/hint_crosswalk_stacked.svg` (three stacked); the review sheet that chose them, with the two options not built, is `docs/evidence/brisk-squirrel-crosswalk-glyph-2026-12-03/`; the barriers of a closed street across its road, lamp to lamp, with the sign behind them (`HintPictures.CLOSED_ROAD`, cut out of `street-fillings/barrier_up_near`; turn back at a road closure), the shut park's own fence with its sign (three panels of `closures/barrier_across` and the park's mounted sign; turn back at the fenced park), for the body she is against, the thing under the amber caret or the door in sight its thought picture (`EventPictures.thought_picture_of()`, a `ThoughtPicture` that lays each part at its own size where the street lays it; turn back at a seal, walk wide, walk through the hut): the silhouette the screen-edge badge draws, but for the dog walker (the dog alone), the schoolchildren (three children side by side, edge to edge on one ground line, the pack's two children alternating) and the cafe tables (a table with its sitter seated behind it, the side view at the street seat's offset) and the chalk mark alone (`props/chalk_mark`, the paper boat and a pixel of margin cut out of its canvas (`HintPictures.CHALK_DRAWING`), with no ground under it, laid twice in the outline's near-black through the layer tint, since chalk is off-white and vanishes on the paper). It is scaled by one factor for every layer, never above 1, into its box; a picture too wide for a scale of 0.4 is cut to its middle. |
| leafy-chipmunk, the thought bubbles as street signs | **What a thought bubble holds in the game in Rust**, on a page of their own (`street_signs` in `assets/atlases/membership.json`), which comes with the day's pictures, since the title shows none of them. `ThingSign` (`game/crates/rows/src/thing_sign.rs`) names the thing's sign, each row its own (`ThoughtSpec::shown_by()`), and `ThoughtLook` (`game/crates/figures/src/thought_look.rs`) lays it with the action's beside it, 4 px between them, in the cloud that fits, whose two dots (`thought_dot.svg`, `thought_dot_small.svg`) trail to her head. Where the picture has no room over her under the clock, the cloud comes down beside her, on the side she comes from (`CloudSide`), and its dots with it. Each is drawn at twice its size in the world and never scaled. Two clouds, `art/ui/thought_cloud_one.svg` round one sign (74×67 in the world) and `art/ui/thought_cloud_pair.svg` round two (114×67), each round its signs' middle, and `thought_dot.svg` and `thought_dot_small.svg` (12 and 10 across), the two dots that trail to her head. **Red triangles** (55×49.5), what to keep away from: `thought_shouting.svg` (the man shouting, the market stall's seller, the robber of the street chase), `thought_dog.svg` (every dog, standing and barking), `thought_people.svg` (a head with ear defenders on, its face a line: the cafe tables, the protest), `thought_kids.svg` (two running children: the schoolchildren), `thought_bicycle.svg` (the cyclist, whose row raises no thought: drawn, approved and on no page), `thought_van.svg` (the ice cream van, the night raid; two arcs over its roof: not approved and on no page, so those two are shown as the street draws them), `thought_loud.svg` (the loudspeaker mast, the leaf blower, the basement steam), `thought_music.svg` (the street musician), `thought_birds.svg` (the pigeons, three of two arcs each) and `thought_crash.svg` (the car accident). **Blue squares** (44×44), good places: `thought_crossing.svg` (the crosswalk, she with the stroller on it), `thought_park.svg`, `thought_home.svg` and `thought_door.svg` (the guardhouse of a checkpoint, which she may walk through). **A brown square** with a white border (44×44), a place of interest: `thought_chalk_mark.svg`. **A red round** (44×44), `thought_shut.svg`: whatever shuts the street. **Blue rounds** (36×36), what to do, beside the thing's sign: `thought_go.svg` (drawn pointing right) and `thought_turn.svg` (the way back, its end pointing left), each laid in quarter turns, to the left of the thing where the arrow points left, `thought_bend.svg` (turn here: up, then to the right; mirrored for the left), and `thought_look.svg` (a question mark, beside the chalk mark). Where an official sign has the symbol, the drawing is that sign's own outline, taken over from its public domain file; the README of `docs/evidence/leafy-chipmunk-thought-bubbles-as-street-signs-2026-12-28/` says which. **The warning at the screen's edge** for what is coming, in no cloud: the player chose the badge with the solid yellow sign small over it, flashing. `DangerEdge` (`game/crates/screens/src/badges.rs`) draws `edge_sign_solid.svg` at 0.32 of its canvas with its middle 48 px of the design box over the badge's, or under it where the thing comes from above, and `edge_fire_truck.svg` and `edge_robber.svg` at their own size in the round. The rest are the versions not chosen, on no page: `edge_sign_lines.svg`, `edge_sign_solid.svg` and `edge_sign_red.svg` (60.5×55, a triangle with an exclamation mark, in yellow lines, solid yellow, or white with a red rim), all of the warning laid at three quarters of its size, `edge_pointer_costs.svg` and `edge_pointer_ends.svg` (22×28, drawn pointing right, laid at any turn, amber for what costs her and dark red for what ends the day), and what is coming on a plate beside it, facing left: `edge_plate_fire_truck.svg` (46×36) and `edge_plate_robber.svg` (38×40). `edge_fire_truck.svg` and `edge_robber.svg` (19×19) are the same two in white, for the dark round of the badge the game has today. **Drawn for the same round, on no page and not approved**, for what else comes, all 19×19, white and facing left: `edge_bicycle.svg` (the cyclist) and `edge_dog.svg` (the charging dog), the two approved signs' symbols; `edge_policeman.svg`; `edge_guardsman.svg` (a helmet, for the van's guard and the masked man too); `edge_army_truck.svg`; `edge_van.svg` (the unmarked van); `edge_explosion.svg`; and a second version of four, `edge_van_guard_b.svg`, `edge_masked_man_b.svg`, `edge_van_b.svg` and `edge_explosion_b.svg`. |
| amber-plover, graffiti on buildings and posters grows with the resistance's tasks (the resistance's sprayed signs) | A sign is laid on a front as one of the kit's own pictures, `art/illustrated/house-fronts/sign_*.png`, a picture for each pair of colors (`Palette.GRAFFITI_PAIRS`) and for each ground: bricks, a shutter, boards or paper (`CityKit.sprayed()`), beneath the sheets or over them as `docs/CITY.md` says. They are rendered from `art/graffiti/{sprout,two_birds,closed_eye}_wall_{outline,fill}.svg` (32×30), which are on no page. `art/graffiti/sprout_truck_{outline,fill}.svg` (23×18) are on the `events` page and drawn by nothing yet. They are regions named `graffiti/<name>`. Each sign is two layers, the outline and the fill, tinted when drawn: the fill is opaque pure white and the outline is white too, with a mist at 30% alpha round it. The approved drawings are `docs/evidence/resistance-graffiti-2026-12-14/layers/`, the regions enlarged as the pages hold them `docs/evidence/amber-plover-graffiti-regions-2026-12-14/regions.png`. |

### Unbound, with nothing to bind them

Every file below is authored and none is read by the game, and no queued design would read one:
each is superseded by a picture that is live, or belongs to a view its caller can never reach.
None is on an atlas page except the last row's three, which are baked on the `events` page and
named by an `EventPictures` constant that nothing draws.

| Assets | Why nothing binds them |
|---|---|
| `art/crowd/car_end_{body,trim}.svg` (30×46) | The crowd car's foreshortened top-down end view, superseded by the standing `car_{front,back}_*` views the eight sectors draw. |
| `art/events/{unmarked_van,army_truck}_end.svg` | Each family's single end view, drawn for north and south headings alike, superseded by its `_front`/`_back` pair. |
| `art/events/gunman_{front,back,side,front_diagonal,back_diagonal}.svg` (30×26) | A firefight's two shooters face along the fixed axis between them, which `gunman.svg` already draws; `gunman_side.svg` is the same picture as `gunman.svg`. |
| `art/events/explosion_preview.svg` (40×40) | The explosion's badge draws `explosion.svg`, and nothing else draws an explosion. |
| `art/props/impact_crater_3x3.svg` (96×96, centre anchor (48, 48)) | The explosion leaves the one-lane crater (`impact_crater_1x1.svg`, `lane_crater`) and the seals stand the 2x2 one (`impact_crater_2x2.svg`, `impact_crater`); no row leaves a crater three tiles across. |
| `art/events/chatting_mother_talking.svg` | The family's old single picture, superseded by its named views; it is no badge silhouette. |

## Other unbound SVGs

`art/props/roof_{water_tank,hvac_unit,hvac_unit_b,skylight,skylight_b,vent_stack,duct_straight,duct_corner}.svg`
`art/props/industrial_vent_housing.svg` and `art/props/industrial_vent{,_b}.svg` remain editable
source art without runtime bindings.
Both bake modes use the direct PNG roof family instead. The separate industrial rotor SVGs
remain live and animate inside that PNG housing.

The other tracked SVGs outside the live and prepared tables are `art/icon_stroller.svg` and
`art/logo.svg`. Neither is loaded by the game or an export resource. They are editable identity
art counterparts: the active application icon is root `icon.png`, while the README displays
`art/logo.png` and the web metadata publishes `art/social-card.png`.
The [comic identity record](evidence/comic-identity-2026-09-12/GENERATION.md) maps these raster
derivatives and both exported stroller icon sizes to their SVG sources. The social card is
the logo flattened onto opaque white; the rounded slate icon plate remains part of the mark.

**A playground's floor** is of the same family and lies in a park as the paths do: soft rubber, as playgrounds have it, inside a
band of concrete level with it. `Playground` (`src/city/playground.gd`) says which pieces a ground of its size has, where they
stand, where children may be, where the floor is open for the gravel that leads there, and where a light mat (`play_mat`) lies at
the slide's end; no mat lies under the swings. There are two floors, poured rubber
in one color (`play_poured`) and square rubber tiles (`play_tiles` with a few `play_tile_light`), and a park has one or the other by
the city's seed, half of them each (`GroundTiles.play_floor_of()`). A rubber tile is 16 px wide and a third of a tile of the game
deep. The floor begins at the playground's own corner. `make_play.py` in
[its folder](evidence/minty-ibis-the-playground-floor-2026-12-23/README.md) renders it, `make_swing.py` there the swings, and `make_sandbox.py` the
sandbox of 80 by 64 px. The sandbox is two `ParkThing`s, the box sorted by its far edge and its front plank (`sandbox_front`) by its
near one, so that the children in it are drawn between them.

## PNG replacements

`art/illustrated/svg-transfer/tiles/` contains native 32×32 replacements for the ground that has no model: the grass, the forest
and the spoiled ground. `GroundLayers` builds the city's presentation TileSet from regions of
the baked `ground` page, retaining source IDs and native cell geometry. The prepared `alley_draft` has
a PNG but remains unbound.
The [generation record](evidence/style-transfer-tiles-2026-09-12/GENERATION.md) links source
pairings, exact prompts, raw outputs and repeated-tile comparisons.

Map-specific scenery is prepared around the camera and released beyond a wider retention
boundary. Ground chunks share the loading-time composed sheet; unloading cells does not unload
shared atlas pages. A needed region's preparation has three modes, chosen by the
`--ground-mode` dev flag (README.md, "Dev flags"); all three draw the same picture and run inside
the scenery queue's soft CPU budget, which each frame applies afresh to whatever the last one
left. Mode 1 prepares every region needed in a frame whole in that frame, as many as
that budget allows, as one region drawn at the frame's end, with one
water surface per region. Mode 2, the default, prepares the same whole region, at most one a frame; the
other needed regions wait for the following frames. Mode 3 prepares at most one
four-by-four-tile quadrant per region per process frame, distinct approaching regions
advancing together. The in-tree region stays visible
at its off-screen position, drawing the pieces laid so far. Its pending regions
have a separate owner until all quadrants are complete, pause outside the loading boundary and
retain their allocation until the wider unloading boundary; live ground edits and repaints
discard that unfinished state, and its water stands as one surface per quadrant step that
holds water. In every mode the safety guard, camera relocation and day destination preparation
finish a region synchronously before it enters view, so no half-built region is drawn, and all
water draws from one tile on one pausable city clock. Returning buildings reconstruct their
fixed seeded artwork and current day, condition, posters and power state, with moving roof
detail kept separate from stationary surfaces.

The default bake takes the same-size PNG at
`art/illustrated/svg-transfer/<family>/<name>.png` wherever one exists beside its SVG; a PNG
whose size disagrees with its source fails the bake by name rather than being quietly swapped
for the SVG, since the game has no second copy to fall back to. Existing draw transforms and
animation still apply.

`RunState.start_run()` makes an equal two-way choice between the mother and the father
through its independent seeded `player-presentation` stream, and `Main._make_player()`
binds that choice before every ordinary or escape player enters the tree. Days, retries, pauses,
carrying changes and texture resolution never reroll it. **Each parent has a baked page
pushing — `mother`, `father` — and one carrying the baby — `mother_carrying`, `father_carrying` — and a boot loads only the
one it draws**; the stroller the two share is the `stroller` page, and the wife/event NPC artwork
is independent. Both are rendered from models ("The modelled parents and the stroller", "The modelled parents carrying the
baby"); the drawings they were made after are in the [player authoring directory](graphics-creation/player/README.md).

**The modelled ground.** `art/illustrated/ground/` is rendered from the models of
`docs/evidence/sandy-penguin-the-ground-2026-12-19/`, whose README lists every piece, and cut into the game's pictures by
[family.py](evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/README.md), beside which the alley's stones are rendered
again, warmer and lighter than the road. `GroundKit` (`src/city/ground_kit.gd`) is its table: each picture's name, its size,
and the part of a curb that takes the yellow of her route.

- **A floor** (asphalt, the sidewalk's slabs, the alley, the square, the quiet square, the courtyard, the precinct) is a
  picture of 128 to 320 px a side laid by its place in the city, so it has no seam at a tile's line and no thing in it that
  the eye finds again. The sidewalk's slabs start at the houses' walls in every street.
- **What lies on a floor** is transparent round itself and laid by px of the street's section (`GroundPaving`): curbs, the dirt
  along them and the main road's double line are strips that repeat; every other line is whole dashes on the middle of its
  block, a crossing is as many whole bars as its road has room for, and the bar before it fills its half of the road; a block's
  corner is one picture at the road's corner; covers, patches, seams, drains and plates are few, at places drawn by lot.
  Nothing is stretched, so a street of any width `CitySizes` allows is laid by the same rules.
- **Damage** is six transparent stencils for each of three degrees, one pool for road, sidewalk and alley, chosen by city
  seed and tile, over the floor and under everything that lies on it.
- **A park's paths** are worn gravel with an uneven edge and no rim. They run from the park's sides to a round place near the
  middle of its lawn, never at it: from three sides in a park of one block, which leaves out its west or its east side, and
  from all four in a larger one. The round place is the smallest of the three sizes (92 by 64 px) unless the lawn is over
  500 px both ways, where the largest that finds room is taken. A path swings aside in one of the long curves
  (`ParkPaths.CURVES`) where there is room for it and runs straight where there is not, two pictures of each for a path up
  the screen and two for one across; it turns no corner. The playground lies just past the round place, one whole
  side of it along a path with 18 px of grass between them, where a lamp stands, and a short length of the same gravel leads across
  the grass to its floor. Where all of it lies is worked out once, when the city is made (`ParkLayout`, which
  `CityMap.park_layout()` hands to the ground's drawing); a lawn with no room for it has plain grass. `make_paths.py` in the
  same folder renders the straight lengths, the curves and the round places.

Parks and forests share a soft green base and three clumps under `art/illustrated/svg-transfer/tiles/layers/`, paired with
SVGs under `art/tiles/layers/`: the engine composes eight sparse tiles of them (`assets/ground_layers.json`) and selects one by
city seed and tile. The [component recipe](evidence/layered-ground-2026-09-12/GENERATION.md) preserves their source. A
`tools/bake-atlases.sh --svg` bake carries `tiles/grass` and `tiles/forest` whole instead and composes only the tint of the
route's curbs; the modelled family is in both bakes.

`art/illustrated/svg-transfer/props/` contains `tree_a.png` (40×46), `tree_b.png` (40×52),
`bollard.png` (12×12) and `tree_pit.png` (32×32). `Prop` resolves the trees and overhead bollard
cap; `CityDecals` draws the opaque tree bed on the ground. Standing canvases use bottom-center
anchors; the tree bed uses its center. Their
[generation record](evidence/comic-city-props-2026-09-12/GENERATION.md) preserves source
pairings, transparent sprite extraction, fixed ground-tile extraction and review sheets.
The PNG-first roof family lives under `art/illustrated/roof-equipment/`: `water_tank.png` (40×72),
`hvac_large.png` (48×40), `condenser.png` (32×40), `skylight_long.png` (56×24),
`skylight_pyramid.png` (32×28), `vent_stack.png` (40×48), `duct_run.png` (64×64),
`industrial_vent.png` (44×44), `service_bulkhead.png` (48×52), `exhaust_fan.png` (32×36)
and `pipe_manifold.png` (52×40). Each canvas registers its roof foot at bottom center.
`art/illustrated/crowd-car/` holds the crowd car's twenty-one parts, described under
"The modelled car" above.
Unconverted families retain SVG textures.

[VISUALS.md](VISUALS.md) defines reference authority and the visual acceptance gate.
[The generation record](evidence/style-transfer-2026-09-10/GENERATION.md) preserves raw outputs,
registration measurements and reproduction commands. The rejected graphics archive holds
historical evidence only; it does not supply runtime textures or style guidance.

## Keeping the catalogue true

The [SVG art skill](../.claude/skills/svg-art/SKILL.md) describes authoring, rendering, visual
review and integration. Use it when creating or revising the SVG families catalogued here.

When adding a graphic, record its exact path, anchor and owning design here. Keep it **prepared**
until code, a scene or a resource actually binds it. When binding or removing one, search runtime
sources as well as `assets/ground_tileset.tres`, `scenes/` and `project.godot`; the TileSet and
application icon are deliberately indirect. For state, direction or animation families, keep a
glob only when it names every member of the family and no unrelated file.

## Posters

A sheet on a wall is one of the kit's pictures, `art/illustrated/house-fronts/poster_*.png`, whole and torn three
ways, on the `house_fronts` page: `PosterWalls` says what is pasted where, `PosterArt` which picture that is, and
`Building` lays it with the front. A wanted notice shows its crossed copy, whole or torn, once `run.neighbor_was_taken()`:
day 10 is behind her and its warning was never given on a day she won. Where a sheet may hang is `docs/CITY.md`,
"Posters go on the bare brick".

**What is printed on them is drawn in `art/events/posters/`**, the sources the modelled sheets are rendered from
(`tools/render-models.sh house-fronts`), which are on no page. Each is a 32×32 canvas with a 20×22px sheet at x 6–26, y 3–25.

| Asset | What it draws |
|---|---|
| `poster_leader.svg` | The leader's portrait: a nameless, jowly, scowling middle-aged man — hair receding at the temples, heavy brows over a hard stare, a dark suit with the white of a collar — on a warm gray backing inside a thin cream border, over a large dark band carrying no letters. Flat fills with a clean dark outline. |
| `poster_rules.svg` | The rules: a pale printed notice under an inset dark header bar, four entries — each a 2×3px dark bar, a 1px gap, then two 1px gray print lines two pixels apart, the second shorter — and a round red stamp, a ring crossed by a thick diagonal band, over the lower right. |
| `poster_curfew.svg` | The curfew sheet: the same header, a large clock with a dark rim, twelve tick marks and its hands at four, then two of the rules' entries and the same stamp, for day 6 onward. |
| `poster_uniform.svg` | The dark uniform sheet: a cream emblem invented for this game, like the letter phi on a base — a tall ring, a vertical bar through it standing out above and below, on a flat foot bar — matching no real flag, party, state or movement mark. |
| `poster_wanted.svg` | The wanted notice: gray-beige paper under an inset dark header, four 7×5 mugshot frames in two rows of two, each a dark head-and-shoulders silhouette in a thin dark frame with one gray print line beneath it — a different style from the leader's coloured portrait. This copy has one X: a red X over the top-right face, a face that is never the neighbor's. The bottom-left frame, the SVG group `neighbor_slot` (top-left corner at 8,16), is the neighbor: the same silhouette under the work cap the neighbor wears in the street (`neighbor_{view}.svg`), its brim wider than the head so the cap reads at 7×5. |
| `poster_wanted_crossed.svg` | The same sheet with two Xs: that face and the `neighbor_slot` face, for a run whose day 10 task was not done on the day she won. |
| `poster_tear_a_mask.svg`, `poster_tear_a_overlay.svg` | Tear A, one of the three a sheet she pushes against shows (`PosterWalls._tear()` picks one by a hash of the run, the cell and the count of tears): the top and upper left of the sheet stay pasted, plus a scrap of the bottom-right corner. |
| `poster_tear_b_mask.svg`, `poster_tear_b_overlay.svg` | Tear B: a strip across the top stays pasted, plus a scrap of the bottom-right corner; the overlay adds a flap peeled from the lower left, hanging off the strip with its blank back showing, the crease dark at the fold and a shadow on the wall. |
| `poster_tear_c_mask.svg`, `poster_tear_c_overlay.svg` | Tear C: a ragged strip down the left edge stays pasted, plus a small scrap in the top-right corner. |

**Every kind tears three ways**, and no torn sheet carries print where the paper is gone: the bare wall shows there, a
faint shade darker, with glue marks and paper crumbs. The render composes each from the sheet, the tear's mask, opaque where the
paper stays, and its overlay.

**A sheet pasted over an older one with an offset** (`PosterArt.UNDER_OFFSET`, `OVER_OFFSET`)
draws the older one 4px to one side and 2px up and the newer one 4px to the other, so more than a sliver
of the older sheet shows. Only where a sheet's place is next to it on both sides (`Building._paste()`): in a gap between two windows,
on boards and at the end of a row the newer one covers the older.

No sheet carries readable words — every print line, header and stamp is a colour block or a gray
line, never a letter (`docs/NARRATIVE.md`, tone rule 1: nobody explains the politics).

The intact kinds follow the player's poster reference sheet (`docs/style-references/posters-01.jpg`) in shape and palette; at 20×22px
the wanted notice keeps one print line under each frame where the reference has two.

[The poster review sheet](evidence/poster-art-review-2026-09-23-plain-walls.png) shows the
printed kinds and every tear on each of them, drawn, at 2× and at 4× that.
