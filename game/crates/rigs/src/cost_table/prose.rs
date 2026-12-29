//! What `docs/COSTS.md` says above its tables: where each figure comes from, and the constants it was reckoned with.

use base::{tuning, words};
use rows::event_rules::WALL_WORTH_OF_COST;

use super::{DISTANCE_ASLEEP, DISTANCE_AWAKE, GEOMETRY, PASS_ASLEEP, PASS_AWAKE};

/// The text above the first table, `asleep` being the share of a source's cost that reaches a sleeping baby.
pub(super) fn header(asleep: f64) -> String {
    let constants = [
        format!(
            "- `tuning::EXCITEMENT_DECAY_WALKING` = {} points/s",
            words::fixed(tuning::EXCITEMENT_DECAY_WALKING, 1)
        ),
        format!(
            "- the baby's sensitivity while asleep (`her`, `Baby`) = {}",
            words::fixed(asleep, 2)
        ),
        format!(
            "- `tuning::WALK_SPEED` = {} px/s",
            words::fixed(tuning::WALK_SPEED, 1)
        ),
        format!(
            "- `event_rules::WALL_WORTH_OF_COST` = {} points",
            words::fixed(WALL_WORTH_OF_COST, 1)
        ),
    ];
    let paragraphs = [
        "# What an event costs".to_owned(),
        "Computed from the real catalogue (`EventCatalogue::all()`, catalogue order) and the real constants below — \
         never a second copy of the falloff or the decay. Regenerate with `tools/cost-table.sh`; `tools/cost-table.sh \
         --check` compares this file against a fresh run and names every row and column that moved, old → new, \
         without writing anything."
            .to_owned(),
        "Every figure is on quiet sidewalk (ground multiplier 1.0) with nothing built between her and the row; other \
         grounds are not in this version, and nor is a building between them, which silences a row entirely once the \
         line from it to her passes the middle of a wall one tile thick or a tile deep into a thicker building \
         (`WorldMap::wall_between()`). The constants each figure below was computed under, one line each so a change \
         to any of them shows here as this line moving:"
            .to_owned(),
        constants.join("\n"),
        format!(
            "**`{GEOMETRY}`** is what a row's own data says, unconditionally: `role` is `event_rules::role_for()` \
             at day 0 (a row's cold shape, before any resistance heat); `core_intensity`/`core_radius` are a dash \
             where a row has no core; `pulse_trough` is `intensity * 0.25`, the low point of the pulse envelope a \
             live event's noise goes through, and a dash where a row does not pulse; `speed` is a pursuer's \
             `PursuitSpec::speed()` (almost always faster than its own cold route speed, which is usually 0), a \
             moving row's own route speed (`RouteSpec::speed()`), and a dash for anything that does not move; \
             `walk_through_cost()` is the field integrated along a straight line through the centre, less the \
             walking decay over the same crossing."
        ),
        format!(
            "**`{DISTANCE_AWAKE}`/`{DISTANCE_ASLEEP}`** are the net points a second while she walks and stays a \
             fixed distance from a row's centre: the field (`EventDef::emission_at()`, the pricing a live event \
             charges by) averaged over the row's own pulse, times the sleeping sensitivity where the baby is \
             asleep, less the walking decay. A pure query on the row's own data — no live event, no notice or \
             chase state — so every included row gets a real number here, pursuers and the two detainers \
             (`chatting_mother`, `checkpoint_hut`) included, the same way `walk_through_cost()` already prices \
             them: a detainer's real cost is `tuning::CHAT_EXCITEMENT` over the hold rather than this field, so its \
             figures here are notional, exactly as `docs/EVENTS.md` already says of its own column."
        ),
        format!(
            "**`{PASS_AWAKE}`/`{PASS_ASLEEP}`** are the net points from one real pass at `tuning::WALK_SPEED` — \
             she and a live event of the row going different directions, the row moving exactly as the game moves \
             it (pacing, mobile, or held still), averaged over 8 samples of its own pulse phase except where the \
             two paragraphs below say otherwise. `rigs::cost_table` (`game/crates/rigs/src/cost_table/pass.rs`) is \
             the simulation. Dashed for a row that pursues or waits (`EventDef::pursues()` or \
             `EventDef::waits_for_her()`: alley_mouse, pigeon_flock, squirrels, charging_dog, door_guard, \
             alley_robbery, robber_giving_chase, van_guard_giving_chase, policeman_giving_chase, \
             guardsman_giving_chase) — its notice and chase state is driven by where the player is, which the rig \
             never tells it, so there is no pass to measure, the same reason `docs/EVENTS.md`'s own run-through \
             column is empty for such a row. The 0px column is dashed for a row with a solid, still body \
             (`obstructs_within() > 0.0`) — she cannot walk the same line as a thing she cannot walk through."
        ),
        "**The `far sidewalk` column of the pass is what the same walk costs from the middle of the sidewalk across \
         the street**, a street running across the screen, as the other columns are measured: the offset is the \
         lattice's own, from the middle of her sidewalk to the middle of the far one \
         (`StreetSection::sidewalk_middle_px()`), never a number written here. It is what a pass on the far side \
         costs beside what the near columns say, so a change that makes a noise reach across a street, or stop \
         short of it, shows in this column alone."
            .to_owned(),
        "**A row that comes at her is met the moment it is created, its telegraph already spent.** A \
         `TowardPlayer` row (`loose_dog`, `schoolchildren`, `street_chase`, `cyclist`) is not on a tile: it is \
         created just off screen down her own line, after its screen-edge warning when it telegraphs (the \
         cyclist) and at once when it does not (the loose dog, the schoolchildren and the street chase, which the \
         director sends down her line), coming at her at its own intensity. So its pass is simulated from that \
         creation, at the closest it can be made on any heading (`offscreen::min_boundary()`, the view's half \
         height, so the figure does not depend on which way a walk was going), moving as it moves. Such a row is \
         measured once rather than averaged over 8 pulse phases: it is created at the age that has it reach her, \
         walking into it from where it is created closest, at the loud of its beat \
         (`EventDef::age_when_warned()`), so how far through the beat it is when it reaches her is fixed, not a \
         phase she happens to arrive on."
            .to_owned(),
        "**Every other row is walked up to, and its telegraph is long over by then** — a `Map` placement was made \
         at dawn — so those passes start after the telegraph and nothing above changes what they say. The dog \
         walker the director sends ahead of her down her line is priced the same: it is created past its telegraph \
         at a point of its beat drawn on the director's stream (`EventDef::age_at_a_point_of_its_beat()`), so the \
         point that reaches her is as free as for one she walks up to, wherever it is created."
            .to_owned(),
        "Deterministic: fixed row order, fixed decimals (one), a fixed pulse sampling, a heading-free siting, no \
         clock and no seed anywhere in the arithmetic — two runs on the same tree write the same bytes."
            .to_owned(),
    ];
    paragraphs.join("\n\n") + "\n"
}
