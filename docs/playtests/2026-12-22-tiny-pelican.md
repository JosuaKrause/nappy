# Playtest tiny-pelican — No thought calls a thing harmless, the intro at one fixed speed, no shell variables in a GitHub write, and how the police put up their barrier

2026-12-22.

Five notes from the session chat, filed from the inbox. The first two answer the questions the
assistant had open on the tutorial's thoughts and the intro's camera; the third is about how agents
write commands; the fourth is about the police closing the park on day 12, and the last about the
tutorial's thoughts again. All that is quoted is a note's `>` lines; the rest is the assistant's.

## #2587

1. **Context** (the assistant's):

   Answers the open question of grassy-kestrel (the tutorial's thoughts), as it was put in the chat:

   "1. Should the thoughts that only say something is *harmless* go too? Today you said a thought should only come if she has to take an action. Earlier, you'd wanted the tutorial to also teach what's harmless. I'd take them out, so that every thought means "do something now". Then nobody tells you anymore that something is safe to walk past."

   The earlier words are inbox #2045 in teal-gecko. The second question of that message, the speed of the intro's camera, is not answered yet.

2. **The note.**

   > we don't need thoughts that tell you something is harmless. that's the opposite what we want to teach.

3. **Read as:** (the assistant's interpretation, not the player's words)

   Every thought whose message is that a thing is harmless goes, on every day and not only in the tutorial. This replaces the part of inbox #2045 in teal-gecko that asked the tutorial to teach which things are harmless. A thought always means that she has to do something.

4. **Context** (the assistant's):

   Said on 2026-12-22 while the fix of the tutorial's thoughts (grassy-kestrel) was still a branch and not in main; which build, day and city was played was not said. A repeat of the dog walker's thought in inbox #2578 in plush-magpie.

5. **The player's words.**

   > I got the dog thought again without having the walker visible

## #2588

1. **Context** (the assistant's):

   Answers this question, with the clip of the whole intro from the running game at the top of #2231 ("Whole intro", part 1 and 2; commit c85c2e72a, the camera at 380 px/s):

   "One question is still open: how slow should the camera go in the intro? You said it was still too fast. The clip is at the top of #2231: Whole intro, part 1 and 2.
   - 8.4 seconds, like in the clip: you can see the shouting man and the dog walker for 1.2 seconds each.
   - 10.6 seconds: they get 1.5 seconds each. That's my pick, because then you have time to notice each thing.
   - 12.8 seconds: the blue van gets 1.5 seconds too, but the intro starts to feel long."

2. **The note.**

   > intro looks fine for now

3. **Read as:** (the assistant's interpretation, not the player's words)

   The intro stays as the clip shows it: 2 s of rest on the park, then the way home at 380 px/s (8.4 s in that city), along the street to her door and straight up to it. "For now" leaves it open to be judged again in play. That more people are put on the middle of the way goes on, since they asked for people all the way.

4. **The player's words.**

   > oh I think 10.6 seconds would be better?

5. **Read as:** (the assistant's interpretation, not the player's words)

   This replaces the speed of the reading above: the camera's way home takes 10.6 s in the clip's city, which is 300 px/s in place of 380, one fixed speed in every city. The 2 s of rest and the way stay as in the clip.

6. **The player's words.**

   > but again the speed should not be defined by the total time. the speed should be constant and the total time should depend on the route

7. **The player's words.**

   > yeah the slower one works. one thing don't smooth out the turn in the end. go first horizontally to the door -- then vertically

8. **Read as:** (the assistant's interpretation, not the player's words)

   Said of the clip at 300 px/s (commit 5790b0590, "Slower intro", part 1 and 2 on #2231): the speed is settled. The last turn, from the street to her door, is a sharp corner: the camera goes along the street until it is level with the door, then straight up. The corners before it, at the junctions, stay rounded, since the words name only the turn in the end.

## #2590

1. **Context** (the assistant's):

   On 2026-12-22 the write guard refused a reviewer's approval of a pull request because the identity wrapper stood in a shell variable. The rule that a denial is a stop then made the assistant ask the player whether the same approval may be sent with the wrapper written out; the answer was "yes, wth". The assistant explained the guard and proposed: "if the right bot was already in the command and the script just couldn't read it, we write it out in full and send it again without asking you. [...] The script itself stays exactly as strict as it is. Only the written rule about when to ask you would change. Should I change the rule that way?" These words are the answer.

2. **The note.**

   > hmm, okay, how about telling claude's that they can't use env variables?

3. **Read as:** (the assistant's interpretation, not the player's words)

   In place of the proposal: agents are told not to use shell variables in a command that writes to GitHub, so the guard can read it and the refusal does not happen. It covers the wrapper, the role and the write itself; other commands may use variables. The rule that a denial is a stop stays as it is.

## #2592

1. **Context** (the assistant's):

   Answers: "do the policeman, the guard and the robber look right to you? Their clips are on #2231", clips of the running game at commit 07372a858 with their walks in 32 pictures. "The barrier" is the police's striped barrier with posts round a park, which two officers put up as they walk along it (day 12, "Policeman in the game").

2. **The note.**

   > the movements look good. putting up the barrier doesn't look as good as in the old version because back then it was about getting something not something realistic looking. but for now we can keep the movements -- we just have to think about how the barrier putting up will look like

3. **Context** (the assistant's):

   Answers: "should I have a clip made of the new way to put up the barrier? Right now the policeman just walks along the edge, and the barrier appears behind him on its own. These are the options:
   - A: He puts up posts and pulls the tape. He bends down briefly for each post, sets it on the ground, and the tape runs from it to his hand while he walks on. That's my pick: you can see where the barrier comes from, there are still only two men, and the park closes in the same 12 seconds.
   - B: The posts are already there, folded down in the ground. He unfolds them and just pulls the tape.
   - C: Two men per side, one with posts, one with tape."

4. **The player's words.**

   > A but without bending down. he can just drop the poles as he walks

## #2593

1. **Context** (the assistant's):

   Said of the tutorial's fix (grassy-kestrel, still a branch), after the assistant reported: "I told you she'd never get into the dog walker's noise if she crosses after the thought. A more exact measurement shows that isn't true yet [...] crossing after half a second: in 13 of 24 cities; crossing after 0.8 seconds or later: in all 24. So the thought comes too late for a normal player. [...] It won't go into the game like this".

2. **The note.**

   > a late warning is better than a confusing or incorrect warning

3. **Read as:** (the assistant's interpretation, not the player's words)

   A thought is never shown earlier at the price of being wrong or unclear: she sees the whole thing, it is ahead on her side, and she has to act. That it comes late does not keep the fix out of the game. Making it come earlier is worth doing only where the thought stays right.
