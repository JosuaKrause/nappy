//! Whole dawns, phase by phase, beside the old game's.
//!
//! What a dawn is given is read from the dawn recorder's files (`game/recordings/dawn/`). What the other parts would answer
//! our phases, the rules of the street, the ground of the rows, the judge of a place, is answered with what the old game's
//! answered its phases (`game/recordings/dawn-phases/ask.sh`, whose `--help` says how the tests are held to the large set),
//! looked up by the question and never by its order. A question the old game was not asked is a fault.
//!
//! **After each phase the plans it added and the places it gave away are the old game's.** Each phase has its own stream of
//! draws, which ends with it, so a draw more or fewer shows in what is asked next and in no later phase.
//!
//! **The dawn is cut after every piece and everything it is given is made anew for the next**, as whoever makes a day
//! behind a screen lends it: what each piece added is the start of what the old game added in that phase.

mod files;
mod stand_ins;

use super::{Dawn, Dawning, PHASES};
use crate::{Bags, Given, Made, RecipeRow, Standing, mast_sites_of, recipe_placement};
use base::Cell;
use facts::{CalmAreas, CityNow, EventPlan, HeldFor, WorldMap};
use files::{City, Day};
use ports::BuildsPlans;
use rows::DaySpec;
use stand_ins::{Answered, Asked, Holder, RecipeGround, RecipeRules};
use std::rc::Rc;

/// Everything of a plan two games may differ in, its row by all that is declared of it: a row itself also shows what was
/// already worked out from it.
fn words_of(plan: &EventPlan) -> String {
    let bits = |at: &base::Vec2| (at.x.to_bits(), at.y.to_bits());
    let way: Vec<_> = plan.walks().iter().map(bits).collect();
    format!(
        "{} at {:?} by {way:?} faces {:?} as {:?}, {}{}{}mast {:?}, row {}",
        plan.row_id(),
        bits(&plan.placed_at()),
        bits(&plan.faces()),
        plan.role(),
        if plan.is_a_fixed_part() {
            "fixed, "
        } else {
            ""
        },
        if plan.is_silent_from_dawn() {
            "silent, "
        } else {
            ""
        },
        if plan.is_placed() { "" } else { "owed, " },
        plan.mast_id(),
        base::hash::hash_text(&format!("{:?}", plan.row().redraft())),
    )
}

/// A scene's rows, each asked for on the tiles the old game was asked about: the first that stands elsewhere, or for
/// another reason does not, is what differs.
fn the_recipes(city: &City, day: &Day, asked: &Asked, given: &Given<'_>) -> Result<(), String> {
    let builds = crate::hand::Builder::default();
    let standing = given.standing.plans();
    for recipe in asked.recipes() {
        let row = city
            .rows
            .by_id(&recipe.row)
            .expect("a row of the catalogue");
        let recipe_row = RecipeRow {
            row: &row,
            day: day.day,
            at: given.city.tile_to_world(recipe.tile),
            seed: 1,
            already: &[],
            standing,
            ground: &RecipeGround::of(recipe),
            builds: &builds,
            book: &*asked.book(),
        };
        let found = recipe_placement(&recipe_row, given.city, &mut RecipeRules(recipe));
        let (answer, role) = match &found {
            Ok(plan) => ("stands".to_owned(), Some(plan.role())),
            Err(why) => (why.clone(), None),
        };
        if (&answer, role) != (&recipe.answer, recipe.role) {
            return Err(format!(
                "{}: {} on {:?}: {answer} as {role:?}, was {} as {:?}",
                day.at, recipe.row, recipe.tile, recipe.answer, recipe.role
            ));
        }
    }
    Ok(())
}

/// The line of the phases that stands the roadblocks, the one phase of more than one piece.
const ROADBLOCKS: usize = 5;

/// Lends `ask` what a recorded day's dawn is given, all of it made anew from copies of what was read, the city too.
fn lend<R>(city: &City, day: &Day, asked: &Rc<Asked>, ask: impl FnOnce(&Given<'_>) -> R) -> R {
    let (city, day) = (city.clone(), day.clone());
    let now = CityNow {
        map: &city.map,
        today: &day.today,
    };
    let spend = day.run.attempt_spend();
    let target = [Cell::ZERO];
    let sent_to = if day.besides == CalmAreas::NONE {
        &[][..]
    } else {
        &target[..]
    };
    let calm = CalmAreas::of(now, &day.run.settled_this_act(), day.day, sent_to);
    let (wall, seals) = day
        .standing()
        .into_iter()
        .partition(EventPlan::is_in_the_wall);
    let standing = Standing::of(seals, wall);
    let sites = mast_sites_of(&city.rows, now);
    let answered = Answered(Rc::clone(asked));
    let builds: Rc<dyn BuildsPlans> = Rc::new(answered.clone());
    ask(&Given {
        city: now,
        spec: &day.spec,
        seed: day.seed(),
        rows: &city.rows,
        walk: &day.walk,
        tutorial: day.tutorial.as_ref(),
        calm: &calm,
        spent_one_shots: spend.consumed_one_shots(),
        scars: spend.scars(),
        heat: day.run.resistance().progress(),
        doors: &day.doors,
        fires: Some(&day.fires),
        standing: &standing,
        mast_sites: &sites,
        sack_piles: &[],
        is_traced: true,
        makes_rules: &answered,
        makes_the_draw: &answered,
        makes_bags: &Bags,
        builds: &builds,
    })
}

/// A recorded day's dawn taken `pieces` on and left there.
fn left_midway(city: &City, day: &Day, lines: &str, pieces: usize) -> Dawning {
    let asked = Rc::new(Asked::read(city, day, lines));
    let mut dawning = lend(city, day, &asked, Dawning::begin);
    for _ in 0..pieces {
        asked.begin(dawning.at);
        dawning = going_on(lend(city, day, &asked, |given| dawning.go_on(given)));
    }
    dawning
}

fn going_on(dawn: Dawn) -> Dawning {
    match dawn {
        Dawn::GoingOn(dawning) => dawning,
        Dawn::Whole(_) => panic!("no more is to come"),
    }
}

/// Makes one day piece by piece and gives back the first thing that differs, else how many pieces its roadblocks took.
/// `left` is a dawn of another day to go on with, which the first piece of this one begins anew.
fn a_dawn(city: &City, day: &Day, lines: &str, left: Option<Dawning>) -> Result<usize, String> {
    let asked = Rc::new(Asked::read(city, day, lines));
    let mut dawning = left.unwrap_or_else(|| lend(city, day, &asked, Dawning::begin));
    let mut held: Vec<Holder> = lend(city, day, &asked, |given| holders(&Made::new(given)));
    let (mut line, mut placed, mut noted) = (0, 0, 0);
    let (mut pieces, mut of_the_roadblocks, mut stood) = (0, 0, 0);
    let mut told = asked.begin(line);
    let made = loop {
        of_the_roadblocks += usize::from(line == ROADBLOCKS);
        let dawn = lend(city, day, &asked, |given| dawning.go_on(given));
        pieces += 1;
        let (made, next) = match &dawn {
            Dawn::GoingOn(further) => (&further.made, further.at),
            Dawn::Whole(made) => (made, PHASES.len()),
        };
        let at = |what: String| Err(format!("{} {}, piece {pieces}: {what}", day.at, told.name));
        if let Some(fault) = asked.fault() {
            return at(fault);
        }
        let ours = &made.events().placements()[placed..];
        for (line, plan) in ours.iter().enumerate() {
            let was = told.added.get(line).map(words_of);
            if was.as_ref() != Some(&words_of(plan)) {
                return at(format!(
                    "plan {}:\n  {}\n  was {was:?}",
                    placed + line,
                    words_of(plan)
                ));
            }
        }
        if next != line {
            if ours.len() != told.added.len() {
                return at(format!("{} plans, was {}", ours.len(), told.added.len()));
            }
            placed += ours.len();
            for (place, holder) in &told.changed {
                held[*place] = *holder;
            }
            for (place, (here, was)) in holders(made).iter().zip(&held).enumerate() {
                if here != was {
                    return at(format!("place {place} is held by {here:?}, was {was:?}"));
                }
            }
            let notes: Vec<(String, String)> = made.notes()[noted..]
                .iter()
                .map(|note| (note.kind.to_owned(), note.text.clone()))
                .collect();
            noted = made.notes().len();
            if notes != told.notes {
                return at(format!("noted {notes:?}, was {:?}", told.notes));
            }
            if line == ROADBLOCKS {
                stood = told.added.len();
            }
            line = next;
            if line < PHASES.len() {
                told = asked.begin(line);
            }
        }
        match dawn {
            Dawn::GoingOn(further) => dawning = further,
            Dawn::Whole(made) => break made,
        }
    };
    // A piece for each phase, and one more for each roadblock.
    if pieces != PHASES.len() + stood || of_the_roadblocks != 1 + stood {
        return Err(format!(
            "{}: {pieces} pieces, {of_the_roadblocks} of them for {stood} roadblocks",
            day.at
        ));
    }
    if placed != day.placed() {
        return Err(format!(
            "{}: the recorder has {} plans",
            day.at,
            day.placed()
        ));
    }
    let first = day.plans.iter().zip(made.events().placements());
    for (line, (was, here)) in first.enumerate() {
        if words_of(was) != words_of(here) {
            return Err(format!("{}: the recorder has another plan {line}", day.at));
        }
    }
    asked.holds_the_draw(day, made.events().placements())?;
    lend(city, day, &asked, |given| {
        the_recipes(city, day, &asked, given)
    })?;
    Ok(stood)
}

fn holders(made: &Made) -> Vec<Holder> {
    let book = made.book();
    let ids = book.all().into_iter();
    ids.map(|id| {
        let place = book.get(id).expect("a place of the book");
        match book.held_by(id) {
            Some(plan) => Holder::Plan(plan.0),
            None if place.is_the_walls() => Holder::Wall,
            None if place.is_drawn() => Holder::Empty,
            None => Holder::Nobody,
        }
    })
    .collect()
}

/// The recorded days, among them the roadblocks of the later acts, the loudspeaker masts, the resistance's tasks done
/// and the lesson's walk walked again. Each is gone on with from the dawn of the day before it, left midway.
#[test]
fn each_piece_of_the_old_games_dawns_adds_what_it_added_there() {
    let mut of_a_seed: Option<City> = None;
    let mut before: Option<(City, Day, String)> = None;
    let (mut asked, mut faults) = (0, Vec::new());
    let (mut most_roadblocks, mut masts) = (0, 0);
    for (seed, day) in files::days() {
        let Some(lines) = files::answers(seed, day) else {
            continue;
        };
        if of_a_seed.as_ref().is_none_or(|city| city.seed != seed) {
            of_a_seed = Some(files::city(seed));
        }
        let city = of_a_seed.as_ref().expect("made above");
        let day = files::day(city, day);
        asked += 1;
        masts += day
            .plans
            .iter()
            .filter(|plan| !plan.mast_id().is_empty())
            .count();
        // Far enough that a day with roadblocks is left with some of them standing.
        let left = before
            .as_ref()
            .map(|(city, day, lines)| left_midway(city, day, lines, ROADBLOCKS + 2));
        match a_dawn(city, &day, &lines, left) {
            Ok(stood) => most_roadblocks = most_roadblocks.max(stood),
            Err(fault) => faults.push(fault),
        }
        before = Some((city.clone(), day, lines));
    }
    assert!(asked > 0, "no dawn was asked about");
    println!("{asked} dawns");
    let told = faults.iter().take(12).cloned().collect::<Vec<_>>();
    assert!(
        faults.is_empty(),
        "{} of {asked}:\n{}",
        faults.len(),
        told.join("\n")
    );
    assert!(most_roadblocks > 1, "no day took its roadblocks in pieces");
    assert!(masts > 0, "no day had a mast");
}

/// A day written by hand: the parts that are fixed come before anything drawn, and the same seed plans the same day.
#[test]
fn the_fixed_parts_stand_first_and_the_same_day_is_planned_the_same_twice() {
    let mut day = crate::hand::Day::new(6);
    day.sites = day.lend(|given| mast_sites_of(given.rows, given.city));
    day.used = vec![crate::hand::PARK];
    let plan = |day: &crate::hand::Day| {
        day.lend(|given| {
            let made = crate::plan_the_dawn(given);
            let plans = made.events().placements().iter();
            plans.map(words_of).collect::<Vec<_>>()
        })
    };
    let first = plan(&day);
    assert_eq!(first, plan(&day));
    let kinds: Vec<&str> = first
        .iter()
        .map(|words| words.split(' ').next().unwrap_or_default())
        .collect();
    let at = |id: &str| kinds.iter().position(|kind| *kind == id);
    let ambient = at("squirrels").expect("the parks' groups");
    let mast_row = day.rows.mast().expect("the masts' row");
    let mast = at(mast_row.id()).expect("the masts");
    assert_eq!(
        ambient.min(mast),
        ambient,
        "the ambient rows before the masts"
    );
    let last_mast = kinds.iter().rposition(|kind| *kind == "curfew_announce");
    let spoiler = first.iter().position(|words| words.contains("owed, "));
    assert!(last_mast.expect("announced") < spoiler.expect("something is owed"));
}

/// Makes `dawning` whole, everything lent anew for each piece, and gives the pieces it took.
fn to_whole(day: &crate::hand::Day, mut dawning: Dawning) -> (usize, Made) {
    let mut pieces = 0;
    loop {
        pieces += 1;
        match day.lend(|given| dawning.go_on(given)) {
            Dawn::GoingOn(further) => dawning = further,
            Dawn::Whole(made) => return (pieces, made),
        }
    }
}

fn words_of_all(made: &Made) -> Vec<String> {
    let plans = made.events().placements().iter();
    plans.map(words_of).collect()
}

/// A roadblock is a piece of its own, the phase goes on until none is left to stand, and what the next phase places
/// comes behind them all.
#[test]
fn each_roadblock_is_a_piece_and_they_all_stand_before_what_follows() {
    use crate::hand::{Day, city, roadblock_day, two_sections};
    let roadblocks = |made: &Made| {
        let plans = made.events().placements().iter();
        plans.filter(|plan| plan.row_id() == "roadblock").count()
    };
    let day: Day = roadblock_day(city(|_, _| {}), &two_sections());
    let mut dawning = day.lend(Dawning::begin);
    let mut standing = Vec::new();
    let made = loop {
        match day.lend(|given| dawning.go_on(given)) {
            Dawn::GoingOn(further) => {
                standing.push(roadblocks(&further.made));
                dawning = further;
            }
            Dawn::Whole(made) => break made,
        }
    };
    standing.push(roadblocks(&made));
    assert_eq!(standing.len(), PHASES.len() + 2, "{standing:?}");
    assert_eq!(standing[ROADBLOCKS - 1..ROADBLOCKS + 4], [0, 1, 2, 2, 2]);
    let ids: Vec<String> = made
        .events()
        .placements()
        .iter()
        .map(EventPlan::row_id)
        .collect();
    let last = ids.iter().rposition(|id| id == "roadblock");
    assert!(last.is_some_and(|last| last + 1 < ids.len()), "{ids:?}");
}

/// A piece lent another day than the dawn was begun with begins that day, whichever of the things that tell a day is
/// the other one, so that no day handed out is a mix of two.
#[test]
fn a_piece_lent_another_day_begins_that_day() {
    type Change = fn(&mut crate::hand::Day);
    let changes: [(&str, Change); 5] = [
        ("the day", |day| {
            day.spec = DaySpec::for_day(7, base::tuning::day_length(7));
        }),
        ("the seed", |day| day.seed += 1),
        ("the heat", |day| day.heat += 1),
        ("the day's records", |day| {
            day.today
                .hold_segment(crate::hand::her_street().key(), HeldFor::Seal);
        }),
        ("the bodies", |day| {
            let owner = facts::BodyOwner::Garbage(0);
            day.today.obstruct_tiles(owner, &[Cell::new(1, 1)], false);
        }),
    ];
    for (what, change) in changes {
        let mut day = crate::hand::Day::new(6);
        let mut dawning = day.lend(Dawning::begin);
        for _ in 0..3 {
            dawning = going_on(day.lend(|given| dawning.go_on(given)));
        }
        change(&mut day);
        let (pieces, made) = to_whole(&day, dawning);
        assert_eq!(pieces, PHASES.len(), "{what}: begun anew");
        let alone = day.lend(crate::plan_the_dawn);
        assert_eq!(words_of_all(&made), words_of_all(&alone), "{what}");
    }
}

/// A day with no roadblock takes a piece for each phase.
#[test]
fn a_day_with_no_roadblock_takes_a_piece_a_phase() {
    let day = crate::hand::Day::new(6);
    let dawning = day.lend(Dawning::begin);
    assert_eq!(to_whole(&day, dawning).0, PHASES.len());
}

/// The calm area kept clean is decided before the first rules of the street are asked, so each of them leaves it alone.
#[test]
fn every_set_of_the_days_rules_leaves_the_park_kept_clean_alone() {
    let mut day = crate::hand::Day::new(13);
    day.used = vec![
        crate::hand::PARK,
        crate::hand::OTHER_PARK,
        crate::hand::THIRD_PARK,
    ];
    day.lend(|given| {
        crate::plan_the_dawn(given);
    });
    let heard = day.makes.heard.borrow();
    assert!(!heard.left_alone.is_empty());
    assert!(
        heard.left_alone.iter().all(|ground| ground.len() == 1),
        "{:?}",
        heard.left_alone
    );
}

/// Each phase's work is in the planned day, asked of a day that has that work to do.
#[test]
fn a_planned_dawn_holds_what_each_phase_had_to_do_that_day() {
    use crate::hand::{Day, PARK, ids, lesson_walk, location, tiles_of};
    let planned = |day: &Day| day.lend(crate::plan_the_dawn);

    let mut late = Day::new(13);
    late.is_traced = true;
    late.used = vec![PARK];
    let at = |x| base::Cell::new(x, 16);
    late.scars = vec![facts::Scar {
        id: "busker".to_owned(),
        position: late.middle_of(at(40)),
        since_day: 2,
    }];
    let mut wall = late.plan("busker", late.middle_of(at(80)));
    wall.stand_in_the_wall();
    late.standing = vec![wall];
    late.book([location(
        None,
        facts::LocationKind::Junction,
        rows::PlacementView::OffTheRoute,
        base::CellRect::at(at(80), base::Cell::new(1, 1)),
    )]);
    let made = planned(&late);
    assert_eq!(
        tiles_of(&late, &made, "busker").first(),
        Some(&at(40)),
        "the scar"
    );
    let wall_holds = made.book().all().into_iter();
    let wall_holds = wall_holds.filter(|id| {
        made.book()
            .get(*id)
            .is_some_and(facts::Location::is_the_walls)
    });
    assert_eq!(wall_holds.count(), 1);
    assert!(
        made.events().placements().iter().any(|plan| {
            late.map.lot_holding(plan.placed_at()) == PARK
                && plan.row().ambient_source() == rows::event_def::AmbientSource::None
        }),
        "the used park is spoiled"
    );
    let notes: Vec<&str> = made.notes().iter().map(|note| note.text.as_str()).collect();
    assert!(
        notes
            .iter()
            .any(|text| text.contains("roadblock placed beside"))
    );
    assert!(
        notes
            .iter()
            .any(|text| text.contains("route tiles have no roadblock"))
    );
    let owed = |number: i64| {
        let day = Day::new(number);
        let made = planned(&day);
        let found = ids(&made);
        let (_, _, _, draw) = made.into_parts();
        assert!(
            draw.undrawn_within(base::Vec2::ZERO, f64::INFINITY)
                .is_empty()
        );
        found
    };
    let moments = rows::placement_density::moments_on(13);
    let open = made.events().placements().iter();
    assert!(open.filter(|plan| !plan.is_placed()).count() as i64 >= moments);

    let day = Day::new(1);
    let has_one_shot = (1..=14).any(|number| {
        let day = Day::new(number);
        let made = planned(&day);
        made.notes()
            .iter()
            .any(|note| note.text.starts_with("one-shot "))
    });
    assert!(has_one_shot);
    let mut lesson = day;
    lesson.tutorial = Some(lesson_walk(&lesson.map, PARK, None));
    assert!(
        planned(&lesson)
            .notes()
            .iter()
            .any(|note| note.text.starts_with("day 1's tutorial"))
    );
    assert!(
        !owed(10).contains(&"night_raid".to_owned()),
        "no place for it here"
    );
    let mut raided = Day::new(10);
    raided.offer([at(40)]);
    raided.book([location(
        None,
        facts::LocationKind::Junction,
        rows::PlacementView::OnTheRoute,
        base::CellRect::at(at(40), base::Cell::new(1, 1)),
    )]);
    assert!(
        ids(&planned(&raided)).contains(&"night_raid".to_owned()),
        "the day's own row"
    );
    for seed in 0..40 {
        let mut taught = Day::new(base::tuning::RUN_TAUGHT_DAY);
        taught.seed = seed;
        assert!(planned(&taught).events().has_a_pursuit(), "seed {seed}");
    }
}

/// The units are judged among all that dawn placed, the things in a park she used and the moments too: the draw is
/// made after them.
#[test]
fn the_draw_is_judged_among_everything_the_dawn_placed() {
    let mut day = crate::hand::Day::new(5);
    day.used = vec![crate::hand::PARK];
    let placed = day.lend(|given| crate::plan_the_dawn(given).events().placements().len());
    let heard = day.makes.heard.borrow();
    let (_, among) = heard.drawn.clone().expect("the draw was made");
    assert_eq!(among, placed);
}

/// A mast gives way to what a scar left where it would stand: the scars stand before the masts.
#[test]
fn a_mast_gives_way_to_a_scar() {
    let mut day = crate::hand::Day::new(5);
    let at = day.middle_of(base::Cell::new(40, 16));
    day.sites = vec![facts::MastSite {
        id: "mast_0".to_owned(),
        foot: at,
    }];
    let masts = |day: &crate::hand::Day| {
        day.lend(|given| {
            let made = crate::plan_the_dawn(given);
            let plans = made.events().placements().iter();
            plans.filter(|plan| plan.mast_id() == "mast_0").count()
        })
    };
    assert_eq!(masts(&day), 1);
    day.scars = vec![facts::Scar {
        id: "delivery_van".to_owned(),
        position: at,
        since_day: 2,
    }];
    assert_eq!(masts(&day), 0);
}

/// The region wall's bodies hold their places before the roadblocks take theirs.
#[test]
fn no_roadblock_takes_a_section_the_wall_holds() {
    let mut day = crate::hand::Day::new(13);
    let street = crate::hand::segment((1, 1), true);
    day.walk = crate::hand::walk_along(&day.map, &day.today, &[street], base::Vec2::ZERO);
    let ground = street.tile_rect();
    let tiles = base::CellRect::at(ground.position, base::Cell::new(3, ground.size.y));
    day.book([crate::hand::location(
        Some(street),
        facts::LocationKind::Section,
        rows::PlacementView::RouteAdjacent,
        tiles,
    )]);
    day.offer(day.map.rect_tiles(tiles));
    let roadblocks = |day: &crate::hand::Day| {
        day.lend(crate::plan_the_dawn)
            .events()
            .placements()
            .iter()
            .filter(|plan| plan.row_id() == "roadblock")
            .count()
    };
    assert_eq!(roadblocks(&day), 1);
    let mut wall = day.plan("busker", day.middle_of(tiles.position));
    wall.stand_in_the_wall();
    day.standing = vec![wall];
    assert_eq!(roadblocks(&day), 0);
}
