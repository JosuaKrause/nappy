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
scripts of the set in `leafy-chipmunk-thought-bubbles-as-street-signs-2026-12-28`.
