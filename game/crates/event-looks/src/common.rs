//! What every look of an event shares, whichever module draws it: where it is drawn between two steps, its bob, its shadow,
//! a picture stood or laid on it, the eight views, a modeled figure and the caret over it. Replaces
//! `src/events/simulation/views/event_look.gd`; its redraw key and its nodes are gone, since a list is written anew.

use base::{
    Color, DrawnStep, GroundShape, Rect, Vec2, angles, eight_direction, floats, palette,
    rolling_wheels,
};
use facts::{BodyStance, StandingPiece};
use paint::{DrawList, Drawn, Layer, Pictures, Shadow, Shape, Turn, carets};
use ports::{EventPhase, EventSeen, FigurePose, ModelledFigure, StandsNow};
use rows::{VehicleKit, event_def::Look, event_pictures};

/// How far round its place, beside what it trails, anything of an event may reach: what is farther from the view than this
/// is not written.
pub(crate) const REACH: f64 = 200.0;

/// One event on one picture: what is seen of it, where it is drawn and the list.
pub(crate) struct Stage<'a> {
    pub(crate) seen: &'a EventSeen,
    /// Its place between the step before and this one.
    pub(crate) at: Vec2,
    pub(crate) between: f64,
    pub(crate) pictures: &'a dyn Pictures,
    pub(crate) list: &'a mut DrawList,
    /// Whether the event's own figure and caret lie over the street's other figures now, so that nobody hides him: a man
    /// standing with his hand up, of a row that says so ([`rows::PursuitSpec::is_drawn_over_the_street`]).
    is_over_the_street: bool,
}

impl<'a> Stage<'a> {
    /// `None` for one that is gone or out of the view: nothing of it is written.
    pub(crate) fn new(
        seen: &'a EventSeen,
        between: f64,
        pictures: &'a dyn Pictures,
        list: &'a mut DrawList,
    ) -> Option<Self> {
        Self::reaching(seen, between, pictures, list, None)
    }

    /// The same for a thing that reaches farther than [`REACH`]: it is drawn where `box_of_it`, in the world, or the
    /// reach round its place is in view.
    pub(crate) fn reaching(
        seen: &'a EventSeen,
        between: f64,
        pictures: &'a dyn Pictures,
        list: &'a mut DrawList,
        box_of_it: Option<Rect>,
    ) -> Option<Self> {
        if seen.phase == EventPhase::Gone {
            return None;
        }
        let at = seen.place_before.lerp(seen.place, between);
        let reach = REACH + seen.row.look().trails_behind();
        let around = Rect::new(at.x() - reach, at.y() - reach, reach * 2.0, reach * 2.0);
        let shown = list.shows(around) || box_of_it.is_some_and(|area| list.shows(area));
        let is_over_the_street = seen.is_standing_for_its_notice
            && seen
                .row
                .pursuit()
                .is_some_and(|chase| chase.is_drawn_over_the_street());
        shown.then_some(Self {
            seen,
            at,
            between,
            pictures,
            list,
            is_over_the_street,
        })
    }

    /// What `draw` writes is of the event itself, its figure and its caret, which the warning raises. What stands beside
    /// it at a place of its own, a barrier's slices or a guard still posted, is not written through this.
    fn of_itself(&mut self, draw: impl FnOnce(&mut Self)) {
        let from = self.list.drawn().len();
        draw(self);
        if self.is_over_the_street {
            self.list.raise_to_the_warning_layer(from);
        }
    }

    pub(crate) fn look(&self) -> Look {
        self.seen.row.look().picture()
    }

    /// How far its drawing is lifted: a vehicle on its wheels, a thing on foot or on a way in a stride's hop, and a man
    /// who comes after her not at all, since his feet are in his pictures.
    pub(crate) fn bob(&self) -> f64 {
        let (seen, row) = (self.seen, &self.seen.row);
        // A man after her and a roadblock's guard have their feet in their pictures.
        let look = self.look();
        if is_a_man_after_her(look) || matches!(look, Look::Roadblock | Look::ClosingRoadblock) {
            return 0.0;
        }
        // One rendered from a model rides the bob of its wheels' steps.
        if VehicleKit::driving_as(look).is_some() {
            let amplitude = if seen.is_walking { 1.0 } else { 0.0 };
            return rolling_wheels::lift(seen.travelled, amplitude);
        }
        if event_pictures::rolls_on_its_wheels(look) {
            return if seen.is_walking {
                base::wheel_bob::lift(seen.travelled, 1.0)
            } else {
                0.0
            };
        }
        let holds_still = seen.is_telegraphing && row.holds_still();
        let on_a_way = row.moves() && row.approach_speed() > 0.0 && seen.has_a_way && !holds_still;
        if row.pursues() || seen.phase == EventPhase::Leaving || on_a_way {
            -angles::sin(seen.travelled * event_pictures::BOB_PER_PX).abs()
                * event_pictures::BOB_HEIGHT
        } else {
            0.0
        }
    }

    /// Whether the second picture of its stride shows.
    pub(crate) fn is_stepping(&self) -> bool {
        self.seen.covered_last_step > 0.0 && angles::sin(self.seen.carried.gait_phase * 2.0) > 0.0
    }

    /// Whether the second picture of what one does standing shows, `period` seconds a round.
    pub(crate) fn is_idle_stepping(&self, period: f64) -> bool {
        let into = self.seen.clock + self.seen.carried.idle_offset * period;
        floats::fmod(into, period) >= period * 0.5
    }

    pub(crate) fn runs_vertically(&self) -> bool {
        self.seen.axis.y().abs() > self.seen.axis.x().abs()
    }

    /// A picture with the middle of its lower edge at `foot` from the event, as large as `size` or as it is, the whole of
    /// it lifted by the bob. It sorts at the event's feet, and nothing is drawn for a name the table has not.
    pub(crate) fn stand(
        &mut self,
        name: &str,
        foot: Vec2,
        size: Option<Vec2>,
        is_mirrored: bool,
        tint: Color,
    ) {
        self.of_itself(|it| it.stand_from(it.at, name, foot, size, is_mirrored, tint));
    }

    /// The same from a thing of the event that stands at `from` in the world, which it sorts at: a guard beside a
    /// barrier.
    pub(crate) fn stand_from(
        &mut self,
        from: Vec2,
        name: &str,
        foot: Vec2,
        size: Option<Vec2>,
        is_mirrored: bool,
        tint: Color,
    ) {
        let Some(picture) = self.pictures.find(name) else {
            return;
        };
        let mut drawn = Drawn::standing(picture, from + foot, size, is_mirrored, self.pictures);
        // The box is laid first and lifted after, as the old canvas was: another order is another last digit.
        if let Shape::Picture { on, .. } = &mut drawn.what {
            on.position += Vec2::new(0.0, self.bob());
        }
        self.list.add(Drawn {
            feet: from.y(),
            tint,
            ..drawn
        });
    }

    /// A rendered shadow whose upper left corner is at `corner` from the event.
    pub(crate) fn cast_picture(&mut self, name: &str, corner: Vec2) {
        self.cast_picture_at(self.at, name, corner);
    }

    /// The same for a thing of the event that stands at `from` in the world.
    pub(crate) fn cast_picture_at(&mut self, from: Vec2, name: &str, corner: Vec2) {
        if let Some(picture) = self.pictures.find(name) {
            let shadow = Shadow::Rendered(picture, from + corner);
            paint::cast(&[shadow], from, self.pictures, self.list);
        }
    }

    /// The same in the picture's own size and colors.
    pub(crate) fn stand_lifted(&mut self, name: &str, foot: Vec2, is_mirrored: bool) {
        self.stand(name, foot, None, is_mirrored, Color::WHITE);
    }

    /// A picture laid into `on`, from the event's place, lifted by the bob.
    pub(crate) fn paint(&mut self, name: &str, on: Rect) {
        if let Some(picture) = self.pictures.find(name) {
            let lift = Vec2::new(0.0, self.bob());
            let on = Rect::at(self.at + on.position + lift, on.size);
            self.add(Shape::picture(picture, on), Color::WHITE);
        }
    }

    /// The same in the picture's own size, its upper left corner at `-anchor`.
    pub(crate) fn paint_at_anchor(&mut self, name: &str, anchor: Vec2) {
        if let Some(picture) = self.pictures.find(name) {
            let size = self.pictures.region(picture).size;
            self.paint(name, Rect::at(-anchor, size));
        }
    }

    /// Anything of the event that stands among the things of the street.
    pub(crate) fn add(&mut self, what: Shape, tint: Color) {
        self.of_itself(|it| {
            let drawn = Drawn::new(Layer::Entities, it.at.y(), what);
            it.list.add(drawn.tinted(tint));
        });
    }

    /// The oval under a figure `radius` px wide that stands at `foot` from the event; it hops with the bob.
    pub(crate) fn oval(&mut self, foot: Vec2, radius: f64) {
        self.lift_ovals(&GroundShape::point(radius).shadow_ovals(self.at + foot));
    }

    /// Lays ovals worked out on the ground, lifted by the bob: worked out first and lifted after, as the old shadow node
    /// was handed them.
    fn lift_ovals(&mut self, ovals: &[Rect]) {
        let lift = Vec2::new(0.0, self.bob());
        for oval in ovals {
            let oval = Rect::at(oval.position + lift, oval.size);
            paint::cast(&[Shadow::Oval(oval)], self.at, self.pictures, self.list);
        }
    }

    /// The pieces its shadow is cast from, round its own place.
    pub(crate) fn pieces(&self) -> Vec<StandingPiece> {
        let (row, axis) = (&self.seen.row, self.seen.axis);
        if row.drives_at_its_real_size() {
            let ground = row.ground_shape_along(axis);
            let laid = ground.map(|ground| StandingPiece::new(Vec2::ZERO, &ground, axis));
            return laid.into_iter().collect();
        }
        let body = row.body();
        body.pieces()
            .iter()
            .chain(body.people_beside())
            .map(|piece| BodyStance::lay_a_piece(piece, Vec2::ZERO, axis, self.runs_vertically()))
            .collect()
    }

    /// The shadow of its body, `origin` from its place: an oval under what is round, an outline under what is long.
    pub(crate) fn body_shadow(&mut self, origin: Vec2) {
        if !self.seen.row.look().casts_a_shadow() {
            return;
        }
        let from = self.at + origin;
        let lift = Vec2::new(0.0, self.bob());
        let pieces = self.pieces();
        for piece in &pieces {
            self.lift_ovals(&piece.ground_shape().shadow_ovals(from + piece.center()));
        }
        // The long ones are drawn with the thing itself, not on the layer of shadows.
        for piece in &pieces {
            let shape = piece.ground_shape();
            if shape.casts_a_shadow() && shape.shadow_ovals(Vec2::ZERO).is_empty() {
                let mut outline = shape.shadow_outline(from + piece.center(), piece.axis());
                for point in &mut outline {
                    *point += lift;
                }
                self.add(Shape::Outline(outline), palette::SHADOW);
            }
        }
    }

    /// The view its way draws and whether it is mirrored.
    pub(crate) fn view(&self) -> (&'static str, bool) {
        view_of(self.seen.way)
    }

    /// The picture of its view from the table of views, `second` while its stride's second shows, over its wheels and its
    /// body's shadow. The old `_draw_eight_view()`.
    pub(crate) fn eight_view(
        &mut self,
        first: &[(&str, &'static str)],
        second: &[(&str, &'static str)],
        casts: bool,
        from: Vec2,
        side_faces_west: bool,
    ) {
        let wheels_of = event_pictures::WHEELS_BY_LOOK
            .iter()
            .find(|(rolls, _)| *rolls == self.look())
            .map(|(_, by_view)| *by_view);
        let lift = Vec2::new(0.0, self.bob());
        // The wheels stay on the ground while the body bobs.
        let grounded = if wheels_of.is_some() {
            from - lift
        } else {
            from
        };
        if casts {
            self.body_shadow(grounded);
        }
        let (view, mut mirrored) = self.view();
        if view == "side" && side_faces_west {
            mirrored = !mirrored;
        }
        let table = if !second.is_empty() && self.is_stepping() {
            second
        } else {
            first
        };
        let wheels = wheels_of.and_then(|by_view| picture_of(by_view, view));
        let behind =
            wheels.is_some_and(|name| event_pictures::WHEELS_BEHIND_THE_BODY.contains(&name));
        if let Some(name) = wheels.filter(|_| behind) {
            self.stand(name, grounded, None, mirrored, Color::WHITE);
        }
        if let Some(name) = picture_of(table, view) {
            self.stand(name, from, None, mirrored, Color::WHITE);
        }
        if let Some(name) = wheels.filter(|_| !behind) {
            self.stand(name, grounded, None, mirrored, Color::WHITE);
        }
    }

    /// The ground `figure` is drawn on in `pose`: between the two steps where its picture is picked for the moment.
    pub(crate) fn ground_drawn(&self, figure: ModelledFigure, pose: FigurePose) -> f64 {
        let seen = self.seen;
        if figure.steps_between_two(pose) {
            DrawnStep::between_ticks(seen.travelled, seen.covered_last_step, self.between)
        } else {
            seen.travelled
        }
    }

    /// A modeled figure whose place is `from` the event's. It is rendered, so it does not hop: the lift every picture
    /// gets is taken off first.
    pub(crate) fn modelled(
        &mut self,
        figure: ModelledFigure,
        pose: FigurePose,
        way: u8,
        ground: f64,
        from: Vec2,
        stands: Option<StandsNow>,
    ) {
        self.of_itself(|it| it.modelled_at(it.at, figure, pose, way, ground, from, stands));
    }

    /// The same for a figure of the event that stands at `node` in the world, which it sorts at.
    #[allow(clippy::too_many_arguments)] // What a figure is drawn by, each said once.
    pub(crate) fn modelled_at(
        &mut self,
        node: Vec2,
        figure: ModelledFigure,
        pose: FigurePose,
        way: u8,
        ground: f64,
        from: Vec2,
        stands: Option<StandsNow>,
    ) {
        let name = figure.picture(pose, way, ground, stands);
        let grounded = from + figure.off_his_ground(pose, way, ground) - Vec2::new(0.0, self.bob());
        let foot = grounded + figure.foot();
        let mirrored = figure.is_mirrored(pose, way);
        self.stand_from(node, &name, foot, None, mirrored, Color::WHITE);
    }

    /// Its long shadow, from the same place.
    pub(crate) fn cast_modelled(
        &mut self,
        figure: ModelledFigure,
        pose: FigurePose,
        way: u8,
        ground: f64,
        from: Vec2,
    ) {
        let (name, corner) = figure.shadow(pose, way, ground);
        self.cast_picture(&name, from + corner);
    }

    /// The same for a figure that stands at `node` in the world.
    pub(crate) fn cast_modelled_at(
        &mut self,
        node: Vec2,
        figure: ModelledFigure,
        pose: FigurePose,
        way: u8,
        ground: f64,
    ) {
        let (name, corner) = figure.shadow(pose, way, ground);
        self.cast_picture_at(node, &name, corner);
    }

    /// A picture laid again from its upper left corner, turned over left to right or not.
    pub(crate) fn part(&mut self, name: &str, on: Rect, is_mirrored: bool) {
        if let Some(picture) = self.pictures.find(name) {
            let on = Rect::at(self.at + on.position, on.size);
            let turn = Turn {
                angle: 0.0,
                is_mirrored,
            };
            self.add(Shape::Picture { picture, on, turn }, Color::WHITE);
        }
    }

    /// From its place to the southern end of its ground.
    pub(crate) fn south_reach(&self) -> f64 {
        let axis = self.seen.axis;
        if let Some(ground) = self.seen.row.vehicle_ground() {
            return ground.southern_reach(axis);
        }
        self.seen.row.ground_shape().map_or(0.0, |shape| {
            shape.spine_half_length() * axis.y().abs() + shape.rounding_radius()
        })
    }

    /// Where a picture of `view` stands whose canvas ends over the body it covers.
    pub(crate) fn body_anchor(&self, view: &str) -> Vec2 {
        let margin = event_pictures::canvas_margins(self.look())
            .get(&view)
            .copied();
        Vec2::new(0.0, self.south_reach() + margin.unwrap_or(0.0))
    }

    /// The caret over it: flashing while it warns, larger and higher the louder it is, doubled for what ends the day; none
    /// while what hangs over the street hides it whole. Called last by every look.
    pub(crate) fn caret(&mut self) {
        let drop = if event_pictures::is_anchored_over_its_body(self.look()) {
            self.body_anchor(self.view().0).y()
        } else {
            0.0
        };
        self.caret_over(self.at, Vec2::new(0.0, drop), self.at.y());
    }

    /// The same with its foot at `foot` from `from` in the world, sorted at `feet`: a scene that says where its own
    /// mark stands.
    pub(crate) fn caret_over(&mut self, from: Vec2, foot: Vec2, feet: f64) {
        let Some(caret) = self.seen.caret else {
            return;
        };
        let foremost = self.at + Vec2::new(0.0, self.south_reach());
        if self.list.overhangs().hides(foremost) {
            return;
        }
        let flash = floats::fmod(self.seen.age * event_pictures::MARK_FLASHES_PER_SECOND, 1.0);
        if self.seen.is_telegraphing && flash > 0.55 {
            return;
        }
        let width = event_pictures::MARK_WIDTH * (0.55 + 0.45 * caret.strength);
        let height = event_pictures::MARK_HEIGHT + 10.0 * caret.strength;
        let color = if caret.is_lethal {
            palette::MARK_LETHAL
        } else {
            palette::MARK_COSTLY
        };
        let tip = from + Vec2::new(foot.x(), foot.y() - height);
        self.of_itself(|it| {
            carets(
                tip,
                width,
                color,
                it.seen.is_telegraphing,
                caret.is_lethal,
                feet,
                it.list,
            );
        });
    }
}

/// The looks of a man who comes after her on foot: [`crate::PursuerLook`]'s.
pub(crate) fn is_a_man_after_her(look: Look) -> bool {
    matches!(
        look,
        Look::Robber
            | Look::RobberGivingChase
            | Look::MaskedPursuer
            | Look::DoorGuard
            | Look::VanGuardGivingChase
            | Look::GuardsmanGivingChase
            | Look::PolicemanGivingChase
    )
}

/// The view one of the eight ways draws and whether it is mirrored.
pub(crate) fn view_of(way: u8) -> (&'static str, bool) {
    let view = event_pictures::EIGHT_VIEW_BY_SECTOR[usize::from(way)];
    (view, eight_direction::is_mirrored(i64::from(way)))
}

/// The picture a table of views has for `view`.
pub(crate) fn picture_of(by_view: &[(&str, &'static str)], view: &str) -> Option<&'static str> {
    let line = by_view.iter().find(|(of, _)| *of == view);
    line.map(|(_, name)| *name)
}

impl Stage<'_> {
    /// A picture of one slice of a long thing, its foot `foot` from where the thing's body stands, sorted by its own feet:
    /// whoever stands before it is drawn over it. A slice is not drawn between two steps.
    pub(crate) fn stand_in_slice(
        &mut self,
        name: &str,
        foot: Vec2,
        size: Option<Vec2>,
        is_mirrored: bool,
    ) {
        let Some(picture) = self.pictures.find(name) else {
            return;
        };
        let at = self.seen.body_place + foot;
        let drawn = Drawn::standing(picture, at, size, is_mirrored, self.pictures);
        self.list.add(drawn);
    }

    /// The shadow of a body drawn in slices: it lies with the first of them, at `feet` from where the body stands, ovals
    /// and outlines alike.
    pub(crate) fn slice_shadow(&mut self, feet: Vec2) {
        if !self.seen.row.look().casts_a_shadow() {
            return;
        }
        let pieces = self.pieces();
        let depth = self.seen.body_place.y() + feet.y();
        for piece in &pieces {
            let (shape, at) = (piece.ground_shape(), self.seen.body_place + piece.center());
            for oval in shape.shadow_ovals(at) {
                let outline = Shape::Outline(GroundShape::oval_outline(oval));
                self.list
                    .add(Drawn::new(Layer::Entities, depth, outline).tinted(palette::SHADOW));
            }
            if shape.casts_a_shadow() && shape.shadow_ovals(Vec2::ZERO).is_empty() {
                let outline = Shape::Outline(shape.shadow_outline(at, piece.axis()));
                self.list
                    .add(Drawn::new(Layer::Entities, depth, outline).tinted(palette::SHADOW));
            }
        }
    }
}

#[cfg(test)]
mod tests;
