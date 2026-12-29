# A new event row does not fail the recordings

**What a builder sees:** a new event, written by the steps of `docs/EVENTS.md`, "Adding a new event", fails `game/crates/rows/tests/event_rows/`. That test holds the rows to what the old game answered, and the old game does not have the new one.

**When:** it goes with the recordings, which leave the tests as the old game's code goes (sandy-bunny, the item the-new-game-takes-the-old-ones-place). Whoever adds an event before that meets it first and does this part then.

**Done when** a new row passes the checks by the steps of the document alone, and what the test held of the rows there are has a rule of its own.
