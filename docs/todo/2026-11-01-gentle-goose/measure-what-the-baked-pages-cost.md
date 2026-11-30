**What is left of measuring what the baked pages cost.** The baseline on the run log's own lines is retained
(`tools/decisions.sh gentle-goose`, evidence `docs/evidence/gentle-goose-atlas-cost-2026-11-30/`): native headless and
windowed and desktop Chrome on the stock debug web template, with the page sizes as the memory figure. Three things remain.

- **The desktop threadless web reading.** The pages are read on the custom threadless release template
  (`tools/build-web-template.sh`, then a release export). A release build writes no run log, so its reading is the
  console's `[Main] N atlas pages held from startup in N ms` line, taken with `web-boot.mjs` beside the debug figures.
- **The CPU read separated from GPU completion.** The run log's page time stops before the first draw uploads the
  texture. A windowed run with its window in view for the whole interval (a frame trace, verify's windowed-capture
  reference) is what can show the upload; it is the orchestrator's to arrange, and a covered window cannot.
- **Whether to reduce the events page.** It is the one page that costs: 810 x 1127 (3.48 MiB of the 6.0 MiB the startup pages
  hold), about 12 ms of the boot's 20 ms natively and 19-25 ms of 36-48 ms on the web. The entry's deliverable is an
  optimization ([PLAYTEST-86](../../playtests/PLAYTEST-86.md)), so the decision is whether the page is reduced (fewer or
  smaller members, without changing what is drawn) or left, and a reduction carries its before and after distributions
  over equal windows. No result here is assumed to explain the older laptop hitch, which predates every atlas path.

The phone's timing and the older laptop hitch are dropped (see this entry's README); the phone check is an eye test.
