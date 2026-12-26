# The carrying pictures are turned sixteen ways

**What it is:** the mother and the father carrying the baby, in the escape, are rendered in sixteen ways in standing, walk and run, as the pushing pictures are by polite-raven, in place of the eight.

**Where:** `src/player/carrying_figure.gd` (`CarryingFigure`), the sixteen-way class polite-raven builds, `assets/atlases/membership.json` (the groups `mother_carrying` and `father_carrying`), and the rows `mother-carrying` and `father-carrying` of `tools/render_models.py`. The models are `carry.py` of `docs/evidence/golden-magpie-parents-carrying-the-baby-2026-12-24/`, which turns the baby's face by the view (`FACES`), so each new way needs its own number there.

**The check:** a picture of the ways between beside today's; both palms lie on the blanket, which the script checks; the same escape before and after puts her in the same places.

**What may not change:** her speed, her collision shape, the baby's mark and what the escape asks of her.

**What is judged:** by the player, whether she carrying the baby should turn sixteen ways at all (this item is the orchestrator's reading).
