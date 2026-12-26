//! How much ground the events' pictures cover, worked out from the size of each picture, which the bake writes down.
//!
//! Moved down from what draws, moves or judges them, since other parts ask. Replaces those of `src/events/simulation/event_footprints.gd`.

use crate::{EventDef, LookSpec, sidewalk_filling};
use base::{Cell, OrderedMap, Rect, Vec2};

/// The size in px of every picture of an event, by its name: what the bake of the sheets writes and the page loads with
/// them. Whoever asks a box is handed it, so that no plan waits for a picture.
#[derive(Clone, Debug, Default)]
pub struct PictureSizes {
    sizes: OrderedMap<String, Cell>,
}

impl PictureSizes {
    pub fn new(sizes: OrderedMap<String, Cell>) -> Self {
        Self { sizes }
    }

    /// The size of the picture `name`, or `None` for one no sheet has.
    pub fn of(&self, name: &str) -> Option<Cell> {
        self.sizes.get(&name.to_owned()).copied()
    }
}

/// The box a row's own picture fills standing on its feet at the origin — `drawn_box_of()` before an instance
/// exists, and without the run a spread covers, which only an instance's own street decides. Empty for a row
/// that draws nothing of its own in the world (`LookSpec::is_drawn_in_the_world()`: no picture, or the
/// explosion's, drawn only in its badge). A vehicle rendered from a model says how big it is taken to be
/// (`ModelledVehicle::standing_size()`), whatever canvas it is drawn on, and a parked one is the longest and
/// highest it may be as its ground's table has it (`VehicleFootprint::seen_from_the_side()`), until it stands
/// on a street (`parked_box_of()`).
pub fn box_of(sizes: &PictureSizes, row: &EventDef) -> Rect {
    todo!()
}

/// The box, in an instance's own space, that what a row draws roughly fills: its own picture (`box_of()`)
/// standing on its feet at the origin, stretched along the run a spread or a rank standing along its street
/// (`BodySpec::along_its_street()`) covers on a street laid down the screen (`spread_vertical`) or across it,
/// and grown by the wheel of a flock, and for the man a van lets out for a passer-by by where the passer-by he
/// holds stands beside him. An empty box for a row that draws nothing of its own (`Look::None`). Not
/// pixel-exact — no halo, no badge, no bob, the view a mover is drawn in this frame aside — and it does not
/// need to be: `EncounterWatch` asks only whether most of it is in view.
pub fn drawn_box_of(sizes: &PictureSizes, row: &EventDef, spread_vertical: bool) -> Rect {
    todo!()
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
    todo!()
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
pub fn arriving_footprint_of(sizes: &PictureSizes, row: &EventDef) -> Rect {
    todo!()
}

/// `covers`, of somebody `row` draws from a model (`EventPictures::modelled()`), at every place he is drawn at
/// from the row's own: on it, for a man who is the event; beside the hut, for a checkpoint's guard, whichever
/// way its doorway is (`hut_guard_beside()`); and for a roadblock's also at each of its posts, whichever way
/// the band lies (`guard_post_offset()`).
pub fn wherever_he_stands(sizes: &PictureSizes, row: &EventDef, covers: Rect) -> Rect {
    todo!()
}

/// `+1` or `-1`: which side of a band laid along `vertical`'s axis the offset `toward` falls on, across it.
/// Level with the band's own line counts as `+1`.
pub fn guard_side_toward(sizes: &PictureSizes, vertical: bool, toward: Vec2) -> i64 {
    todo!()
}

/// **Where a posted roadblock guard's feet stand relative to the band's centre: beside it, never over it**
/// (PLAYTEST-135 2), on `side`: level with its middle to the east or west where the row lies down the screen
/// (`vertical`), and behind or before its middle where it lies across. The signs stand further along the row.
/// The same for the police's and the army's.
pub fn guard_post_offset(sizes: &PictureSizes, vertical: bool, side: i64) -> Vec2 {
    todo!()
}

/// Which way a posted guard faces: straight out from the barrier on his own side, towards where she would come
/// from — so the turn to face her the frame the near one notices her is still a turn.
pub fn guard_post_heading(sizes: &PictureSizes, vertical: bool, side: i64) -> Vec2 {
    todo!()
}

/// The largest of a row's warning pictures (`LookSpec::warning_picture()`): what the dog
/// (`EventPictures::CHARGING_DOG_WARNS_AS`) and the robber are taken to fill
/// (`EventPictures::ROBBER_WARNS_AS`), or what the guard is with his hand raised
/// (`EventPictures::GUARD_WARNS_AS`) for anyone else drawn standing in a warning.
pub fn warning_picture_size(sizes: &PictureSizes, look: &LookSpec) -> Vec2 {
    todo!()
}

/// The world rect a roadblock's guard fills with his hand raised, standing at the post on `her` side of a band
/// at `band_at` laid along `vertical` — what his warning draws (`RoadblockLook`), standing on his feet.
pub fn warning_guard_rect(sizes: &PictureSizes, vertical: bool, band_at: Vec2, her: Vec2) -> Rect {
    todo!()
}

/// The world rect a man on foot fills drawn standing on `feet` with his hand raised
/// (`EventPictures::GUARD_WARNS_AS`): a roadblock's guard warning at his post, a checkpoint's at his
/// (`CheckpointController`), and a man a vehicle lets out (`EventInstance::_would_stand_in_her_view()`).
pub fn raised_hand_rect(sizes: &PictureSizes, feet: Vec2) -> Rect {
    todo!()
}

/// The sidewalk a hut with `doorway` stands on (`hut_doorway()`), which says which of the kit's booths it is
/// (`BarrierKit::booth()`).
pub fn hut_place(sizes: &PictureSizes, doorway: Cell) -> sidewalk_filling::Place {
    todo!()
}

/// **Where a checkpoint hut's guard stands, from the hut's own place**, for a hut whose doorway is `doorway`
/// (`hut_doorway()`): on the boards laid for him, before its front on a street running up and beside it on one
/// running across, where the boom's cabinet stands before the upper one's front. Where `CheckpointLook` draws
/// him and where his raised hand stands (`EventInstance::its_guards_feet()`).
pub fn hut_guard_beside(sizes: &PictureSizes, doorway: Cell) -> Vec2 {
    todo!()
}
