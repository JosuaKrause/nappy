# Restaurants at the corner, before and now

**The claim.** At the two places of the player's screenshots (inbox #2847 in gentle-sparrow: seed
1608736915, day 3, standing on tiles (73, 109) and (50, 77)) the restaurant's tables now end at most
flush with their house's corner. The same tables stand at the same corner, one tile further along
their street.

**The limits.** Two places of one seed, from one still each. The crowd's people and cars are taken
off and the screens' layers hidden, so this shows the street and what stands on it and says nothing
about the crowd. How often a place passes a corner is the record's count, not these pictures'.

**Source.** "before": `b64c67485a6d5644ace2100d848fd270afb72899` (main's placement). "now" and
"looser line": `5523d4df3c205a839b7621fdfe3d118c9e7695ba`. The capture probe is the one committed
beside this folder, newer than both, and was run in a checkout of each. Both commits are reachable
under the pull request's `refs/pull/N/head`.

**Command** (from the checkout, on a display, `TABLES_AT` for the looser line alone):

    SHOTS=<folder> AT='73,109;50,77' godot --path . --resolution 1280x720 --fixed-fps 60 \
        res://tests/tests.tscn -- probes/polite_llama_the_players_places.gd

The PNGs are cropped with `tools/evidence_picture.py`: `440,140,720,320` for the first place,
`440,220,660,460` for the second.

| File | What it shows |
|---|---|
| `across-before.webp`, `across-now.webp` | tile (73, 109): the tables on the upper sidewalk of a street running across; before, their hedge stands on the crossing street's sidewalk, now its end is flush with the house's corner |
| `up-before.webp`, `up-now.webp` | tile (50, 77): the tables on the left sidewalk of a street running up, below a crossing; before, the planter begins level with the roof's edge, now below the house's line |
| `up-looser-line.webp` | the same place with the tables moved by the probe to where a rule would stand them that let the drawn planter reach the roof's drawn edge (49px from the corner's box); no game stands them there |
