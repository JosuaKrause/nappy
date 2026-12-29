# The loud van's sign

**What the player gets:** the ice cream van and the night raid's van as a street sign in her thought bubble, like every other thing
she keeps away from.

**The player will say what it is to be**, so it is **not asked about again**, and until then nobody draws it anew. The drawing they were
not happy with is `art/ui/thought_van.svg`, a truck with two arcs over its roof, in no bubble. The two bubbles show the van as the street
draws it, small, in the small cloud of the old game; beside the signs it is hard to read.

**Once it has their yes** it goes into the game: a kind of `ThingSign` (`game/crates/rows/src/thing_sign.rs`), named by the two rows
(`ThoughtSpec::shown_by()`), and its line in `assets/atlases/membership.json`. With it goes what only those two bubbles use: the small cloud, its marks and the
drawing of a thing as the street has it (`ThingSeen::FromTheStreet`, `ThoughtLook::as_in_the_street()`).

## Where a symbol comes from

This holds for the van and for every pictogram still to be drawn:

- **A reference is used and nothing is guessed.** The symbol is looked up first, in the two tables the player named: the
  [German signs](https://de.wikipedia.org/wiki/Bildtafel_der_Verkehrszeichen_in_der_Bundesrepublik_Deutschland_seit_2017)
  and the [US ones](https://en.wikipedia.org/wiki/Road_signs_in_the_United_States). Further ones may be looked for online.
- **Read as:** a symbol that comes from a sign is that sign's own outline, taken over from its file and not drawn by eye, and only
  from a file marked as public domain, since the player's word is that the signs should be public.
- **An official sign lends its symbol, not its style, and only where it reads well.** The US sign's fire truck was turned
  down as a very old one that is hardly recognized. Where no sign suits, the drawing is ours, as the fire truck and the robber are, and
  says so.
- **What has the player's yes stays as it is**, and whatever is changed is shown in both versions.
- **The rules of the set** (**cues**, "How a sign is drawn"): a red rim to keep away, arcs for general noise, the set's colors and its two line widths; judged at low resolution and blurred as well
  as sharp.

**Read as** (the filer's reading, open to the player's correction): "the truck" they are not happy with is the loud van's sign; the fire
truck has its own yes.

## What the player said of it

- 2026-12-28: "You can try arcs above the truck" · "I'm not happy with the truck yet and with the pigeons I'm still looking for a good reference. I will let you know" (inbox #3062 in amber-hedgehog). **Open** for the van: the player will say. The pigeons have their yes.
- 2026-12-28: "The arcs are general noise" · "Also, actually use the references. Do not guess" · "All signs should be public since they're from the DOT maybe find some references online yourself" (inbox #3062 in amber-hedgehog). Holds for the van.
- 2026-12-28: "we don't need to force existing road signs into everything." (inbox #3062 in amber-hedgehog). Holds for the van: a sign's symbol only where it reads well.
- 2026-12-28: "in general if you change something bring both versions up. also, normally you shouldn't change something that was already approved" (inbox #3062 in amber-hedgehog). Holds for the van too: the next drawing stands beside this one.

**What is judged:** the van's sign, by the player, once they have said what it is to be.
