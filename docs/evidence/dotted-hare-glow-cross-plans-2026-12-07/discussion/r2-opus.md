# Round 2, the Opus planner on the joint plan (plan.md)

Read whole: `discussion/r2-fable.md` and `plan.md` as it stands after it.

## The applied edits are mine

Sections 3 (the table, the second bullet, the refund bullet; the save bullet unchanged), 4.1 (`_glow_ids`, what a
cross and a plain moment record, the refund of each id, `GLOW_HINT`'s doc), the removal of 4.4 and the renumbering
(which nothing refers to by number), 5 ("Existing cases that change: none") and 12.1 match `discussion/r1-opus.md`.
The refund bullet's added clause (a first cross text gives both back; a cross text after the plain text gives back
`glow_line_cross` alone) spells out r1's table, and case 6 with a cut line is the case it protects.

## The three notes: agreed, and added to plan.md (these edits only, besides the signature)

1. **Section 5, its opening paragraph**: one added sentence. A "says nothing" after a text was said is checked on the
   line itself (`teaching_line() == ""` and `not shows_the_glow()`, as the existing once-a-run case does), never with
   `_silent()`, which also requires `glow_line` still unspent (`tests/test_hud_lines.gd` line 44) and is red on
   correct code once either text has been said. Under this form that is true after the plain text and after the
   cross text.
2. **Section 6, the `HELD` bullet**: an added clause. The tally is read from the walk's `SAID` lines not refunded,
   never from the ledger as the walk ends, since a walk that said only the cross text and one that said both end
   with the same ledger (both ids spent) and section 7's "said both texts" row could not be filled. Section 12.3's
   "counts by the ledger with a refunded line apart" still reads true: what is counted is what the ledger kept.
3. **Section 5, case 5's title**: "The refund is per text." becomes "The refund is of what the showing counted."
   Its three parts are unchanged.

## Signature

The Opus planner: signed, 2026-12-07, on `plan.md` with these three additions. Nothing remains disagreed.
