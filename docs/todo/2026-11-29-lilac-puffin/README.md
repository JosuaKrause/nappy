priority: later

# lilac-puffin — The director filters the day's raw plan list itself · filed 2026-11-29

**Found** by the review of #1850 (tall-raven, the convoy's siting): `EventDirector` holds the walk's plan list (`_plans`) and asks it which plans are placed and not yet spent with its own loop (`_placed_and_unspent()`), as `_clear_of_the_plans()` and `clear_to_go_on()` did before that pull request. **designing-classes** says an event is asked through one interface and callers never filter the raw list of the day's event plans themselves, since the interface is there to carry that question (inbox #1173 in gray-dolphin).

**Proposed, not asked for:** the question "which of the day's plans are placed and live" is asked of an object that holds the walk's plans (the walk's own store the director is handed, which a unit's draw adds to as she walks), and the director asks that object, as it already asks `NearbyPlans` for the few near a route. The plainer alternative is the loop left where it is, which is the state the director has been in; the band `later` is the filer's proposal, not the player's.

**Items.** `ask-the-day-for-its-live-plans.md`.
