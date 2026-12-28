# The policeman's walk, clips that start over with nobody in them

The player of the first clips: "even in the 32 the policeman slightly slides or maybe there is a jump in the animation?" (inbox #2552). Both, and both were the clips':

- **The jump:** the clips started over after 4.6 and 2.5 cycles, in the middle of a step. Here the men come in from outside and leave again.
- **The slide:** the man who goes up the screen went at his full speed, where the camera shortens the ground to 0.643 of it, so his standing foot slid 11 px in every step. In the walk of 32 he goes at 0.643 of it here, which leaves 4.2 px in every step, since his pictures are made from 25 degrees and the streets from 40; the walk of 8 is as in the game today.
- Going sideways the standing foot stays where it is in the model. In the pictures it wavers by up to a pixel, since a picture has whole pixels.

`policeman-walks-in-and-out.webp` is at the game's size at 80 px/s, `policeman-feet-in-and-out.webp` his feet three times as large at a quarter of the speed. Above 8 pictures, below 32. Put together from the pictures, not recorded.

`clip.py` is that of leafy-stork-men-walk-in-32-2026-12-21 at 213e0108fc2f800ca4c72de2b6d564952e9ba663 (`feature-leafy-stork-the-three-men-walk-in-32-pictures`; its README has the pictures), with other starts and the share up the screen. The pictures of 8 are `art/illustrated/` there, those of 32 come from its `render.py`.

```bash
uv run python clip.py --before DIR8 --after DIR32 --man policeman --speed 80 --seconds 4.4 --out policeman-walks-in-and-out.webp
uv run python clip.py --before DIR8 --after DIR32 --man policeman --speed 80 --seconds 1.8 --slower 4 --larger 3 --box 0,56,200,112 --out policeman-feet-in-and-out.webp
```
