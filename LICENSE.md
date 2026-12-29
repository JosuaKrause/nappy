# Licensing: what MIT covers here, and what CC BY-NC-ND 4.0 covers

The [MIT license](LICENSE) covers this repository's **code**: everything under `src/`, `tests/`,
`tools/`, `.claude/`, and the project configuration files (`project.godot`, export presets, and the
like). Use it, fork it, learn from it, ship things built with it. The patch under
`tools/web-template/patches/` changes the Godot engine and holds lines of it; Godot's own MIT notice
([LICENSE.txt](tools/web-template/patches/LICENSE.txt)) stands beside it. The new game under
`game/` is code too, under the MIT license. In `game/crates/base/src/`, `color.rs`, `floats.rs`, `hash.rs`,
`json.rs`, `polygons.rs`, `random.rs`, `rect.rs`, `screen.rs`, `sort.rs`, `vec2.rs`, `whole.rs` and `words.rs`
follow Godot's sources and hold them in another language; Godot's MIT notice
([LICENSE-godot.txt](game/crates/base/LICENSE-godot.txt)) stands beside them, and the notice of the PCG32
generator `random.rs` follows, under the Apache License 2.0
([LICENSE-pcg.txt](game/crates/base/LICENSE-pcg.txt)). The cutting of outlines under
`game/crates/base/src/polygons/` is a port of Clipper2 by Angus Johnson; its Boost Software License
([LICENSE-CLIPPER2.txt](game/crates/base/src/polygons/clipper/LICENSE-CLIPPER2.txt)) stands beside it.
The font under `game/fonts/open-sans/`, Open Sans SemiBold 3.003, is neither: it is by the Open Sans Project
Authors, under the SIL Open Font License 1.1 ([OFL.txt](game/fonts/open-sans/OFL.txt)), and the sheet of letters
baked from it stays under that license. It is the font Godot 4.7 brings and the old game writes with, its file
`thirdparty/fonts/OpenSans_SemiBold.woff2` unpacked and otherwise as it was.

**Everything that makes this repository a game rather than a codebase is licensed under Creative
Commons Attribution-NonCommercial-NoDerivatives 4.0 International**, the full text of which is in
[LICENSE-ASSETS](LICENSE-ASSETS). That is:

- everything under `assets/` — the art, sprites, tiles and icons;
- everything under `docs/` — the design documents, the narrative and its characters, the playtest
  records;
- the game's title and its story.

**In plain language, alongside the legal text, which is the part that governs:** you may read, copy
and re-share this material as it is, in whole or in part, as long as you credit the project and link
back to the license. You may not sell it, and you may not publish a modified or derivative version
of it. This **permits verbatim sharing with credit**, which a bare "all rights reserved" statement
does not, and it still **forbids selling it and forbids an altered version**.

If you want to do something this license does not cover — sell the assets, publish a derivative, or
anything else outside verbatim credited sharing — ask; open an issue.
