# Who the van's man takes walks beside him

`taken.webp`: day 11, the same walk played three ways, four moments of it from the grab to the van. Each row is one build;
each column is about the same moment of the walk, cut round the man and the van. In the second column the old guard still
faces whom he takes, and the new one has already turned back.

- **Old game**, the tag `last-godot` (`73e2808cf3c5a07ee1fe5943aafe2aa19c5fe581`): the passer-by walks back beside him.
- **New, before**: a build of `main` before this mend, made by the pass that found the slip. That scratch build records no
  commit of its own. The passer-by is gone from the second moment on.
- **New, after**: the page built from `efe21a45b97e38d03fd6f4849a41fdab3c01de36` (`refs/pull/3141/head`): the passer-by
  walks back beside him.

**What it shows and what not:** one van, one city, one way of walking, by software in a headless Chrome. The other ways
of eight are held by tests in `game/crates/ports/src/carried/tests.rs`, not by a picture. The old game's halo round the
pair at the second moment is not in either new row, and was not looked into.

**How:** the query `seed=4242&day=11&invincible=1&force=abduction,2&tile=86,121`, and the walk

```
ArrowDown:8166.67,Stand:100,ArrowRight+ArrowDown:100,ArrowRight:100,ArrowLeft:366.67,ArrowRight:333.33,ArrowLeft:333.33,ArrowRight:333.33,ArrowLeft:333.33,ArrowRight:333.33,ArrowLeft:333.33,ArrowRight:333.33,ArrowLeft:333.33,ArrowRight:333.33,ArrowLeft:166.69
```

The new rows are pictures 13, 16, 18 and 23 of `game/crates/the-game/page/look.mjs --game-time --burst --from 7500 --rate 12
--size 960x540`; the old row is pictures 102, 105, 107 and 112 of the old game's recording of the same walk at 12 pictures
a second. Only the sheet is kept.
