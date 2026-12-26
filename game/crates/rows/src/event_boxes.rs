//! How much ground the events' pictures cover, worked out from the size of each picture, which the bake writes down.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/events/simulation/event_footprints.gd`.

use crate::barrier_kit::{self, Force};
use crate::body_spec::Lie;
use crate::event_def::{Look, Pavement};
use crate::look_spec::WarningPicture;
use crate::picture_sizes::HALO_MARGIN;
use crate::sidewalk_filling::{self, Place};
use crate::vehicle_kit::EIGHT_WAYS;
use crate::{EventDef, LookSpec, PictureSizes, VehicleKit, event_pictures};
use base::floats::{maxf, minf, signf};
use base::{Cell, Rect, Vec2, VehicleFootprint, angles, tuning};

/// What every drawn thing may reach past its own box: the bob it rides on and the rim round it.
const ROOM_FOR_BOB_AND_RIM: f64 = event_pictures::BOB_HEIGHT + HALO_MARGIN;

/// How far beside the middle of a barrier across a street running up a guard stands, in px.
pub const GUARD_POST_BESIDE: f64 = 23.0;

/// How far behind the middle of a barrier, up the screen, a guard stands, in px.
pub const GUARD_POST_BEHIND: f64 = 32.0;

/// How far before it, down the screen: his whole height and a little, so that he hides none of it.
pub const GUARD_POST_BEFORE: f64 = event_pictures::GUARD_STANDS_POSTED_AS.y() + 2.0;

/// How far beside a hut whose door opens up or down the screen its guard stands, in px.
const HUT_GUARD_BESIDE: f64 = 22.0;

/// How far before a hut whose door opens to a side, in px.
const HUT_GUARD_BEFORE: f64 = 15.0;

/// The box a row's own picture fills standing on its feet at the origin — `drawn_box_of()` before an instance
/// exists, and without the run a spread covers, which only an instance's own street decides. Empty for a row
/// that draws nothing of its own in the world (`LookSpec::is_drawn_in_the_world()`: no picture, or the
/// explosion's, drawn only in its badge). A vehicle rendered from a model says how big it is taken to be
/// (`ModelledVehicle::standing_size()`), whatever canvas it is drawn on, and a parked one is the longest and
/// highest it may be as its ground's table has it (`VehicleFootprint::seen_from_the_side()`), until it stands
/// on a street (`parked_box_of()`).
pub fn box_of(sizes: &PictureSizes, row: &EventDef) -> Rect {
    if !row.look().is_drawn_in_the_world() {
        return Rect::default();
    }
    let look = row.picture();
    let vehicles = row.body().vehicles();
    if !vehicles.is_empty() {
        let mut size = Vec2::ZERO;
        for vehicle in vehicles {
            size = size.max(VehicleFootprint::seen_from_the_side(vehicle));
        }
        if row.sidewalk_lane() == Pavement::AgainstTheBuilding {
            let strip = row.lattice().streets(true).sidewalk_px();
            size = Vec2::new(minf(size.x(), strip), size.y());
        }
        return standing_box(look, size);
    }
    if let Some(vehicle) = VehicleKit::driving_as(look) {
        return standing_box(look, VehicleFootprint::seen_from_the_side(vehicle.name()));
    }
    if event_pictures::icon_for(look, Force::Police).is_empty() {
        return Rect::default();
    }
    standing_box(look, event_pictures::stands_as(sizes, look))
}

/// The box, in an instance's own space, that what a row draws roughly fills: its own picture (`box_of()`)
/// standing on its feet at the origin, stretched along the run a spread or a rank standing along its street
/// (`BodySpec::along_its_street()`) covers on a street laid down the screen (`spread_vertical`) or across it,
/// and grown by the wheel of a flock, and for the man a van lets out for a passer-by by where the passer-by he
/// holds stands beside him. An empty box for a row that draws nothing of its own (`Look::None`). Not
/// pixel-exact — no halo, no badge, no bob, the view a mover is drawn in this frame aside — and it does not
/// need to be: `EncounterWatch` asks only whether most of it is in view.
pub fn drawn_box_of(sizes: &PictureSizes, row: &EventDef, spread_vertical: bool) -> Rect {
    let mut covers = box_of(sizes, row);
    if !covers.has_area() {
        return Rect::default();
    }
    let size = covers.size;
    covers = with_the_drop(row, covers);
    let half = row.body().drawn_width() * 0.5;
    match row.body().lies() {
        Lie::Spread if spread_vertical => {
            covers = covers.merge(Rect::new(-size.x() * 0.5, -half, size.x(), half * 2.0));
        }
        Lie::Spread | Lie::Along => {
            covers = covers.merge(Rect::new(-half, -size.y(), half * 2.0, size.y()));
        }
        Lie::AsItFaces | Lie::Across | Lie::ParkedAlong => {}
    }
    if row.is_a_flock() {
        covers = covers.grow(row.flock().spread());
    }
    if row.is_after_a_passer_by() {
        let reach = row
            .pursuit()
            .and_then(|chase| chase.take())
            .expect("whoever is after a passer-by takes one")
            .contact();
        covers = covers.merge(event_pictures::held_passer_by_box(sizes, reach));
    }
    covers
}

/// **Everything a row can put on the screen**, standing on its feet at the origin, whichever way it faces: the
/// union of every picture its look can draw (`EventPictures::family_sources()` — a cyclist coming down the
/// screen draws its front view, not the side view its badge shows) wherever it can stand (the picture of a car
/// that drives is lowered over its body, `_picture_drop_of()`), its body shadow (a disc of its shape's radius
/// at its feet) and the long one of a man drawn from a model (`ModelledFigure::shadow_box()`) or of a vehicle
/// that drives, each way it can head (`ModelledVehicle::shadow_box()`), what is drawn all round its feet
/// (`EventPictures::drawn_round_its_feet()`), what it trails (`LookSpec::trails_behind()`: the loose dog's
/// lead, a strip east and west of its feet; a pack strung out behind its leader or the policeman behind the
/// robber, any way round it, `EventPictures::trails_along_its_heading()`), the bob and the excitement halo's
/// rim (`EntityHalo::HALO_MARGIN`). What a thing arriving from off screen is placed wholly outside the camera's
/// view by (`SpawnSiting::just_out_of_sight()`), so nothing of it shows on the frame it exists (inbox #598 in
/// olive-hedgehog). And for a row that can be marked — anything with a field or a lethal reach — the danger
/// caret above its feet at its tallest (`EventPictures::largest_mark_rect()`), which stands well above the
/// picture. **And what it leaves where it goes off** (`EventDef::leaves_behind()`, the escape's explosion's
/// crater), which comes the moment it goes off, so a thing created out of her sight leaves nothing in her view
/// either. Empty for a row with no picture that leaves nothing. A row whose picture is drawn only in its badge
/// (the explosion) has that picture counted as though it stood at its feet, which only makes a check that it is
/// out of sight stricter.
pub fn footprint_of(sizes: &PictureSizes, row: &EventDef) -> Rect {
    let own = own_footprint_of(sizes, row);
    let Some(left) = row.left_behind() else {
        return own;
    };
    let its = own_footprint_of(sizes, &left);
    if own.has_area() { own.merge(its) } else { its }
}

/// `footprint_of()` with room all round for what the step a thing takes on the tick it is made, before it is
/// first drawn (`EventManager`'s own step), brings nearer beyond the room the footprint has already: what a
/// place it comes to out of her sight is worked out with, so that a fast one is not in her view on its first
/// frame. The step is a tick's seconds, `Engine::time_scale` over the ticks a second, at its fastest, with the
/// bob of that step.
///
/// **No more than that**: somebody walking away from a pursuer is gained on by 51 px a second, so every pixel
/// here is a fiftieth of a second more between the badge and the day-3 dog, whose half second the player
/// approved.
///
/// One step of the game is `1.0 / tuning::STEPS_PER_SECOND` seconds. The engine's time scale, which the old sum also
/// holds, is 1: a world that slows takes fewer steps, never shorter ones.
pub fn arriving_footprint_of(sizes: &PictureSizes, row: &EventDef) -> Rect {
    let covers = footprint_of(sizes, row);
    if !covers.has_area() {
        return covers;
    }
    let step = maxf(row.speed(), row.chase_speed()) / tuning::STEPS_PER_SECOND as f64;
    let bob = angles::sin(step * event_pictures::BOB_PER_PX).abs() * event_pictures::BOB_HEIGHT;
    covers.grow(maxf(step + bob - ROOM_FOR_BOB_AND_RIM, 0.0))
}

/// `covers`, of somebody `row` draws from a model (`EventPictures::modelled()`), at every place he is drawn at
/// from the row's own: on it, for a man who is the event; beside the hut, for a checkpoint's guard, whichever
/// way its doorway is (`hut_guard_beside()`); and for a roadblock's also at each of its posts, whichever way
/// the band lies (`guard_post_offset()`).
pub fn wherever_he_stands(row: &EventDef, covers: Rect) -> Rect {
    let look = row.picture();
    if look == Look::CheckpointHut {
        return moved(covers, hut_guard_beside(Cell::DOWN))
            .merge(moved(covers, hut_guard_beside(Cell::RIGHT)));
    }
    if !matches!(look, Look::Roadblock | Look::ClosingRoadblock) {
        return covers;
    }
    let mut all = covers;
    for vertical in [false, true] {
        for side in [-1, 1] {
            all = all.merge(moved(covers, guard_post_offset(vertical, side)));
        }
    }
    all
}

/// `+1` or `-1`: which side of a band laid along `vertical`'s axis the offset `toward` falls on, across it.
/// Level with the band's own line counts as `+1`.
pub fn guard_side_toward(vertical: bool, toward: Vec2) -> i64 {
    let across = if vertical { toward.x() } else { toward.y() };
    if across < 0.0 { -1 } else { 1 }
}

/// **Where a posted roadblock guard's feet stand relative to the band's centre: beside it, never over it**
/// (PLAYTEST-135 2), on `side`: level with its middle to the east or west where the row lies down the screen
/// (`vertical`), and behind or before its middle where it lies across. The signs stand further along the row.
/// The same for the police's and the army's.
pub fn guard_post_offset(vertical: bool, side: i64) -> Vec2 {
    if vertical {
        return Vec2::new(signf(side as f64) * GUARD_POST_BESIDE, 0.0);
    }
    let along = if side > 0 {
        GUARD_POST_BEFORE
    } else {
        -GUARD_POST_BEHIND
    };
    Vec2::new(0.0, along)
}

/// Which way a posted guard faces: straight out from the barrier on his own side, towards where she would come
/// from — so the turn to face her the frame the near one notices her is still a turn.
pub fn guard_post_heading(vertical: bool, side: i64) -> Vec2 {
    let outward = if vertical { Vec2::RIGHT } else { Vec2::DOWN };
    outward * if side < 0 { -1.0 } else { 1.0 }
}

/// The largest of a row's warning pictures (`LookSpec::warning_picture()`): what the dog
/// (`EventPictures::CHARGING_DOG_WARNS_AS`) and the robber are taken to fill
/// (`EventPictures::ROBBER_WARNS_AS`), or what the guard is with his hand raised
/// (`EventPictures::GUARD_WARNS_AS`) for anyone else drawn standing in a warning.
pub fn warning_picture_size(look: &LookSpec) -> Vec2 {
    match look.warning_picture() {
        WarningPicture::RobberAlert => event_pictures::ROBBER_WARNS_AS,
        WarningPicture::DogAlert => event_pictures::CHARGING_DOG_WARNS_AS,
        WarningPicture::GuardAlert => event_pictures::GUARD_WARNS_AS,
    }
}

/// The world rect a roadblock's guard fills with his hand raised, standing at the post on `her` side of a band
/// at `band_at` laid along `vertical` — what his warning draws (`RoadblockLook`), standing on his feet.
pub fn warning_guard_rect(vertical: bool, band_at: Vec2, her: Vec2) -> Rect {
    let side = guard_side_toward(vertical, her - band_at);
    raised_hand_rect(band_at + guard_post_offset(vertical, side))
}

/// The world rect a man on foot fills drawn standing on `feet` with his hand raised
/// (`EventPictures::GUARD_WARNS_AS`): a roadblock's guard warning at his post, a checkpoint's at his
/// (`CheckpointController`), and a man a vehicle lets out (`EventInstance::_would_stand_in_her_view()`).
pub fn raised_hand_rect(feet: Vec2) -> Rect {
    let size = event_pictures::GUARD_WARNS_AS;
    Rect::at(feet - Vec2::new(size.x() * 0.5, size.y()), size)
}

/// The sidewalk a hut with `doorway` stands on (`hut_doorway()`), which says which of the kit's booths it is
/// (`BarrierKit::booth()`).
pub fn hut_place(doorway: Cell) -> sidewalk_filling::Place {
    if doorway == Cell::UP {
        Place::Lower
    } else if doorway == Cell::RIGHT {
        Place::Left
    } else if doorway == Cell::LEFT {
        Place::Right
    } else {
        Place::Upper
    }
}

/// **Where a checkpoint hut's guard stands, from the hut's own place**, for a hut whose doorway is `doorway`
/// (`hut_doorway()`): on the boards laid for him, before its front on a street running up and beside it on one
/// running across, where the boom's cabinet stands before the upper one's front. Where `CheckpointLook` draws
/// him and where his raised hand stands (`EventInstance::its_guards_feet()`).
pub fn hut_guard_beside(doorway: Cell) -> Vec2 {
    if doorway.x == 0 {
        Vec2::new(HUT_GUARD_BESIDE, 0.0)
    } else {
        Vec2::new(0.0, HUT_GUARD_BEFORE)
    }
}

/// The box of `size` a picture of `look` fills standing on its base at the origin, or laid on its middle there.
fn standing_box(look: Look, size: Vec2) -> Rect {
    if event_pictures::is_registered_on_its_middle(look) {
        return Rect::at(-size * 0.5, size);
    }
    Rect::new(-size.x() * 0.5, -size.y(), size.x(), size.y())
}

/// `covers` moved `by`.
fn moved(covers: Rect, by: Vec2) -> Rect {
    Rect::at(covers.position + by, covers.size)
}

/// `all` with `one` in it, where the first of them starts it.
fn with(all: Option<Rect>, one: Rect) -> Option<Rect> {
    Some(all.map_or(one, |all| all.merge(one)))
}

/// The footprint of the row's own pictures, without what it leaves behind.
fn own_footprint_of(sizes: &PictureSizes, row: &EventDef) -> Rect {
    let look = row.picture();
    let mut figures = sizes.figures(look);
    let mut all = None;
    if let Some(arrives) = event_pictures::arrives_as(look).filter(|_| !row.waits_for_her()) {
        figures = &[];
        all = Some(standing_box(look, arrives));
    }
    for figure in figures {
        all = with(all, wherever_he_stands(row, figure.body));
    }
    let trails = row.look().trails_behind();
    let round_its_feet = event_pictures::drawn_round_its_feet(sizes, look, trails);
    if round_its_feet.has_area() {
        all = with(all, round_its_feet);
    }
    for kit in barrier_kit::drawn_as(look) {
        let size = event_pictures::native_size(sizes, &kit.picture());
        all = with(all, Rect::at(-kit.middle(), size));
    }
    for picture in pictures_of(row) {
        let size = event_pictures::native_size(sizes, &picture);
        if size.x() > 0.0 && size.y() > 0.0 {
            all = with(all, standing_box(look, size));
        }
    }
    let Some(covers) = all else {
        return box_of(sizes, row);
    };
    let mut covers = with_the_drop(row, covers);
    if row.look().casts_a_shadow()
        && let Some(ground) = row.ground_shape()
    {
        let r = if row.has_a_body() {
            row.body().half_along_its_street(false)
        } else {
            ground.rounding_radius()
        };
        covers = covers.merge(Rect::new(-r, -r, r * 2.0, r * 2.0));
    }
    let mut trail = 0.0;
    if trails > 0.0 && event_pictures::trails_along_its_heading(look) {
        trail = trails;
        covers = covers.grow(trail);
    }
    for figure in figures {
        covers = covers.merge(wherever_he_stands(row, figure.shadow).grow(trail));
    }
    if row.drives()
        && let Some(vehicle) = VehicleKit::driving_as(look)
    {
        let ground = row
            .vehicle_ground()
            .expect("a car that drives has its ground");
        for (sector, way) in EIGHT_WAYS.iter().enumerate() {
            let heading = Vec2::from_angle(angles::TAU * sector as f64 / EIGHT_WAYS.len() as f64);
            let below = ground.southern_reach(heading);
            covers = covers.merge(shadow_box(sizes, &vehicle, way, below));
        }
    }
    covers = covers.grow(ROOM_FOR_BOB_AND_RIM);
    if row.has_a_field() || row.ends_the_day() {
        let mark = event_pictures::largest_mark_rect().grow(ROOM_FOR_BOB_AND_RIM);
        covers = covers.merge(with_the_drop(row, mark));
    }
    covers
}

/// The box the shadow of `vehicle` going `way` fills, its wheels' lowest point `below` the middle of its ground:
/// nothing of the empty part of the shadow's canvas.
fn shadow_box(sizes: &PictureSizes, vehicle: &VehicleKit, way: &str, below: f64) -> Rect {
    let dark = sizes
        .picture(&vehicle.shadow(way))
        .map_or_else(Rect::default, |size| size.drawn.to_rect());
    Rect::at(
        Vec2::new(0.0, below) - vehicle.ground_point_on_the_shadow() + dark.position,
        dark.size,
    )
}

/// The flat pictures a row's footprint is measured on; none for one drawn by the barriers' kit, whose pictures stand on
/// points of their own.
fn pictures_of(row: &EventDef) -> Vec<String> {
    let look = row.picture();
    if !barrier_kit::drawn_as(look).is_empty() {
        return Vec::new();
    }
    let vehicles = row.body().vehicles();
    if vehicles.is_empty() {
        return event_pictures::family_sources(look);
    }
    let mut found = Vec::new();
    for vehicle in vehicles {
        let kit = VehicleKit::of(vehicle).expect("a row parks vehicles of the kit");
        for way in kit.headings() {
            found.push(kit.body(way));
        }
    }
    found
}

/// How far below its place a car's canvas is laid, so that its wheels stand on its ground: the ground's reach and the
/// most empty rows any view has below them.
fn picture_drop_of(row: &EventDef) -> f64 {
    let look = row.picture();
    if !event_pictures::is_anchored_over_its_body(look) {
        return 0.0;
    }
    let Some(ground) = row.ground_shape() else {
        return 0.0;
    };
    let mut margin = 0.0;
    for (_, below) in event_pictures::canvas_margins(look).iter() {
        margin = maxf(margin, *below);
    }
    ground.reach() + margin
}

/// `covers` and where it lies once its picture is laid lower.
fn with_the_drop(row: &EventDef, covers: Rect) -> Rect {
    let drop = picture_drop_of(row);
    if drop <= 0.0 {
        return covers;
    }
    covers.merge(moved(covers, Vec2::new(0.0, drop)))
}
