use super::*;
use crate::Event;
use crate::that_chase::testing::*;
use crate::the_event::testing::does;
use ports::{EventWord, LiveEvent};
use rows::{FieldSpec, LethalSpec, LookSpec, NoticeSpec, PursuitSpec};
use std::rc::Rc;

/// A barrier with a guard on each side, one of whom warns for a second within 150 px and then comes.
fn roadblock() -> Rc<EventDef> {
    row_of(|d| {
        d.look = LookSpec::of(rows::event_def::Look::Roadblock).guarded_on(&[-1, 1]);
        d.body = rows::BodySpec::solid(base::GroundShape::point(40.0));
        d.notice = Some(NoticeSpec::at(150.0));
        d.pursuit = Some(
            PursuitSpec::at(120.0)
                .standing()
                .warning_for(1.0)
                .leaving_its_body(),
        );
        d.lethal = LethalSpec::within(20.0);
        d.field = FieldSpec::of(0.0, 40.0, 150.0);
    })
}
fn posts(event: &Event) -> PostsSeen {
    event.seen().posts.clone().expect("its posts")
}

#[test]
fn the_guard_on_her_side_sets_off_from_his_post_and_goes_back_to_it() {
    for (her, side) in [(120.0, 1), (-120.0, -1)] {
        let mut street = Street::new();
        street.put_her(down(her));
        let mut event = made(&mut street, &roadblock());
        assert_eq!(
            (posts(&event).chaser_side, posts(&event).posted),
            (0, vec![-1, 1])
        );
        let solid = event.now().solid_box;
        street.step(&mut event, STEP);
        let post = here() + event_boxes::guard_post_offset(false, i64::from(side));
        assert_eq!((event.now().place, event.seen().place_before), (post, post));
        assert_eq!(
            (posts(&event).chaser_side, posts(&event).posted),
            (side, vec![-side])
        );
        assert_eq!(
            (event.now().body_place, event.now().solid_box),
            (here(), solid)
        );
        assert_eq!(event.now().facing, post.direction_to(street.her.place));
        street.put_her(down(her * 1.3));
        street.step(&mut event, STEP);
        assert!(event.now().is.waiting);
        assert_eq!(
            (event.now().place, event.now().body_place),
            (here(), here())
        );
        assert_eq!(
            event.seen().place_before,
            here(),
            "and does not slide there"
        );
        assert_eq!(
            (posts(&event).chaser_side, posts(&event).posted.len()),
            (0, 2)
        );
        assert_eq!(event.save().state_of("EventBarrierPost"), None);
    }
}

#[test]
fn his_partner_goes_with_him_and_keeps_off_the_barrier_while_he_is_on_his_way() {
    let mut street = Street::new();
    let mut post = BarrierPost::default();
    let mut core = ports::FakeCore::of(&roadblock(), here());
    core.axis = Vec2::RIGHT;
    let her = ports::HerNow::standing(down(120.0), Vec2::DOWN);
    let mut says = |post: &mut BarrierPost, core: &mut ports::FakeCore, what: Begin| {
        street.around(|around| post.begin(&what, core, Some(&her), &mut around.on))
    };
    assert!(says(&mut post, &mut core, Begin::TheGuardsChase));
    assert!(post.far.seen().is_none() && !post.is_spent(&core));
    core.phase = EventPhase::Leaving;
    assert!(post.is_spent(&core));
    assert!(says(&mut post, &mut core, Begin::TheFarGuardGoes));
    let far = post.far.seen().expect("he walks");
    assert_eq!(
        far.place,
        here() + event_boxes::guard_post_offset(false, -1)
    );
    assert_eq!(far.heading, Vec2::UP, "away from her");
    assert!(post.keeps_off.size.x >= 2 && post.keeps_off.size.y >= 2);
    assert_eq!(post.sides_still_posted(&roadblock()).count(), 0);
    assert!(says(&mut post, &mut core, Begin::StandingAsTheBarrier));
    assert_eq!(core.phase, EventPhase::BarrierAlone);
    assert_eq!((core.place, core.body_at), (here(), Some(here())));
    assert!(!post.keeps_off.has_area() && post.is_spent(&core));
    assert!(!says(&mut post, &mut core, Begin::TheChat));
}

#[test]
fn a_barrier_whose_guard_was_spent_comes_back_with_nobody_at_it() {
    let mut street = Street::new();
    street.put_her(down(120.0));
    let mut event = made(&mut street, &roadblock());
    street.step(&mut event, 1.5);
    street.tell(&mut event, &EventWord::GiveUpTheChase);
    let state = event.save();
    let state = state
        .state_of("EventBarrierPost")
        .expect("he is on his way");
    assert_eq!(number(state, "side"), Some(1.0));
    let mut back = brought_back(&mut street, &event, &asked(&roadblock()));
    street.step(&mut back, 2.0);
    assert_eq!(back.now().phase, EventPhase::BarrierAlone);
    assert_eq!((back.now().place, posts(&back).chaser_side), (here(), 1));
    assert!(posts(&back).posted.is_empty() && posts(&back).far_guard.is_none());
    assert!(back.now().solid_box.is_some(), "the street stays shut");
}

#[test]
fn his_raised_hand_has_to_stand_whole_in_her_view_at_the_post_on_her_side() {
    let feet = here() + event_boxes::guard_post_offset(false, 1);
    let hand = event_boxes::raised_hand_rect(feet);
    // Her picture ends right below his feet or right above them; the barrier's middle is in it both times, and the other
    // guard's hand as well.
    for (ends, warns) in [(feet.y() + 1.0, true), (feet.y() - 1.0, false)] {
        let mut street = Street::new();
        street.put_her(down(120.0));
        let top = Vec2::new(here().x() - 200.0, ends - 300.0);
        street.view.picture = base::Rect::at(top, Vec2::new(400.0, 300.0));
        assert_eq!(street.view.picture.encloses(hand), warns);
        let mut event = made(&mut street, &roadblock());
        street.step(&mut event, 0.2);
        assert_eq!(event.now().is.telegraphing, warns, "{ends}");
    }
}

#[test]
fn a_barrier_that_is_moved_is_drawn_and_solid_where_it_was_moved_to() {
    let mut street = Street::new();
    street.put_her(down(700.0));
    let mut event = made(&mut street, &roadblock());
    let to = here() + Vec2::new(0.0, 96.0);
    street.tell(&mut event, &EventWord::MoveTo(to));
    let seen = event.seen();
    assert_eq!(
        (seen.body_place, seen.place, seen.place_before),
        (to, to, to)
    );
    assert_eq!(event.now().body_place, to);
    let solid = event.now().solid_box.expect("it is solid");
    assert_eq!(solid.position + solid.size * 0.5, to);
    // His post goes with it.
    street.put_her(to + Vec2::new(0.0, 120.0));
    street.step(&mut event, STEP);
    let post = to + event_boxes::guard_post_offset(false, 1);
    assert_eq!((event.now().place, event.seen().body_place), (post, to));
}

/// The posts on a stand-in core at `here()`, and what a word begins on it with her at `her`.
fn begun(
    street: &mut Street,
    post: &mut BarrierPost,
    core: &mut ports::FakeCore,
    her: Vec2,
    what: Begin,
) {
    let her = ports::HerNow::standing(her, Vec2::DOWN);
    assert!(street.around(|around| post.begin(&what, core, Some(&her), &mut around.on)));
}

#[test]
fn he_turns_to_her_as_he_sets_off_and_leaves_the_far_post_to_his_partner() {
    for (away, far_side) in [(120.0, -1), (-120.0, 1)] {
        let mut street = Street::new();
        let mut post = BarrierPost::default();
        let mut core = ports::FakeCore::of(&roadblock(), here());
        core.axis = Vec2::RIGHT;
        core.heading = Vec2::RIGHT;
        let her = down(away);
        street.put_her(her);
        begun(
            &mut street,
            &mut post,
            &mut core,
            her,
            Begin::TheGuardsChase,
        );
        assert_eq!(core.heading, core.place.direction_to(her));
        assert_eq!(core.body_at, Some(here()));
        begun(
            &mut street,
            &mut post,
            &mut core,
            her,
            Begin::TheFarGuardGoes,
        );
        let post_of_the_far = here() + event_boxes::guard_post_offset(false, far_side);
        let far = post.far.seen().expect("he walks");
        assert_eq!(far.place, post_of_the_far);
        // He walks beside the event, in his own turn of it, and is shown there.
        street.around(|around| post.go_on_beside_it(&mut core, around, 1.0));
        let walked = post.far.seen().expect("she sees him still");
        assert!(walked.place.distance_to(far.place) > 100.0);
        let mut street = Street::new();
        let event = made(&mut street, &roadblock());
        let mut now = event.now().clone();
        let mut seen = event.seen().clone();
        post.shows(&mut now, &mut seen);
        let posts = seen.posts.expect("its posts");
        assert_eq!(posts.far_guard, Some(walked));
        assert!(posts.posted.is_empty());
    }
}

#[test]
fn back_at_the_barrier_its_body_goes_where_he_goes_again() {
    let mut street = Street::new();
    let mut post = BarrierPost::default();
    let mut core = ports::FakeCore::of(&roadblock(), here());
    core.axis = Vec2::RIGHT;
    begun(
        &mut street,
        &mut post,
        &mut core,
        down(120.0),
        Begin::TheGuardsChase,
    );
    begun(
        &mut street,
        &mut post,
        &mut core,
        down(400.0),
        Begin::BackAtTheBarrier,
    );
    assert_eq!((core.place, core.body_at), (here(), None));
}

#[test]
fn a_spent_barrier_brought_back_stands_where_it_is_put_and_walks_nowhere() {
    let mut street = Street::new();
    let mut post = BarrierPost::default();
    let mut core = ports::FakeCore::of(&roadblock(), here());
    core.can_begin = true;
    let state = record([("spent", Json::Bool(true)), ("side", Json::Number(-1.0))]);
    street.around(|around| post.restore(&state, &mut core, &mut around.on));
    assert_eq!(core.begun, [Begin::NoLongerLeaving]);
    assert_eq!(
        (core.phase, core.body_at),
        (EventPhase::BarrierAlone, Some(here()))
    );
    assert_eq!(post.chaser_side, -1);
}

/// The barrier across a street that runs across the picture stands up the screen, and its posts left and right of it.
#[test]
fn on_a_barrier_that_runs_up_the_screen_the_guard_on_her_side_is_left_or_right() {
    for (away, side) in [(120.0, 1), (-120.0, -1)] {
        let mut street = Street::new();
        let mut post = BarrierPost::default();
        let mut core = ports::FakeCore::of(&roadblock(), here());
        core.axis = Vec2::DOWN;
        let her = here() + Vec2::new(away, 0.0);
        begun(
            &mut street,
            &mut post,
            &mut core,
            her,
            Begin::TheGuardsChase,
        );
        let stands = here() + event_boxes::guard_post_offset(true, side);
        assert_eq!((post.chaser_side, core.place), (side, stands));
        assert!((core.place.x() - here().x()) * away > 0.0);
    }
}

#[test]
fn left_as_the_barrier_alone_it_does_not_slide_back_from_where_its_guard_ended() {
    let mut street = Street::new();
    street.put_her(down(120.0));
    let mut turns = 0;
    let the_rest = does(move |core, around| {
        turns += 1;
        match turns {
            1 => {
                core.begin(Begin::TheGuardsChase, &mut around.on);
            }
            // He has walked well away.
            2 => core.arrive_at(down(300.0)),
            3 => {
                core.begin(Begin::StandingAsTheBarrier, &mut around.on);
            }
            _ => {}
        }
    });
    let post: Box<dyn Ability> = Box::new(BarrierPost::default());
    let mut event = street.with(&roadblock(), vec![post, the_rest]);
    street.step(&mut event, STEP);
    street.step(&mut event, STEP);
    assert_eq!(event.now().place, down(300.0));
    street.step(&mut event, STEP);
    assert_eq!(
        (event.now().place, event.seen().place_before),
        (here(), here())
    );
}
