# `--zoom` on a day that waits at her door

**Claim.** With `--zoom 0.25` her camera drew the play zoom, not a quarter of it, on a day that opens at
her door; after the fix it draws the quarter. Four stills, one seed. Limits: one seed and one day; the
frames show the picture is as wide as the flag says, nothing about the rest of the day.

**Command** (the same for all four, 2 seconds, 1280x720, the flag only where named):

```sh
DISPLAY=:42 GALLIUM_DRIVER=d3d12 tools/shot.sh out.png 2 --seed 4242 --day 3 [--zoom 0.25]
```

| File | Flag | Code |
|---|---|---|
| `before-without-flag.png` | none | base, `25914d4d1f15f8f1fe952a0cf72eb382b296a7a7` |
| `before-with-flag.png` | `--zoom 0.25` | base, `25914d4d1f15f8f1fe952a0cf72eb382b296a7a7` |
| `after-without-flag.png` | none | fix, `159bbe397cacb2bdaa1911a9cca8998f3956ae09` |
| `after-with-flag.png` | `--zoom 0.25` | fix, `159bbe397cacb2bdaa1911a9cca8998f3956ae09` |

The fix is in `src/dev/dev_rig.gd` (`DevRig.apply_zoom()`); its head is `refs/pull/N/head` of the pull
request that carries this folder. The "after" pair ran on a working tree equal to the fix commit.

**What they show.** Without the flag the picture is the play zoom before and after, unchanged. With the
flag the picture before the fix is the play zoom (the camera's own `zoom` read 0.5 while the viewport
drew at 2.0), and after it a street grid four times as wide as the play view. The same seed with
`--walk north`, which moves her camera, was wide before the fix too, which is how the fault hid.

Files kept: the four stills only; the run logs say nothing the stills do not.
