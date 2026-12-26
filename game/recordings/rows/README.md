# What the old game answers for the crate `rows`

- `kits_body.gd` (run by `kits.gd`) writes the city's kits, every value and answer: with the baked atlases there
  (`tools/bake-atlases.sh`), `godot --headless --path . -s res://game/recordings/rows/kits.gd -- --no-save` from the
  repository's root. It writes `kits.sums`, checked in, and `kits.txt`, not checked in, which the test
  `city_kit/tests.rs` compares line by line where it is there.
