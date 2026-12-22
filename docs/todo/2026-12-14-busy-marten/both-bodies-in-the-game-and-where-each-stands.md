# Both delivery bodies are in the game, and each has its place

**What the player gets:** both delivery bodies, the plain van and the boxy truck (the records brisk-toad-velvet-swan and brisk-toad-calm-puffin), in the game, each in its own places. The unmarked van that takes people has a model of its own (inbox #2292 in teal-magpie; the entry brisk-toad) and stays told apart from both at a glance.

**Where each stands:** the boxy truck before shops always and at every second place elsewhere, the plain van at the others. This is the orchestrator's pick, open to the player's overturn, and is built without asking first; the player said "both A and B look good. can be used for different places / variety" (inbox #2277 in sandy-heron). The reason is the sprayed truck: before shops only, a route has 0.01 to 0.21 boxy trucks in view and a sprayed one is met on 0 to 5% of routes. `LookSpec.variant_at()` picks a row's picture by the tile it stands on, with two pictures here, and the live event answers which body it has, as the signed plan for the graffiti (`docs/todo/2026-12-14-quiet-bunny/plan.md`, "Both delivery bodies") asks. How the kind of street reaches that pick is decided when the item is picked up.

**What is on the bodies:** neither body has a parcel drawn on its side, the player's word (inbox #2292 in teal-magpie). The truck's open back is drawn, its inside the darkest of three the player was shown (inbox #2288 in teal-magpie, inbox #2298 in jolly-newt), and is seen only if a truck stands another way than heading east, which is the one way the game parks it.

**The boxy truck is the one modelled at the mail truck's scale** (the record busy-marten), 148 by 54.2 pixels on the ground; it has the player's yes: "New: the boxy delivery truck, yes or no? -- yes" (inbox #2563 in fluffy-koala). The plain van is the one of real size, 5.69 m long (the entry sandy-lynx; inbox #2428 and inbox #2434 in bouncy-llama), and is not modelled again.

**What stays:** the row `delivery_van` (it stands parked on the sidewalk and is solid), and the clean and the sprayed version of the entry quiet-bunny.

**What is judged:** a street with both bodies and the unmarked van, whose own model tells it apart at a glance.

**The wheels of a van that never drives.** A vehicle drawn from a model rolls on three pictures of its wheels (`ModelledVehicle`, `RollingWheels`), and `tests/test_modelled_vehicle.gd` asks all three of every row with a model. A parked van shows one, so either the check asks them only of rows that drive, or the van has three for nothing (found by the review of #2382).
