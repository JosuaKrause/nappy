//! A man who comes after her on foot, in the pose for what he does, and whoever he holds. Replaces
//! `src/events/simulation/views/pursuer_look.gd` and what `held_passer_by_look.gd` draws. Which pose shows is the
//! tables' rule, handed in by the root; where the held one has got to is [`ports::Carried::held_at`].

use crate::common::{Stage, picture_of};
use base::{Color, Vec2};
use paint::{DrawList, Look, Pictures};
use ports::{EventIs, EventSeen, FigurePose, ModelledFigure};
use rows::{event_def::Look as Picture, event_pictures};

/// The pose a man is drawn in, from what his event is and what is seen of him.
pub type PoseOf = fn(&EventIs, &EventSeen) -> FigurePose;

/// The model a row's man is drawn from.
fn figure_of(look: Picture) -> ModelledFigure {
    match look {
        Picture::Robber | Picture::RobberGivingChase => ModelledFigure::Robber,
        Picture::PolicemanGivingChase => ModelledFigure::Policeman,
        _ => ModelledFigure::Guard,
    }
}

/// See the module.
#[derive(Clone, Copy, Debug)]
pub struct PursuerLook {
    pose_of: PoseOf,
}

impl PursuerLook {
    pub fn new(pose_of: PoseOf) -> Self {
        Self { pose_of }
    }
}

impl Look<EventSeen> for PursuerLook {
    fn draw(&self, seen: &EventSeen, between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some(mut stage) = Stage::new(seen, between, pictures, list) else {
            return;
        };
        let figure = figure_of(stage.look());
        let pose = (self.pose_of)(&seen.is, seen);
        let ground = stage.ground_drawn(figure, pose);
        let stands = seen.stands.first().copied();
        stage.cast_modelled(figure, pose, seen.way, ground, Vec2::ZERO);
        let draw_him = |stage: &mut Stage<'_>| {
            stage.modelled(figure, pose, seen.way, ground, Vec2::ZERO, stands);
        };
        if let Some((_, coat)) = seen.holds {
            let at = seen.carried.held_at;
            stage.oval(at, event_pictures::HELD_SHADOW_RADIUS);
            let stepping = figure.is_passing(pose, ground);
            let under = at.y() <= 0.0;
            if under {
                held(&mut stage, at, coat, stepping);
            }
            draw_him(&mut stage);
            if !under {
                held(&mut stage, at, coat, stepping);
            }
        } else {
            draw_him(&mut stage);
        }
        stage.caret();
    }
}

/// The passer-by in his grip: the body in their own coat, and the trim over it.
fn held(stage: &mut Stage<'_>, at: Vec2, coat: Color, stepping: bool) {
    let (view, mirrored) = stage.view();
    let (body, trim) = if stepping {
        (
            event_pictures::HELD_PASSER_BY_BODY_BY_VIEW_B,
            event_pictures::HELD_PASSER_BY_TRIM_BY_VIEW_B,
        )
    } else {
        (
            event_pictures::HELD_PASSER_BY_BODY_BY_VIEW,
            event_pictures::HELD_PASSER_BY_TRIM_BY_VIEW,
        )
    };
    for (table, tint) in [(body, coat), (trim, Color::WHITE)] {
        if let Some(name) = picture_of(table, view) {
            stage.stand(name, at, None, mirrored, tint);
        }
    }
}

#[cfg(test)]
mod tests;
