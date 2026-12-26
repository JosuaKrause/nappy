use super::Answers;

#[test]
fn an_answer_for_a_step_goes_before_the_one_for_every_step() {
    let mut open = Answers::default();
    open.say("the gate", true);
    open.say_at(7, "the gate", false);
    assert!(open.of("the gate"));
    open.go_to(7);
    assert!(!open.of("the gate"));
    open.go_to(8);
    assert!(open.of("the gate"));
}

#[test]
fn the_order_and_the_number_of_questions_change_no_answer() {
    let mut far = Answers::default();
    far.say(1, 10.0);
    far.say(2, 20.0);
    assert_eq!([far.of(2), far.of(1), far.of(2)], [20.0, 10.0, 20.0]);
    assert_eq!(*far.asked(), [2, 1, 2]);
}

#[test]
#[should_panic(expected = "nobody set an answer to \"the park\" on step 3")]
fn a_question_nobody_foresaw_names_itself() {
    let far: Answers<&str, f64> = Answers::default();
    far.go_to(3);
    let _ = far.of("the park");
}

#[test]
fn a_later_answer_takes_the_place_of_an_earlier_one() {
    let mut far = Answers::default();
    far.say("home", 1);
    far.say("home", 2);
    far.otherwise(9);
    assert_eq!((far.of("home"), far.of("the park")), (2, 9));
}
