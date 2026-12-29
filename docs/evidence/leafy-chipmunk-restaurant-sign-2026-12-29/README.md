# leafy-chipmunk: a restaurant has a sign of its own in her thoughts · 2026-12-29

**Why:** the player asked that restaurants have their own symbol and not the ear defenders, and said the ear defenders are the
leaf blower's (inbox #3110).

**What it shows:**

- `beside-the-reference.webp`: the knife and fork beside its reference, large, in the cloud beside the arrow of crossing the
  street, at a phone's size, at the smallest phone's and blurred. The first row is in the game: a red rim. The second is not:
  white on the blue of a good place.
- `before-and-now.webp`: the three things whose sign changes. The restaurant's tables: ear defenders, now knife and fork. The
  man with the leaf blower: loudspeaker, now ear defenders. The protest: ear defenders, now the person who shouts, which the
  player confirmed ("yeah shouting person for protest is correct", inbox #3110).
- `in-the-running-game.webp`: the game in Rust with the restaurant's thought over her.

**The reference:** the AIGA symbol sign "restaurant",
[File:Aiga restaurant.svg](https://commons.wikimedia.org/wiki/File:Aiga_restaurant.svg) at Wikimedia Commons, marked public
domain there; the file as downloaded has the SHA-256 `7651db1be5d045212c05611416fafd2d5aab965126f76b3593a06acb8f664b87`. The
knife and fork are its outline point for point, only moved and scaled. The road sign for food (MUTCD D9-8, public domain) was
looked at and not taken: its knife and fork are thinner.

**The red rim:** the builder was asked for white on blue, the look of a road sign for a place to eat. The player's rule for
these signs is "red rim -> danger / avoid blue -> good" (inbox #3056), and a restaurant's tables are a thing she crosses the
street to avoid, so the game has the red rim. **Open to the player**: the blue version is `thought_restaurant_blue.svg` here.

**Its limits:** the sheets are the drawings painted by the bake's painter, not the running game; the small and the blurred
picture are `tools/glance_sheet.py`'s, which is a stand-in for a glance and not a phone. At the smallest phone the fork's
tines run into one another and it reads by its shape.

**How:** at the repository's root, with the reference file downloaded,
`python3 docs/evidence/leafy-chipmunk-restaurant-sign-2026-12-29/sign.py Aiga_restaurant.svg` writes
`art/ui/thought_restaurant.svg` and the blue version, and
`uv run python docs/evidence/leafy-chipmunk-restaurant-sign-2026-12-29/sheet.py Aiga_restaurant.svg` the two sheets. Both use the
scripts of the set in `leafy-chipmunk-thought-bubbles-as-street-signs-2026-12-28`. The sheets are of commit
0e4978c18ce58b2744796ac3e0b684fecaf41075 (`refs/pull/3116/head`).

The running game is the page of commit f17dce84433d0daf55e05d087e0227912bdab3ec, built by `NAPPY_CHANNEL=rc tools/game.sh page`, then
`RESOLUTION=844x390 tools/game.sh burst --no-build --rate 1 FOLDER 16 --seed 4242 --force cafe_tables 3 --invincible --no-title --no-focus-pause --walk 2s14e`,
a headless Chrome that draws by software. The picture is the 14th of the burst, the black at its two ends cut off with
`tools/evidence_picture.py --crop 76,0,693,390`. `--force cafe_tables` puts the tables down ahead of her, so it shows how the
thought looks and not that a day sends her there.
