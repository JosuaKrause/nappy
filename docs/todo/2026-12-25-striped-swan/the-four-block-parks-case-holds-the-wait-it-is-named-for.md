# The four-block park's case holds the wait it is named for

**What there is:** the case of `test_park_cordon` that says a four-block park's last gap waits for the park's people passes without that wait: its park is empty before the clock closes the gap (the review of #2855, which says it holds on `main` as on that branch). Another case holds the wait. The suite's own comment over `WHOLE_PARK_VIEW` says that the wider view is what makes this case hold the wait, so it is mended with the case.

**Proposed, not asked for:** either the case is renamed for what it holds, or it gets a park, a pace or a clock where somebody is still inside as the gap would close.

**Built when:** the case goes red with the wait taken out, or its name says what it does hold.
