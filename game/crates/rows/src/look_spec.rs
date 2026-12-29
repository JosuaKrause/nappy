//! Replaces `src/events/data/parts/look_spec.gd`.

use crate::{Pictogram, event_def};
use base::Cell;

/// The pictures a row standing in its warning is drawn in, whose largest decides whether its warning would
/// stand in her view (`EventFootprints::warning_picture_size()`).
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub enum WarningPicture {
    /// The guard's raised hand: every pursuer drawn standing in a warning that is not one of these.
    GuardAlert,
    /// The charging dog's alert.
    DogAlert,
    /// The alley robber warning her: the size he is taken to fill, 26 by 44 (`EventPictures::ROBBER_WARNS_AS`).
    RobberAlert,
}

/// **How a row is drawn and what its drawing owes**, as one value: its picture, the warning picture it stands
/// in while it warns, whether a shadow is put down under its body, how far behind it what it trails reaches,
/// whether a rider of it may be the run's pelican, which sides of its band a guard stands on, and how many
/// pictures of it there are. A row holds one (`EventDef::look()`); nothing changes it once it exists (a
/// refinement returns a new value), so a row's copies share it by reference. `none()` is a row with no picture
/// of its own.
///
/// **One look per row, and every look is a thing rather than a category.** A picture names one look
/// (`EventDef::Look`); the looks (`EventLooks::for_row()`) are handed this value and ask the live event the
/// rest, since what a picture needs of its body, its field or its route is the event's to answer.
#[derive(Clone, Debug)]
pub struct LookSpec {
    /// The picture the row is drawn as. Every visible row states its
    /// own; `tests/test_events_catalogue.gd` names the two that are legitimately invisible. Starts as
    /// `event_def::Look::None`.
    picture: event_def::Look,
    /// The picture a row standing in its warning is drawn in. Starts as `WarningPicture::GuardAlert`.
    warning_picture: WarningPicture,
    /// Whether a shadow is put down under its body. `true` for most rows; each that writes
    /// `casting_no_shadow()` says why beside it: `burst_water_main` is ground torn open, `burning_building` and
    /// `burnt_shell` are drawn on the building they stand against, the `squirrels` are a flock whose animals
    /// each put down a shadow of their own, the `schoolchildren` are a pack whose children each put down one,
    /// and the `repair_van`'s contact shadows are in its pictures. **The body and the collision are
    /// untouched**; this governs the shadow patch alone. Starts as `true`.
    casts_a_shadow: bool,
    /// **How far behind its body, in px, it draws something it trails**, 0 for a look that trails nothing: the
    /// loose dog's slack lead (`EventCatalogue::LOOSE_LEAD_REACH`), the schoolchildren strung out behind their
    /// leader (`EventCatalogue::SCHOOLCHILDREN_TRAIL`) and the policeman running after the robber
    /// (`EventCatalogue::CHASE_TRAIL`). One value for all three, since what everything else asks of it is a
    /// distance: everything the row can put on the screen includes it (`EventFootprints::footprint_of()`), and
    /// the row is out of her sight only once its place is that much further than `tuning::OUT_OF_SIGHT` from
    /// her (`EventDef::out_of_sight_beyond()`). Whether what trails is a lead or figures, and which way it
    /// lies, is the picture's (`EventPictures::trails_along_its_heading()`), drawn by the look the picture
    /// picks. Starts as `0.0`.
    trails_behind: f64,
    /// **Whether a rider on it may be drawn as the pelican** (`EventSpawner::rolls_a_pelican()`): the cyclist,
    /// about one in 400 drawn as a pelican on the same bike. Only the picture changes. Starts as `false`.
    may_be_a_pelican: bool,
    /// Which side or sides of a roadblock's band (`Look::Roadblock`, `Look::ClosingRoadblock`)
    /// `RoadblockLook::_draw_roadblock()` posts a standing guard on: `-1`/`+1` in `guard_post_offset()`'s own
    /// reading of `side`, the same sign `_guard_side_toward()` and `EventBarrierPost::chaser_side()` use. `[-1,
    /// 1]` (both) is every row's default: the catalogue `roadblock` and every wall body inherit it unless
    /// something overrides it.
    ///
    /// **Two overrides, both the region wall's own.** A wall crossing stands three bodies (sidewalk, road,
    /// sidewalk), and a guard on both sides of all three would draw six (PLAYTEST-135 8):
    /// `SealPlanner::place_hard_on()` redrafts the middle one with the sides emptied, so the tarmac between the
    /// sidewalks draws none. A walled alley's two mouths would each draw two guards, one standing inside an
    /// alley she can never reach, so `RegionPlanner::_alley_mouth_wall_body()` sets the one-element array
    /// naming the mouth's own street-facing side (`_alley_mouth_street_side()`).
    ///
    /// **Carried on the row, set on the placement**: nothing decides *which* side is which, so an override is a
    /// value written on a redraft at placement. What reads the sides is the roadblock's look when it draws the
    /// band and the barrier post when its guards leave (the side the far guard walks off from, which posts
    /// still have a man). Starts as `&[-1, 1]`.
    guard_sides: Vec<i64>,
    /// **Whether the sky lights up as it goes off**: the escape city's explosion, a bright flash over the whole
    /// screen the moment its telegraph is over, wherever it is (`BlastLight`; minty-lemur #785). The light is
    /// all it changes: the field, the cost and the crater are the row's own either way. Starts as `false`.
    flashes: bool,
    /// **Whether it is shown only by its screen-edge badge, never in the world**: the escape city's
    /// explosion, a thing only ever heard on the street. The row
    /// states it, as it states its flash, so nothing asks which picture a row has to know whether that picture
    /// stands on the street. Starts as `false`.
    only_in_its_badge: bool,
    /// **How many pictures of the same thing the look is drawn in** (`in_variants()`): 1 for a look drawn as
    /// one thing; more for the delivery van, repair van and burnt-out car rows, each drawn as one of several
    /// vehicles. Which of them a live event is drawn in is read off its tile (`variant_at()`) and held by the
    /// event (`EventInstance::picture_variant()`), so the same van is the same trade every time it streams in;
    /// the row keeps one look and one silhouette whatever it is drawn in. Starts as `1`.
    variants: i64,
    /// Whether somebody who stands still faces along his street rather than east (`facing_along_its_street()`).
    /// Starts as `false`.
    along_its_street: bool,
    /// What its badge at the screen's edge shows, which every row owes that is warned of before it is there
    /// (`EventDef::validate()`). Starts as `None`.
    pictogram: Option<Pictogram>,
}

impl LookSpec {
    /// A row with no picture of its own: nothing is drawn for it.
    pub fn none() -> Self {
        Self {
            picture: event_def::Look::None,
            warning_picture: WarningPicture::GuardAlert,
            casts_a_shadow: true,
            trails_behind: 0.0,
            may_be_a_pelican: false,
            guard_sides: vec![-1, 1],
            flashes: false,
            only_in_its_badge: false,
            variants: 1,
            along_its_street: false,
            pictogram: None,
        }
    }

    /// A row drawn as `picture`, casting a shadow, standing in the guard's raised hand while it warns, trailing
    /// nothing, drawn through its hold, ridden by no pelican, posting a guard on both sides.
    pub fn of(picture: event_def::Look) -> Self {
        let mut spec = Self::none();
        spec.picture = picture;
        spec
    }

    /// The same look, standing in `picture` while it warns.
    pub fn warning_as(&self, picture: WarningPicture) -> Self {
        let mut next = self.clone();
        next.warning_picture = picture;
        next
    }

    /// The same look with no shadow put down under its body.
    pub fn casting_no_shadow(&self) -> Self {
        let mut next = self.clone();
        next.casts_a_shadow = false;
        next
    }

    /// The same look drawing something it trails up to `reach` px behind its body.
    pub fn trailing(&self, reach: f64) -> Self {
        let mut next = self.clone();
        next.trails_behind = reach;
        next
    }

    /// The same look, a rider of it drawn as the pelican about one time in 400.
    pub fn maybe_a_pelican(&self) -> Self {
        let mut next = self.clone();
        next.may_be_a_pelican = true;
        next
    }

    /// The same look, the sky lighting up as it goes off.
    pub fn flashing_as_it_goes_off(&self) -> Self {
        let mut next = self.clone();
        next.flashes = true;
        next
    }

    /// The same look, announced at the screen's edge by `pictogram`.
    pub fn announced_as(&self, pictogram: Pictogram) -> Self {
        let mut next = self.clone();
        next.pictogram = Some(pictogram);
        next
    }

    /// The same look, shown only by its screen-edge badge and nothing of it in the world.
    pub fn drawn_only_in_its_badge(&self) -> Self {
        let mut next = self.clone();
        next.only_in_its_badge = true;
        next
    }

    /// The same look, drawn in one of `count` pictures of the same thing.
    pub fn in_variants(&self, count: i64) -> Self {
        debug_assert!(count >= 1, "a look is drawn in at least one picture");
        let mut next = self.clone();
        next.variants = count;
        next
    }

    /// The same look posting a guard on `sides` of its band (`-1`/`+1`), and on none for an empty list.
    pub fn guarded_on(&self, sides: &[i64]) -> Self {
        let mut next = self.clone();
        next.guard_sides = sides.to_vec();
        next
    }

    /// Standing so that it faces along its street, the way the traffic of the lane beside it goes
    /// (`PlanBuilder::parked_heading()`): the man with the leaf blower, who sweeps the tube over the sidewalk
    /// ahead of him and not over the road.
    pub fn facing_along_its_street(&self) -> Self {
        let mut next = self.clone();
        next.along_its_street = true;
        next
    }

    /// The picture it is drawn as.
    pub fn picture(&self) -> event_def::Look {
        self.picture
    }

    /// **Whether anything of it is drawn in the world**: not for a row with no picture
    /// (`EventDef::Look::None`), nor for one shown only by its screen-edge badge
    /// (`drawn_only_in_its_badge()`, the escape city's explosion). What a row puts on the street is measured
    /// only where this holds (`EventFootprints::box_of()`), so its picture is never taken for a thing
    /// standing there, and only such a row owes a shape and, standing still, a body.
    pub fn is_drawn_in_the_world(&self) -> bool {
        self.picture != event_def::Look::None && !self.only_in_its_badge
    }

    /// What its badge at the screen's edge shows; `None` for a row that is never warned of from there.
    pub fn pictogram(&self) -> Option<Pictogram> {
        self.pictogram
    }

    /// The picture it stands in while it warns, whose largest decides whether its warning would stand in her
    /// view.
    pub fn warning_picture(&self) -> WarningPicture {
        self.warning_picture
    }

    /// Whether a shadow is put down under its body.
    pub fn casts_a_shadow(&self) -> bool {
        self.casts_a_shadow
    }

    /// How far behind its body, in px, it draws something it trails: 0 for a look that trails nothing.
    pub fn trails_behind(&self) -> f64 {
        self.trails_behind
    }

    /// Whether a rider of it may be the run's one pelican: the cyclist, which is the only row that draws from
    /// the run's pelican bag.
    pub fn may_be_drawn_as_a_pelican(&self) -> bool {
        self.may_be_a_pelican
    }

    /// Whether the sky lights up as it goes off: the escape city's explosion.
    pub fn flashes_as_it_goes_off(&self) -> bool {
        self.flashes
    }

    /// **Which of its pictures a thing of this look standing on `tile` is drawn in**: a number from 0 to one
    /// under the count `in_variants()` set, a hash of the tile spread so that neighbouring tiles differ, the
    /// same however often it is asked, so the same placement is the same picture every time it streams in and
    /// nothing is saved for it. 0 for a look with one picture, and no hash is worked out for it. The one place
    /// the reading is made: a live event holds its answer (`EventInstance::picture_variant()`).
    pub fn variant_at(&self, tile: Cell) -> i64 {
        if self.variants <= 1 {
            return 0;
        }
        let mut mixed = (i64::from(tile.x).wrapping_mul(73_856_093)
            ^ i64::from(tile.y).wrapping_mul(19_349_663))
            & 0xFFFF_FFFF;
        for _ in 0..2 {
            mixed = (mixed ^ (mixed >> 16)).wrapping_mul(0x045d_9f3b) & 0xFFFF_FFFF;
        }
        (mixed ^ (mixed >> 16)) % self.variants
    }

    /// Whether it stands facing along its street.
    pub fn faces_along_its_street(&self) -> bool {
        self.along_its_street
    }

    /// The sides of its band a guard stands on, `-1`/`+1` (a copy: nothing changes the look's own).
    pub fn guard_sides(&self) -> &[i64] {
        &self.guard_sides
    }
}

#[cfg(test)]
mod tests;
