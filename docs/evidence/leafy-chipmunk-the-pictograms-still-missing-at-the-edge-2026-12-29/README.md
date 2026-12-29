# leafy-chipmunk — the pictograms still missing at the screen's edge · 2026-12-29

**What it shows:** a white pictogram for everything the badge at the screen's edge announces and has none for, each in the badge
the player chose (the dark round with the small yellow sign over it), for a yes or no to each. None is in the game.

- `the-sheet.webp`: each large and at the size of a phone 390 CSS px high (3 px to a CSS px), on a light and a dark ground, the approved
  fire truck and robber first. **This is what the player answers from**, by the numbers on it.
- `small-and-blurred.webp`: each at that size, in the pixels of the smallest phone, and blurred as a glance (`tools/glance_sheet.py` has both measures).
- `beside-the-references.webp`: each beside the public symbol it follows.

**Its limits:** the badge is laid by `sheet.py` from the numbers of `game/crates/screens/src/badges.rs`; it is no picture of the running
game. That a drawing reads is the drawer's own judgment.

**What the badge announces**, read off the game's rows (`EventDef::announces_its_coming`, with a warning that comes before the thing is there, in
`game/crates/rows`) and not off the item's table, which it matches:

| Number | What comes | Row | Badge |
|---|---|---|---|
| | the fire truck, approved | `fire_truck` | amber |
| | the robber, approved | `robber_giving_chase`, `task_guard_sent` | dark red |
| 1 | the cyclist, and the pelican he now and then is | `cyclist` | dark red |
| 2 | the dog that charges her | `charging_dog` | dark red |
| 3 | the policeman after a torn poster | `policeman_giving_chase` | dark red |
| 4 | the guardsman, who comes in his place from day 9 | `guardsman_giving_chase` | dark red |
| 5 | the guard sent after her once she has handed over the package at the van | `van_guard_giving_chase` | dark red |
| 6 | the masked man on the stairs of the escape | `masked_pursuer` | dark red |
| 7 | the army's trucks | `military_convoy` | amber |
| 8 | the unmarked van | `abduction` | amber |
| 9 | the explosion in the escape's streets | `finale_explosion` | amber |

**The guardsman, the van's guard and the masked man are one and the same man in the game's pictures**: a guard in a green helmet
(`art/illustrated/guard/`; `Look::VanGuardGivingChase` and `Look::MaskedPursuer` say so too). So the helmet is A for all three, and B
gives the van's guard and the masked man a head of their own, which nobody who then comes is wearing.

**Where each symbol is from.** The bicycle and the dog are the approved drawings, line for line, painted white, half their size in the bubble's
sign, and the dog mirrored, since what comes is drawn facing left. The others are drawn for this set after a public symbol, with fewer and heavier parts. Health Icons is
read at its commit df98bb14d121d5584aa8ea325785fe5fd3f213d9, Temaki at f2bb5387ae32d54aefc370959caf5e3ba783930c.

| Number | Follows | License | What was changed |
|---|---|---|---|
| 1 | [Zeichen 138-10 - Radverkehr, StVO 2013](https://commons.wikimedia.org/wiki/File:Zeichen_138-10_-_Radverkehr,_StVO_2013.svg), a German road sign | public domain | nothing since it was approved |
| 2 | [MUTCD RS-017](https://commons.wikimedia.org/wiki/File:MUTCD_RS-017.svg), a US sign | public domain | nothing since it was approved |
| 3 | [Health Icons, officer](https://github.com/resolvetosavelives/healthicons/blob/df98bb14d121d5584aa8ea325785fe5fd3f213d9/public/icons/svg/filled/people/officer.svg); the cap set apart from the head as in the US transport symbol [customs](https://commons.wikimedia.org/wiki/File:Aiga_customs.svg) | CC0; public domain | no badge, no star, no collar; a larger head |
| 4, 5A, 6A | [Health Icons, military worker](https://github.com/resolvetosavelives/healthicons/blob/df98bb14d121d5584aa8ea325785fe5fd3f213d9/public/icons/svg/filled/people/military-worker.svg) | CC0 | no star, no rifle, no ribbon; a larger head |
| 5B | [Temaki, military checkpoint](https://github.com/rapideditor/temaki/blob/f2bb5387ae32d54aefc370959caf5e3ba783930c/icons/military_checkpoint.svg) | CC0 | from the front, and the beret falls to one side, without which it is the policeman's cap when small |
| 6B | none found, drawn by us | | see below |
| 7 | [Temaki, truck](https://github.com/rapideditor/temaki/blob/f2bb5387ae32d54aefc370959caf5e3ba783930c/icons/truck.svg); the US road sign [W11-10](https://commons.wikimedia.org/wiki/File:MUTCD_W11-10.svg) was looked at beside it | CC0; public domain | a canvas over hoops in place of the box, which is what makes it the army's; the approved fire truck's wheels |
| 8A, 8B | [Health Icons, ambulance](https://github.com/resolvetosavelives/healthicons/blob/df98bb14d121d5584aa8ea325785fe5fd3f213d9/public/icons/svg/filled/vehicles/ambulance.svg) | CC0 | mirrored; no cross, no light, no line between cab and box; in B the side door is open, as the game draws the van |
| 9A | the cloud on a stem of [Temaki, geyser](https://github.com/rapideditor/temaki/blob/f2bb5387ae32d54aefc370959caf5e3ba783930c/icons/geyser_from_ground.svg), and the game's own picture (`art/events/explosion.svg`), a cloud over torn ground | CC0; ours | the cloud is whole, the ground is torn |
| 9B | [ISO 7010 W002](https://commons.wikimedia.org/wiki/File:ISO_7010_W002.svg), the safety sign for what can explode | public domain | its many thin rays are eight thick points on one body |

**No reference found for the hood (6B).** Looked for at Wikimedia Commons ("balaclava"), in the US transport symbols, ISO 7010, Maki, Temaki and Health Icons. The one symbol
of the name is [Balaclava of game-icons.net](https://commons.wikimedia.org/wiki/File:Balaclava_-_game-icons.svg), under CC BY 3.0: it was not
opened, since Commons refused the file, and nothing of it is taken over or shown here.

**Also looked at:** the policeman of [Spain's traffic pictograms](https://commons.wikimedia.org/wiki/File:Spain_traffic_pictograms_-_Polic%C3%ADa.svg), Maki and Temaki,
which stand from the side or hold up an arm, too small in the round; a tank of the [US Army's road signs](https://commons.wikimedia.org/wiki/File:1981_US_Army_road_sign_W03.svg), but no
tank comes; the German [motor home](https://commons.wikimedia.org/wiki/File:Wohnmobil,_Sinnbild_nach_%C2%A7_39_StVO,_StVO_2020.svg). No road sign for a van was found.

**Tried and left out:** a helmet with a cloth over the face, which is a grin when small; rays that fly up from the ground, a rising sun and gone when
blurred; a hollow burst, a ring when blurred.

**What the drawer would take:** 1, 2, 3, 4, 5A, 6A, 7, 8A, 9A. In doubt: the helmet for all three, as above; 9A, which may say an atom bomb; blurred, the army's truck and the approved fire
truck are both only a truck.

**How:** at the repository's root, `parts.py art/ui` writes the drawings, `tools/svg-preview.sh --out RAW --scale 6 --png art/ui/edge_*.svg` paints them,
`sheet.py RAW OUT.webp large NAME...` and the same with `small` lay the first two sheets, and `references.py REFERENCES PAGE.html` writes the page of the third, which a
headless Chrome photographs and `tools/evidence_picture.py` converts. The reference files themselves are not in the repository.

**Where:** drawn on 8fdf364dd7619bf1716689fde9314f8072e94121, the head of pull request #3094; the drawings are in the commit that adds this file.
