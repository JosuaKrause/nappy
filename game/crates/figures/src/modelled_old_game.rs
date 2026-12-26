//! `ports::ModelledFigure` held to the old game, every figure, pose and way, to the bit: what
//! `game/recordings/figures/modelled.gd` wrote down. It stands here beside the other recordings of the figures, whose
//! reader it uses. `OLD_GAME_ANSWERS` names another folder of answers, the large set.

use crate::old_game::Reader;
use base::{Json, Vec2};
use ports::{FigurePose, Legs, LooksTo, ModelledFigure, StandsNow, StandsOn, ground_seen};
use rows::PictureSizes;
use std::path::PathBuf;

/// The figures and the poses, in the order of the old enum and of the recording.
const FIGURES: [ModelledFigure; 8] = [
    ModelledFigure::Policeman,
    ModelledFigure::Robber,
    ModelledFigure::Guard,
    ModelledFigure::Shouter,
    ModelledFigure::DogWalker,
    ModelledFigure::WalkedDog,
    ModelledFigure::LooseDog,
    ModelledFigure::ChargingDog,
];
const POSES: [FigurePose; 15] = [
    FigurePose::Standing,
    FigurePose::Alert,
    FigurePose::Lunging,
    FigurePose::Walking,
    FigurePose::Running,
    FigurePose::Holding,
    FigurePose::Creeping,
    FigurePose::Fleeing,
    FigurePose::Jogging,
    FigurePose::Sitting,
    FigurePose::Rising,
    FigurePose::WalkingBarking,
    FigurePose::RunningBarking,
    FigurePose::AlertBarking,
    FigurePose::Ranting,
];

/// The table of the pictures' sizes the game loads.
fn sizes() -> PictureSizes {
    let file = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../rows/data/picture_sizes.json");
    let text = std::fs::read_to_string(file).expect("the sizes");
    PictureSizes::read(&Json::parse(&text).expect("JSON")).expect("a whole table")
}

/// A picture's name as the recording writes it, without the folder all of them are in.
fn short(name: &str) -> String {
    name.trim_start_matches("illustrated/").to_owned()
}

fn bits(at: Vec2) -> [u32; 2] {
    [at.x, at.y].map(f32::to_bits)
}

#[test]
fn the_old_games_modelled_figures_are_the_same() {
    let sizes = sizes();
    let mut read = Reader::of("modelled.bin");
    for way in 0..8 {
        assert_eq!(ground_seen(way).to_bits(), read.number().to_bits(), "{way}");
    }
    let (mut poses, mut stands, mut turns, mut differing) = (0_u32, 0_u32, 0_u32, Vec::new());
    let mut legs = Legs::default();
    while read.has_more() {
        match read.byte() {
            1 => {
                poses += 1;
                let figure = FIGURES[usize::from(read.byte())];
                let pose = POSES[usize::from(read.byte())];
                let way = read.byte();
                let covered = read.number();
                let asked = format!("{figure:?} {pose:?} {way} at {covered}");
                let mut same = |what: &str, ours: String, theirs: String| {
                    if ours != theirs {
                        differing.push(format!("{asked}: {what} {ours} for {theirs}"));
                    }
                };
                let ours = figure.picture(pose, way, covered, None);
                same("picture", short(&ours), read.text());
                let mirrored = figure.is_mirrored(pose, way);
                same(
                    "mirrored",
                    mirrored.to_string(),
                    (read.byte() == 1).to_string(),
                );
                let frame = i64::from(figure.frame(pose, covered));
                same("frame", frame.to_string(), read.small().to_string());
                let passing = figure.is_passing(pose, covered);
                same(
                    "passing",
                    passing.to_string(),
                    (read.byte() == 1).to_string(),
                );
                let between = figure.steps_between_two(pose);
                same(
                    "between",
                    between.to_string(),
                    (read.byte() == 1).to_string(),
                );
                let cycle = figure.ground_of_a_cycle(pose, way).to_bits();
                same(
                    "cycle",
                    cycle.to_string(),
                    read.number().to_bits().to_string(),
                );
                let into = figure.into_a_cycle(pose, way, covered).to_bits();
                same(
                    "into",
                    into.to_string(),
                    read.number().to_bits().to_string(),
                );
                let foot = bits(figure.foot());
                same(
                    "foot",
                    format!("{foot:?}"),
                    format!("{:?}", bits(read.place())),
                );
                let off = figure.off_his_ground(pose, way, covered);
                let theirs = read.place();
                same(
                    "off",
                    format!("{:?}", bits(off)),
                    format!("{:?}", bits(theirs)),
                );
                let (shadow, corner) = figure.shadow(pose, way, covered);
                same("shadow", short(&shadow), read.text());
                let theirs = read.place();
                same(
                    "corner",
                    format!("{:?}", bits(corner)),
                    format!("{:?}", bits(theirs)),
                );
                let filled = figure.filled(pose, way, covered, &sizes);
                same(
                    "filled",
                    format!("{filled:?}"),
                    format!("{:?}", read.rect()),
                );
                let shadow = figure.shadow_filled(pose, way, covered, &sizes);
                same(
                    "shadow filled",
                    format!("{shadow:?}"),
                    format!("{:?}", read.rect()),
                );
            }
            2 => {
                stands += 1;
                let figure = FIGURES[usize::from(read.byte())];
                let way = read.byte();
                let weight =
                    [StandsOn::Both, StandsOn::Left, StandsOn::Right][usize::from(read.byte())];
                let breathes_out = read.byte() == 1;
                let looks =
                    [LooksTo::Ahead, LooksTo::Left, LooksTo::Right][usize::from(read.byte())];
                let now = StandsNow {
                    breathes_out,
                    weight,
                    looks,
                    has_its_eyes_shut: read.byte() == 1,
                };
                let ours = figure.picture(FigurePose::Standing, way, 5.0, Some(now));
                let theirs = read.text();
                if short(&ours) != theirs {
                    differing.push(format!("{figure:?} {way} {now:?}: {ours} for {theirs}"));
                }
            }
            3 => {
                turns += 1;
                let way = read.byte();
                let covered = read.number();
                let ours = legs.ground(covered, way);
                let theirs = read.number();
                if ours.to_bits() != theirs.to_bits() {
                    differing.push(format!("legs {way} {covered}: {ours} for {theirs}"));
                }
            }
            other => panic!("a record of the kind {other}"),
        }
    }
    let first: Vec<_> = differing.iter().take(8).collect();
    assert!(
        differing.is_empty(),
        "{} differ, of {poses} poses, {stands} stands and {turns} turns: {first:#?}",
        differing.len()
    );
    assert!(
        poses > 150 && stands > 100 && turns >= 60,
        "{poses} {stands} {turns}"
    );
}
