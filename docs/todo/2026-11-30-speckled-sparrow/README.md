priority: next

# speckled-sparrow — A replaced thought bubble still counts against its three shows · filed 2026-11-30

**The defect.** A thought bubble replaced by another one tick after it goes up still counts against its three shows. Seen on day 10, seed 4242: the checkpoint hut's bubble was replaced a tick later by the cross-the-street bubble, and the first spent a show the player never read. `HintLedger.refund_show()` (`src/run/hint_ledger.gd`) gives a show back only when the hint's own watcher ends it (`src/player/hints/hint_watch.gd`), so a bubble another hint pushes out is never refunded.

**Read as:** a show is spent when the player could have read the bubble; a bubble gone the next tick was not read, so the show comes back whichever hint ends it. The player's ask is that the bubbles read (speckled-elk #1811 point 3).

**Source:** the review of pull request 1851.

**Proposed, not asked for:** the band `next`, the filer's; where the refund belongs (the ledger on a replacement, or the replaced watcher) is the builder's to decide with a test that replaces a bubble one tick after it goes up.
