# The carrying pictures are modelled and turned sixteen ways

**What it is:** the mother and the father carrying the baby, in the escape, are modelled in Blender (a model of each parent holding the baby, which does not exist), rendered in sixteen ways in standing, walk and run like the pushing pictures, and drawn in place of the drawn `art/rig/<parent>_carrying_*.svg` set.

**Where:** `src/player/stroller.gd` (`use_carrying_rig()`, `is_carrying()`, the carrying family's choice of view), `Main` (`use_carrying_rig()` in the escape builds), `assets/atlases/membership.json` (`mother` and `father` groups, which hold the carrying set), the sixteen-way class polite-raven builds, and the render tool of fluffy-marten. The models start from the parents' models in `docs/evidence/golden-magpie-blender-mother-2026-12-13/` and the father's.

**The check:** a picture of the carrying pictures beside today's, in the ways she faces; the hands and the baby meet as the drawn set's do; the same escape before and after puts her in the same places.

**What may not change:** her speed, her collision shape, the baby's mark and what the escape asks of her.

**What is judged:** by the player, a picture beside today's, and whether she carrying the baby should turn sixteen ways at all (this item is the orchestrator's reading).
