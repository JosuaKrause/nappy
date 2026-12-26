# Round 2, the Opus planner

**I sign plan.md once A1, A2 and B1 to B6 are in, in these words or better ones.** The rest is for its drafter to weigh.
## A. The three that were Fable's alone
1. **Joining as half the writing again: accepted as the low end only.** Section 15 names "the joining taking as long as the
   writing" as a risk, so the range has to hold it. Section 13, put: "The joining after it is taken as half as much
   again at the least and as much again at the most, until step 2 gives a figure of its own." With 21 to 27 days of
   writing (8,100 lines a day) that is four and a half to eight weeks: one to two months stands.
2. **A gate missed twice stops the work: not accepted.** The player asked for the move; stopping it is their word. Put, in
   section 9: "Missed twice, no new part is started, what is under way is brought to a commit, and the player gets both
   games' figures, what a third try would change, and our pick. They say whether it goes on." Question 2, put as its
   title: "What must step 1 and step 2 show, so that we go on without asking you again?" and at the end of our pick: "If a
   second try misses it too, we stop starting new parts, show you the figures, and you decide."
3. **The Mac's one command: accepted**, but it is no question that needs them now: before step 6 it is rarely used, and nothing
   waits for it. Move it to "Built on our pick without waiting": "To try a branch on the Mac you run one command; it builds
   the page and opens your browser." `build.sh` refuses all but Linux x86_64 today: the workspace part adds the Mac's tools.
## B. Wrong, missing or not buildable
1. **The runner and comparer is needed in stage 0**, not later: "every recording came out the same twice" and "two real parts"
   cannot be shown without it. In section 5 it waits for `base` alone; the count in section 6 becomes 3 for the recorder, 1
   for the runner. The numbers there also leave out workspace, rules, the suites' table, captures and bake. Put: "about 14 in
   stage 0, about 23 with step 1".
2. **"`cut.py` finds no name without a contract" cannot come true as it is:** the script reads GDScript, which stands still.
   Put: "The contracts' authors keep a list beside `cut.py`: each of the 796 names, and the function, value or trait that
   meets it. Stage 0 ends when no name is without a line and the script finds each named thing in the crates."
3. **The proof runs depend on this machine's own sines.** GitHub's Linux may have another version of that library (here glibc
   2.43), so recordings can fail there for no fault. I did not try it. Section 8, put: "The proof runs are made here by
   the part's builder and by the runner before a rollup closes. At GitHub they run only in an image with the same
   library; until one is shown to agree, GitHub runs everything else and says that it left them out."
4. **What a fingerprint is made of.** The Rust game's insides differ from the old one's, so "every part's state" cannot be
   compared. Put: "of named quantities only (place, way, pace, phase, age, a meter's value, who is there), listed in
   `ports` with their width and order; never of a class's fields."
5. **On the phone the two games still do not do the same work:** the old page's wait holds the planning of a day (here 4.2 s
   beside 1.3 s for the city). Section 9, put: "Before the tag the old page is given a line, shown by a word in its address,
   with the seconds until its city stood and until she could walk. The new page shows the same line and, as the trial does,
   saves its figures as a file (the player: 'Make it also record stats that I can download', inbox #2866). At gate 1 the
   seconds until the city stands are compared, on the phone as by machine."
6. **After a fault she would pay for it.** Going on from a save whose day was under way costs a nerve today
   (`docs/MECHANICS.md`, "Saving and resuming"), and the day begins again. Section 10, put: "A day stopped by a fault
   of ours begins again and costs no nerve", and to the player under "Built on our pick": "If the new game breaks, it says so,
   and the day begins again without costing a nerve." They decided against free retries, so they have to see it.
7. **A part's pull request starts GitHub's tests today**, whatever branch it goes to (`ci.yml`, `pull_request` with no filter on
   branches). Section 6 rests on #2896, still open. Put: "#2896 is merged before the first part is handed in."
8. **Who waits is said in two ways.** Section 5's "but for the last five rows" is wrong (rules and the suites' table wait for
   nothing). Put: "but for the root, the replays, the tools, the recipes and the rigs, and what lands with the switch."
9. **The docs wait for the switch in one table and land with it in section 11.** Put in the table: "written from step 4 on,
   lands with the switch". The false sentence at line 1856 of `docs/ARCHITECTURE.md` is corrected now, not then.
10. **Regions name the seals six times** (`region_planner.gd:617` to `:747`), and seals are step 3. Section 5, put at
    closures-and-regions: "the city's regions in step 1; the walls and doors of a day in step 3".
## C. The player's words
Kept but for one: section 12's list for the skill lacks "Names are content, never identifiers, and new names are American
English." "Only branches should get on demand" holds only with B7.
## D. Are the first two sections plain enough?
Yes, with these changes:
- Rust stands only in the title. Put: "The game is written again in Rust, without Godot, ..."
- "about 170,000 to 220,000 lines with their tests" says nothing to somebody who plays. Put: "The figure rests on how much there
  is to write and how much the helpers wrote a day in the last two weeks."
- On the SVG files, put: "A small tool takes over what Godot does for them, and its pictures are laid beside today's first."
- Question 2, "the events' looks, the resistance, the hints, the screens, the escape": the days' events and their planning wait
  too. Put: "everything but the city, her walk and the crowd".
