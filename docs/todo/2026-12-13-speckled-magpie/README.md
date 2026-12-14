priority: next

# speckled-magpie — A pedestrian modelled in Blender, with a proper walking animation · filed 2026-12-13

**The player's words** (inbox #2193 in lilac-ibis; the playtest file is `docs/playtests/2026-12-13-lilac-ibis.md`), direct quote: "Okay the new car looks good! Can you try a pedestrian next? Is there some human walk animation guidance in blender?", and a few minutes later, direct quote: "I want a proper walking animation".

While this entry was being filed they asked, direct quote: "Also with the car are the wheels disconnected from the body? Or how does the animation work?", and said, direct quote: "We can use blender to create the shadows, too".

**What it follows.** The trial of one parked car modelled in Blender and shown beside today's (rosy-dolphin; the player's idea is inbox #2176 in bouncy-trout). "The new car looks good" is their answer to its question, whether the look is worth taking further, and the pedestrian is what they asked for next.

**Read as:** a full walk cycle of several frames and not the two poses a pedestrian swaps between today: both legs take their turn in front, knees and arms move as a person's do, and the foot on the ground stays where it was put down while the body passes over it. Read as well: "try" asks for a trial like the car's, shown beside today's pedestrian, with nothing put in the game until the player has seen it.

**The wheels question, as answered:** in the game a car is three pictures, the body, the trim and the wheels (`CarLook`). The wheels stay on the road and do not turn; the body and trim rise and fall about a pixel over them as the car covers ground. The Blender car is one still picture, so a car that goes into the game is rendered in those parts.

**The shadows, read as:** the shadow under a thing can be rendered from its model and take the place of the ovals the game draws today. The trial shows it on the pedestrian and on the car.

**What they have said about shadows before.** That the ovals do "not read as shadow", with two ways out and no choice between them: "either we keep the oval for shadows and adjust their number and extent to what makes them look reasonable or we draw a custom shadow for each object that resembles what we would expect a shadow of that object to look like" (minty-hedgehog). The first way was built: a car's shadow is one oval under each wheel pair (the record silver-egret). Later, "We will want better shadows anyway soon. The ellipse ones don't work well" (velvet-marten), and every oval became a picture drawn from the shadow page (the record gray-badger). **Read as:** a shadow rendered from the model is the second way, now with a tool that makes it. It would replace what silver-egret built for a car, and draw from a page of pictures as gray-badger has it; the trial replaces nothing.

**What the player has said about walking figures before**, which the cycle answers to:
- "one gripe I have with the video is that the leg movement happens independently from the movement on the ground so it looks like the objects are floating and just coincidentally moving their legs, too" (PLAYTEST-30).
- "the arms of the player are too long. the legs have two knees/bends each. the movement of the legs of players and npcs are not realistic" (PLAYTEST-42).
- "movement is not always just swapping the legs for sideways movement the legs need to be spread and closed alternating -- maybe using a third stride post with the opposite leg in front" (PLAYTEST-65).

**Their question, whether Blender has guidance for a human walk.** Blender 5.2 ships a posable human skeleton (the Rigify add-on's human rig) and an importer for recorded human motion (BVH files), both without an install; it ships no ready-made walk. The walk is posed by the trial's own script, from the poses a walk is taught by (heel down, weight down, legs passing, push off, once for each leg).

**Items.** [a-walking-pedestrian-beside-todays.md](a-walking-pedestrian-beside-todays.md), then [shadows-rendered-from-the-models.md](shadows-rendered-from-the-models.md).

**Proposed, not asked for:** the band `next` (the player said "next" of the order after the car, which is read as this band); that the trial installs nothing in the game; and that the entry holds the trial only, so what comes after it is filed from what the player says about it.
