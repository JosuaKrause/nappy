# Playtest grassy-pelican — The first obstacle, the ranting man, the lag, the water main and the army's fence

2026-12-24.

Five notes captured into the inbox by the orchestrating session, from the player's answers on the
page of pictures (pull request #2231) and from their playing on the phone: inbox #2805, on the burst
water main's first still; #2806, on the army's barriers, the police's and the boom; #2808, on lag on
the phone; #2809, on the shouting man and the leaf blower; and #2812, on the tutorial's first
obstacle and the market stall. The words before "--" in a quote are the name the page gave the
section or the picture they answer. The quote blocks are the player's words; everything else is the
assistant's, marked as such.

## #2805

1. **Context** (the assistant's):

   Of the first still picture of the burst water main modelled anew (entry plaid-swan), "Broken pipe in the washed-out hole, first look" on the page #2231: https://github.com/JosuaKrause/nappy/raw/f9008efd8286d1f9105c18b03f977b5a4e9afc62/docs/evidence/curly-walrus-the-main-washes-out-the-street-2026-12-24/first-still-street-across.webp. It answered the assistant's question "Is this the scene you meant?". In the picture the asphalt round the hole is dark and has patches of mud, the water's white fan begins below the pipe's break and not in it, and the break is in the middle of a length of pipe, away from its flanged joint.

2. **The note.**

   > Why is the street wet? Why is the fountain coming from somewhere not the pipe? Breaks would happen where two segments meet

3. **The player's words.**

   > What is an that random dirt on the street?

4. **The player's words.**

   > You don't need the crack in the pipe. The misaligned segments already fully convey the message

## #2806

1. **Context** (the assistant's):

   Of the army's barriers (entry teal-egret), the sheet "Army barriers A, B, C" on the page #2231: A concrete walls with a single coil of wire on top, B baskets of earth with sandbags (the assistant's pick, built on meanwhile), C steel beams before a low wall. It answered "Which one do you know at once as the army's: A, B or C?". The two photos are taken in as reference pictures under docs/reference/ first.

2. **The note.**

   > I added two new photos regarding army barrier. But also just a fence with barbed wire at the top would work. But your barbed wires just don't look right. Maybe I can find a photo

3. **The player's words.**

   > I added more photos of fences. I think the one with concrete plus wired fence plus barbed wire looks best. Also I included a photo of an abandoned / broken house

4. **The player's words.**

   > There is also a video with a brief view of a fence with barbed wire

5. **Context** (the assistant's):

   Of the picture "Army fence and police concrete" on the page #2231 (commit 3c045ddf6): top the army's fence with rings of wire, middle the same with straight wires only, bottom the police's concrete. The question there: "Rings or straight wires?", with the pick "the rings", which this turns down.

6. **The player's words.**

   > Army fence and police concrete -- I like the police one and the straight wires. The rings look nothing like the reference anyway

7. **The player's words.**

   > in the horizontal view the signs face the wrong direction
   >
   > nobody from that side would be able to read their side's sign

8. **The player's words.**

   > the boom looks nothing like its reference

9. **The player's words.**

   > also the stop sign shouldn't stick out

10. **Note** (the assistant's, added at filing):

   The photos they speak of are in the repository (pull request #2807), in `docs/reference/`:
   `fence-on-concrete-wall-barbed-wire-01.jpg` and `-02.jpg`,
   `barbed-wire-coil-over-iron-fence-01.jpg` (from the video), `barbed-wire-coil-over-strand-01.jpg`
   and `-02.jpg`, `fence-chain-link-gate-barbed-strands-01.jpg`, `wall-concrete-tall-slabs-01.jpg`,
   `guard-post-stacked-concrete-blocks-01.jpg`, `fence-steel-mesh-angled-top-01.jpg` and `-02.jpg`,
   and `house-abandoned-open-windows-01.jpg` and `-02.jpg`.

   The inbox note holds no context for the statements after "Army fence and police concrete". They
   are read as said of the pictures on the page: of the signs on a street running across, which
   signs not being named, and of the checkpoint's boom and the stop sign on it.

## #2808

1. **The note.**

   > The intro camera movement is very laggy on the phone now but then it gets better when the game starts but also later starts lagging again. Should I create a performance profile dump

2. **The player's words.**

   > I added it to the Dropbox folder. In the middle I was basically jumping half a block. Also I noticed the yeller is updated in game. I thought you wanted to put all new graphics in the pr for me to review?

3. **Note** (the assistant's, added at filing):

   The player's frame record of day 1, as the orchestrating session read it: a frame takes 46 ms in
   the median and up to 396 ms, the crowd's step is the largest part, and up to eight steps of the
   simulation run in one frame, which is the jump they speak of. The last two sentences of the
   second statement are of the shouting man and of the page of pictures, not of the lag; what they
   say of his clip is in #2809.

## #2809

1. **Context** (the assistant's):

   Of the clips "Shouting man (clip)" and "Leaf blower (clip)" on the page #2231, section "In the game already, and you have not said anything on them yet"; both are in the game since #2771. The words before each "--" are the page's names of the clips.

2. **The note.**

   > Shouting man (clip). -- I like the old take with a hooded bearded gray haired old man ranting about. right now they look young but with gray hair and flailing their arms around instead of ranting
   >
   > Leaf blower (clip). -- I think just remove the leaves and then it looks good

## #2812

1. **Context** (the assistant's):

   Said with the answers to the same section of #2231, whose third clip is "Market stall, the seller moves". The market stall now fills a whole sidewalk (what shuts a sidewalk, #2776), makes no noise, and is what the first obstacle of day 1's tutorial can be. Their last sentence only says where a photo for reference lies; it is left out here, since it holds a camera's file name. The photo is in the repository as market-stall-tarp-fruit-crates-01 (pull request #2811).

2. **The note.**

   > for the tutorial I'm thinking the first obstacle should be a truck not a market stall. The nature of the market stall I think we need to change a bit which would make it more suitable for later lessons not the first one. I'm thinking of it taking up only half the sidewalk and having noise that increases excitement from the seller trying to praise their wares. A truck blocks the whole sidewalk so it's very obvious that you need to cross. A market stall would still look somewhat open but the player should cross anyway. This can't be the first lesson. I saw a market stall in an alley facing towards the street that is a pretty cool application. As a new direction I propose to put the market stall at the side of the road (or have it in an alley as before as I described above) facing towards the sidewalk. The animation should then be either the seller praising the wares or haggling loudly with a customer.

3. **Note** (the assistant's, added at filing):

   The market stall does raise excitement near it in the game today (its row in the event catalogue
   has a pulsing field), which the context above misses where it says that it makes no noise.

## Review items these words answer

**Note** (the assistant's, added at filing). Four items under `docs/review/` are answered and go with
this filing:

- `2026-12-23-curly-walrus-downy-trout` (does one see from afar which dog is dangerous) and
  `2026-12-22-golden-bunny` (does the black dog's stare read as given up, or as about to charge):
  both by "love it" (inbox #2800 in brisk-alpaca), said of the clips of the dogs in the running game,
  the one that gives up among them.
- `2026-12-23-curly-walrus-jolly-koala` (do the man who shouts and the man with the leaf blower look
  right on the street): by the two statements of #2809 above, on his looking young and flailing, and
  on removing the leaves.
- `2026-12-23-curly-walrus-tiny-yak` (is the market stall seller's motion right, or is he to stand
  still): by #2812 above, "The animation should then be either the seller praising the wares or
  haggling loudly with a customer." The restaurant's guests and waiter, whom that item names beside
  him, are not asked about there: the item holds their motion as approved already.
