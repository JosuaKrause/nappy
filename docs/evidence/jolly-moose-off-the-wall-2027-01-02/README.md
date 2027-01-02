# Nobody walks at a slant into a house's wall

**The claim.** At one place, somebody she bumps beside the houses walked on half inside the wall and drawn sideways before;
now he stays on the sidewalk and faces the way he goes.

**Its limits.** One city, one day, one place, two walkers in four and a half seconds. It says nothing about how often
either happens, and nothing about the feel of the bumps.

**The file.** `bumped-beside-the-houses.clip.webp`, two captures side by side at the game's pace (10 pictures a second),
cut to 160 by 300 px beside her and shown twice as large.

**Made from.** Left, `before`: commit `019daaffe56543b142d02d8b2231697129b4584d`. Right, `new`: commit
`e2e4fa89dd90bfc7f092396aed78b25faea7eb3d`, a head of the branch `fix-nobody-walks-in-the-wall`. For each the page was
built with `tools/game.sh page` and captured with

```
node game/crates/the-game/page/look.mjs --browser CHROME --page PAGE \
  --query "seed=90210&day=3&at=3330,3600&invincible=1&no-title=1" --game-time --bare --rate 10 --from 6400 \
  --burst FOLDER --walk "Stand:11400"
```

The first 45 pictures of each are in the clip; the crop is `560,220` to `720,520` of a 1280 by 720 picture.

1 file besides this one, 514 KB.
