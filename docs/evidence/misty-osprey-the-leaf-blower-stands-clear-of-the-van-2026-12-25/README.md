# The man with the leaf blower stands clear of the van

**Claim:** with `--seed 4242 --day 6`, on a street running up, the man with the leaf blower stood just above a parked
delivery van that was drawn over him, only his cap showing (`before.webp`); with the day's rule he stands below the
van, whole (`after.webp`). The two vans beside them are the same in both. **Limits:** one place of one day; how often it
happens is the record `docs/decisions/2026-12-24-misty-osprey.md`'s counts, not these stills.

- `before.webp`: commit `2f15e7daa6ae48c77e11759a5e2a5c36028532fd` (`main`).
- `after.webp`: commit `07c211ea1cafef98680c2c5c3bc8a761a860ccff`, `refs/pull/N/head` of the pull request that adds
  this folder.

**How:** the game with `--seed 4242 --day 6 --invincible` at 1280x720, its own camera, with her set down at world
point (2560, 5430) by a throwaway rig that is not checked in (no dev flag places her at a point), the frame cropped to
160 x 413 px round the van at (2472, 5440). He is at (2472, 5376) before and (2472, 5536) after.

**The item's second replay** (`--seed 7 --day 5`) does not show it on the commit of `before.webp`: the man that replay
puts her beside, at (2472, 976), stands with no vehicle below him, so there is no pair of it.
