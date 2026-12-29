# pebbly-kestrel — The test of what a comparison passes over runs in CI · 2026-12-29

`tools/pycheck.sh` runs `game/recordings/steps/test_seen.py` as its last step, so CI's job `gates` does. The point was that the test of what a comparison passes over ran by hand alone; `tools/pycheck.sh` was taken, and not `tools/test_game.sh`, since the test is Python and needs no build of the game.

The test is there for more than what `seen.py` passes over. It holds the table of badges to the pictograms the rows can name (`rows::Pictogram`), so a new one fails there until the table has its line, and it runs a badge that stands elsewhere through `seen.py`'s report and `differs.tsv`'s lines as `days.py` reads them, since a line written for words over the street passes every name with a space in it.

The entry stays open for its other points.
