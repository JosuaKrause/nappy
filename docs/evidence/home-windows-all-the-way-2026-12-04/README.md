# Her building's windows, inbox #1971

All taken with `tools/shot.sh`, seed 4242. Each still's build line says what it shows:

- `before-front.png` (build line `cfafe9694`): day 1 on main as it was when the work began: four windows a floor, none on the ground floor.
- `after-front.png` (build line `cfafe9694-dirty`): day 1 after, from the working tree on cfafe9694 with the first commit's changes (6c901a981) applied: eight across on every floor, three each side of her door on the ground floor. The later review round changed no front-drawing code, so it still shows the front the pull request head draws.
- `after-front-whole.png` (build line `d2321606a-dirty`): day 1 after, zoomed out (`--zoom 0.6`) so her whole front shows, the top floor and the cornice above it.
- `after-day11-boarded.png` (build line `d2321606a-dirty`): day 11 after (`--day 11 --zoom 0.6`): the neighbor's window on the third floor is boarded over, the one thing the outside shows that the escape cannot.
- `after-hallway.png` (build line `d2321606a-dirty`): the escape's third-floor hallway after (`--start-escape`): `W L W L W L W E W L W L W L W` along the north wall, the lift in the middle, the chandelier over the window beside it.

The three stills read `d2321606a-dirty` because they were taken from the working tree on d2321606a with the round-1 changes applied, the code later committed as 0443cd4cd, which the pull request head contains.
