# Playtest breezy-llama — No release: the new game is refined at /rc/, the old one is removed, and what was seen at /rc/

2026-12-29.

Five notes, captured into the inbox by the orchestrating session in the morning of 2026-12-29 (Eastern Time). The first answers which of the new
pictograms for the badge at the screen's edge are right (pull request #3096, the entry leafy-chipmunk). The second answers what has to
be done before the new game goes to the front address: there is no release, the new game is refined at /rc/. The third is on the loading line as the page
starts. The fourth is on two things that did not work at /rc/: the key M, and the fire of day 3. The fifth starts the removal of the
old game. The times of day the notes' contexts gave were guesses and are left out here. All that
is quoted from the player is in the `>` lines; the rest is the assistant's.

## #3105

1. **Context** (the assistant's):

   The answer (2026-12-29) to the second of two questions asked in the chat: "Which of the new edge pictograms are right? You can see them here: https://github.com/JosuaKrause/nappy/pull/3096. I'd take 1 to 4, 7, and A for 5, 6, 8 and 9."

   The sheet there shows, each in the badge at the edge of the screen that says what is coming: the approved fire truck and robber (a beanie over an eye mask) for comparison; 1 the cyclist (the approved bicycle); 2 the charging dog (the approved dog); 3 the policeman (a peaked cap, after the officer of Health Icons, a free set of symbols, drawn with no badge on the cap and a larger head); 4 the guardsman (a helmet, after the military worker of Health Icons, drawn without the star on its helmet); 5 the guard sent after her at the van, A the same helmet, B a beret; 6 the masked man on the stairs of the escape, A the same helmet, B a hood with a slit; 7 the army's truck; 8 the unmarked van, A closed, B with its side door open; 9 the explosion, A its cloud, B a burst.

   The first question was what has to be done before the release; they asked for more context on it ("1. can you provide more context").

2. **The note.**

   > 2. aren't robber and masked man the same? why two different symbols for them? bike and dog is good. explosion is 9A. unmarked van 8B. 7 looks good. follow the head of the police officer reference more closely. no change needed there. add the star to 5A

3. **Read as:** (the assistant's interpretation, not the player's words)

   Right as drawn: 1, 2, 7, 8B, 9A. The policeman's head (3) is taken from the officer of Health Icons as it is there, unchanged, the badge on the cap included. The helmet of 5A gets the star its reference has; since 4 is the same helmet, it gets it too. 6, the masked man, is open: they ask whether he is not the robber.

4. **Context** (the assistant's):

   Said on 2026-12-29 after the answer to their question whether the robber and the masked man are the same: "they aren't the same person. The robber waits in the alley. The "masked man" is the one who runs down the stairs after her in the escape, and in the game he looks just like the guards, green helmet and all. "Masked man" is just our old name for him, so that was confusing. I'm giving him the helmet with the star too. That way there's one symbol for the robber and one for all the soldiers. If you'd rather have the robber's symbol for him, just say so."

   "The updated 5a" is the helmet with the star.

5. **The player's words.**

   > oh, then the masked man is just the updated 5a

## #3106

1. **Context** (the assistant's):

   Said on 2026-12-29. The question it answers, asked in the chat: "what has to be done before the new game goes on the front page? a) Nothing, release right away. b) Day 1 first, the cars after. I'd do this one, because day 1 is the first thing new players see. c) Day 1 and the cars. That takes a lot longer."

   The front page is nappy.josuakrause.com/, which plays the release v0.29.2 of the old game; rc is nappy.josuakrause.com/rc/, which has played the new game in Rust since the early morning of that day.

2. **The note.**

   > no, we're not doing a release. rc is for us to refine everything. only when we think it is fully ready it gets released. my question is is the rust build in rc now fully?

3. **Read as:** (the assistant's interpretation, not the player's words)

   No release is prepared or asked about; the player says when. The game is refined at /rc/. Since the whole of /rc/ is the game in Rust, the work that waited for the move to Rust ("After we switched over completely we can resume features etc", 2026-12-27) can begin there, in the queue's order, day 1's two notes (teal-badger, round-newt) first; it no longer waits for sandy-bunny's last items, which are about the release and the old code.

## #3107

1. **Context** (the assistant's):

   Said on 2026-12-29, unprompted, while the new game was live at /rc/ (v0.29.3-750-g969d9e3). As the page starts it says how many pictures of the title have come, "11 of 12" being the last but one.

2. **The note.**

   > loading is slowest on 11 of 12 pictures

3. **Context** (the assistant's):

   Said right after the first line. The page counts sheets, each holding many pictures, and calls them "pictures".

4. **The player's words.**

   > also we don't have an atlas anymore?

5. **Note** (the assistant's):

   Measured on the live page on 2026-12-29 with the line held to 10 Mbit/s: the twelve files are fetched side by side, 2.2 MB together. The house fronts are the largest by far, 0.71 MB; the next are the people, 0.43, and the street, 0.25. The fronts arrive last, alone, so the count stands at 11 of 12 for them. Not measured: how long a phone takes to unpack that sheet. Ideas, none decided: fetch before the title only the fronts that are in view there; split the sheet; count by size and not by number of sheets.

6. **Context** (the assistant's):

   Said on 2026-12-29 after this answer: "We still have the atlas. The "12 pictures" you see while it loads are really the 12 atlas sheets the title needs. [...] All 12 sheets download at the same time, 2.2 MB in total. The one with all the house fronts is by far the biggest at 0.7 MB, almost twice the size of the next one. So it comes in last, and the page waits for it alone. What can be done about it: Only load the house fronts you can see on the title screen, and get the rest right after. That's the only one of these that really makes the start faster, so I'd do it. Count by size instead of by sheets. Then the number goes up evenly, but it isn't any faster."

7. **The player's words.**

   > 1. we don't need to show the loading progress unless for debug
   > 2. let's do an upper limit per atlas so the file sizes stay roughly the same maybe?

8. **Read as:** (the assistant's interpretation, not the player's words)

   1: the page says that it is loading, without a count; the count is there with ?debug=1 alone. The sentence that a picture did not load stays, since it is no progress. 2: an atlas sheet has an upper limit for its file, and what is over it goes onto a further sheet. A limit alone makes the sheets even and downloads no less; with the house fronts on several sheets, those the title does not show can come after it.

9. **Context** (the assistant's):

   Said on 2026-12-29 in answer to: "Upper limit per atlas: the bake splits any sheet that gets too big, all by itself. [...] A house or a person always stays together on one sheet."

10. **The player's words.**

    > 2. yeah keep like things together

11. **Context** (the assistant's):

    Said on 2026-12-29, of: "Loading progress: normally it will just say the game is loading, with no number. You will only see "11 of 12" with ?debug=1. If a picture really does not load, it will still tell you and ask you to tap."

12. **The player's words.**

    > 1. do we need to show loading? just don't show any UI before the title screen is fully loaded and when the game starts just keep the camera on the park extending the post-fade timeout until everything needed is loaded

13. **Read as:** (the assistant's interpretation, not the player's words)

    No word that it is loading anywhere, neither before the title nor at the start of a day. Before the title nothing at all is shown until the title stands whole. On day 1 the view rests on the park after the fade until all that is needed is there, and only then goes to her door. Open, our pick: a later day has no view of the park, so there the dark between the screen before it and the day lasts until all is there. What stays: with ?debug=1 the count; after 20 s without anything arriving the sentence that it did not load and to tap again.

14. **Context** (the assistant's):

    Said on 2026-12-29; what stands before the "--" is the line of our answer that it corrects.

15. **The player's words.**

    > Before the title: nothing shows up at all until the title is completely there -- no, only the UI doesn't show up until everything is ready. the rest can pop in as it loads

16. **Read as:** (the assistant's interpretation, not the player's words)

    The street behind the title is drawn as its pictures come in, each as soon as it is there. The words, the buttons and the rest of the UI come once everything the title needs is there. This replaces the reading before it, that nothing at all is shown.

## #3108

1. **Context** (the assistant's):

   Said in the chat on 2026-12-29 about the live game at /rc/ (v0.29.3-750-g969d9e3, the next version being published at that moment). M opens the map of the whole city where the page was opened with ?debug=1.

2. **The note.**

   > M doesn't work on rc in debug mode. also, I cannot find the fire in day 3

## #3109

1. **Context** (the assistant's):

   Said in the chat on 2026-12-29, after the answers on the loading. The old version is the game in Godot: its code in src/ and tests/, and its page at /old/. Until then it stood beside the game in Rust so that both could be compared.

2. **The note.**

   > also let's start removing the old version. we have proven that both are equivalent. everything else is now just regular bug reports / tasks to do
