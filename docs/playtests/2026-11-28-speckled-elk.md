# Playtest speckled-elk — The pre-refactor release at the root, main at /rc/, and four notes on the candidate

2026-11-28.

Note #1811, captured into the inbox by the orchestrating session from the player's first message of
the session, with a word appended after the player asked how to start the game without saving. Five
points: what the site serves, and four notes from playing the release candidate.

## #1811

1. **The note.**

   > orchestrator, continue. a few things 1) let's use the version before the refactor as the deployed default version for now (it is already properly tested and serves as comparison to the rc). the rc should just always be main. and not a specific tag or anything. comments about the rc/main 2) the game doesn't start as discussed. we said the camera would go to the park and then show the way back to home. (interestingly that worked correctly the second time I tried)  3) the thought bubbles are not intuitive and show the wrong arrows (besides, I said to remove the arrows) also the graphics don't look like the in-game counterparts so that's very confusing 4) the blockade though bubble shows up way too early which is very confusing since it basically tells the player they are going the wrong way even though they are still on the correct path. 5) it is now very laggy we need to sort that out

2. **Context** (the assistant's):

   Said in the orchestrating session on 2026-11-28, at its start. At that moment the release candidate at /rc/ was v0.30.0-rc.11 and the root of the site served v0.29.3 (from the restart prompt). The thought bubbles are grassy-beaver's (#1806, a hint over her at the moment it applies); the opening shot is grassy-beaver's too (#1805).

3. **The player's words.**

   > could be that the first try was an old saved run that was still on day 1 so it wouldn't show the intro sequence

4. **Context** (the assistant's):

   Said right after the note above, about point 2 (the opening shot to the park and back home showing only on the second try), following the player's question how to start the game without saving.

5. **The player's words.**

   > it's also laggy on the laptop so you can measure yourself actually

6. **Context** (the assistant's):

   Said while point 5 (the lag) was being filed, the filer's item saying a phone's frame record would be asked of the player if the desktop showed no lag.

7. **The player's words.**

   > can we point to v0.29.2 without removing v0.29.3? otherwise let's just remove that tag

8. **Context** (the assistant's):

   Said about point 1 (the root serving the release from before the refactor), before any answer. The filer's item already proposed a checked-in file naming the root's release, which serves v0.29.2 with the v0.29.3 tag left in place.

9. **Read as:** (the assistant's interpretation, not the player's words)

   The root is pointed at v0.29.2 by a checked-in file naming the release, and the v0.29.3 tag stays; removing the tag is the fallback only if pointing proves impossible.

10. **The player's words.**

    > not web export

11. **Context** (the assistant's):

    Said right after "it's also laggy on the laptop so you can measure yourself actually", while the lag item said the web export would be measured in a browser, with the desktop build beside it.

12. **Read as:** (the assistant's interpretation, not the player's words)

    The lag the player sees on the laptop is in the desktop build (the game run natively, as tools/run.sh runs it), not the web export, so the desktop build is what is measured.

13. **The player's words.**

    > normal game

14. **Context** (the assistant's):

    Said right after "not web export", about which build of the game lags on the laptop.

15. **Read as:** (the assistant's interpretation, not the player's words)

    The lag is in the normal game on the laptop, as the player plays it (tools/run.sh with no dev flags, windowed), so that is what is measured.

16. **Read as:** (the assistant's interpretation, not the player's words)

   - "the version before the refactor" is v0.29.2 (2026-10-19), the newest release cut before the
     refactor's changes to the game reached a release; v0.29.3 (2026-11-25) is the patch after the
     refactor (gentle-beaver #1788).
   - "the rc should just always be main" is `/rc/` rebuilt from `main` at every push to it, with no
     release-candidate tag cut for it.
   - "comments about the rc/main" introduces points 2 to 5, which are remarks on the candidate,
     that is on `main`.
   - "I said to remove the arrows" corrects the reading of spry-wombat #1772, which kept one arrow
     beside each bubble's picture for the four hints that point at a place.
   - "can we point to v0.29.2 without removing v0.29.3?" is answered yes: a checked-in file names
     the release the root serves, and the v0.29.3 tag stays.
   - "you can measure yourself", "not web export" and "normal game" are the lag measured on this
     machine, in the normal game run natively, with no frame record asked of the player first.
