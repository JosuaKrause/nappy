# Playtest plush-magpie — The tutorial's thoughts, the camera's way home, a yes to the escape, and one rule for every vehicle that moves

2026-12-22.

Six notes from the session chat, filed from the inbox. The first two were said after playing day 1 on
`main`; the others while the player went through the page of new models, pull request #2231, and the
questions beside it. All that is quoted is a note's `>` lines; the rest is the assistant's.

## #2578

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, after playing day 1 (the tutorial) on main, at f06b7fe2a or a little before it.

2. **The note.**

   > okay, I just played the tutorial on main and it doesn't make sense. there was a stall on the other side of the street and I got a thought bubble. this violates the rule we established earlier that 1) the obstacle should come on her side so she actually has to take an action and 2) the thought should only come if she has to take an action. next, there was a dog thought bubble which didn't make any sense since the dog walker came from above and I was walking horizontally 1) she wouldn't be able to see the dog at all 2) it is not relevant at that point nor actionable since the dog walker isn't actually on the path at this point (since she hasn't turned yet) 3) the warning should appear when the player can actually see the dog walker *and* it is in the direction the player wants to take.

## #2579

1. **Context** (the assistant's):

   Said in the same message, of day 1's opening shot on main, whose camera travels from the tutorial park back to her door. A slower, fixed speed and a longer rest are being built (pebbly-newt, tall-penguin) and were not in what they played.

2. **The note.**

   > next, the camera walk back is still too fast, it shouldn't go diagonal on the home block. it should go up to the position of the door horizontally and then move vertically from there to get to the door

## #2580

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, of the clip "Escape with two hallways" on pull request #2231 (docs/evidence/escape-two-hallways-2026-12-22/way-down.mp4 at 845478938), the entry azure-bison. The assistant had said beside it that two things are still worked on: 1.2 s to react once the picture is fully there, and a basement as hard as before. No work beyond that is asked.

2. **The note.**

   > Escape with two hallways -- looks fine

## #2581

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, of the clip "Intro with obstacles, after" at the top of pull request #2231 (docs/evidence/pebbly-newt-obstacles-on-the-way-2026-12-22/after.webp at 316f059ae; the entry woolly-lynx). In it the moving vans, containers and open manholes stand on the streets that cross her way, at the edge of the picture and past in under a second; on the sidewalks she walks along only the food stand stands. The dog walker the lesson sends is not in it, since he is sent when she comes near.

2. **The note.**

   > Intro with obstacles, after -- the only obstacle I see is the food stand nothing else

3. **Read as:** (the assistant's interpretation, not the player's words)

   The obstacles the shot is about are the ones on her own way, the lesson's first: the dog walker ("if there's a dog walker the dog walker can just spawn new at the original position when the player comes by", inbox #2573) and what else she meets walking the drawn route. They have to be there and be seen, in the picture's middle and long enough.

## #2582

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, of the pictures "Van with cones, close" and "game size" on pull request #2231 (c4854aecc, pull request #2574): seven cones on the road beside the repair van, one tipped over; on the street running up it lies along the road.

2. **The note.**

   > Van with cones -- horizontal looks fine. vertical the cone should fall towards the curb

3. **The player's words.**

   > otherwise it just looks like an upside down floating cone

4. **Context** (the assistant's):

   Said a little later, about the same cone on the street running up.

5. **The player's words.**

   > you can just use the horizontal tipped cone, no?

## #2583

1. **Context** (the assistant's):

   Said in the session chat on 2026-12-22, in answer to: "should the fire truck, the police car and the army trucks also be deadly at the front and side as soon as they're moving? Right now, the side of the first two just stops her, and army trucks never kill her. I'd say yes to all three, so every moving vehicle is equally dangerous." The rule is inbox #2575's (the entry speckled-wombat).

2. **The note.**

   > new car rule should apply generally. the side is okay came from the smaller draw size earlier -- now this problem doesn't exist anymore

3. **Read as:** (the assistant's interpretation, not the player's words)

   Every vehicle that drives follows the rule of inbox #2575: the traffic's cars, the fire truck, the police car, the army trucks of the convoy, the unmarked van and any other. "The side is okay" (jolly-hare for the fire truck, sunny-finch for the police car) was decided when vehicles were drawn smaller than they are now, and that reason is gone. What it does to day 13 and the escape is measured before it is kept, the assistant's care.
