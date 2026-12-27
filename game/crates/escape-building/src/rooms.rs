//! What is drawn of the building. Replaces `src/interior/building_rooms.gd`, `src/interior/interior_tileset.gd` and the
//! walls and sills of `src/interior/interior_scene.gd`.
//!
//! Every part but the lobby is one large picture with what stands toward the eye laid over her: the rails of the stairs
//! sort by their feet with her, and the hallway's lamp is over everything. The lobby is tiles, wall pieces and sills. The
//! fire's flames, the steam, the rat that runs and the man are events and draw themselves.

use crate::building::Building;
use crate::layout::{BASEMENT_ENTRY, HALLWAY_START_COLUMN, Part, STAIRWELL_TOP_LANDING};
use base::angles::{exp, sin};
use base::floats::maxf;
use base::{Cell, Color, Rect, Vec2, tuning};
use facts::WorldMap;
use facts::map::tiles::InteriorTileKind as Kind;
use paint::{DrawList, Drawn, Layer, PictureId, Pictures, Shape, Shine};

const TILE: f64 = tuning::TILE_SIZE as f64;

const ROOMS: &str = "illustrated/escape-rooms/";
const BASEMENT: &str = "illustrated/escape-basement/";

/// Where a stairwell's picture begins, from its first tile's corner, and where on it the parts of the burning one do.
const STAIRWELL_CORNER: Vec2 = Vec2::new(23.0, -48.0);
const RAIL_UPPER_CORNER: Vec2 = Vec2::new(9.0, 132.0);
const RAIL_LOWER_CORNER: Vec2 = Vec2::new(42.0, 388.0);
const SMOKE_CORNER: Vec2 = Vec2::new(7.0, 10.0);
const SPARKS_CORNER: Vec2 = Vec2::new(155.0, 219.0);
const HALLWAY_CORNER: Vec2 = Vec2::new(-9.0, -82.0);
const HAZE_CORNER: Vec2 = Vec2::new(9.0, 6.0);
const BASEMENT_CORNER: Vec2 = Vec2::new(-9.0, -118.0);
const RAT_CORNER: Vec2 = Vec2::new(61.0, 68.0);
/// The rows the two rails stand on, from the stairwell's first tile, with the fire's foot between them.
const UPPER_RAIL_FOOT: f64 = 9.0 * TILE;
const LOWER_RAIL_FOOT: f64 = 18.0 * TILE;

const PICTURES_A_SECOND: f64 = 10.0;
/// The smoke's forms are soft, so its pictures are half as large as it is drawn.
const SMOKE_SCALE: f64 = 2.0;
/// Each picture of the haze stands as long as three of the fire's.
const STEPS_A_HAZE: i64 = 3;

/// The fire's color as it falls on her, and how much of it does where it is brightest.
const FIRELIGHT: Color = Color::new(1.0, 0.56, 0.20);
const FIRELIGHT_ON_HER: f64 = 0.75;
/// Where that is, from the first tile of the stairwell and of the hallway beside it, whose light comes through the stairs'
/// opening, and how far off it is down to a third, in px.
const FIRE_MIDDLE: Vec2 = Vec2::new(246.0, 332.0);
const FIRE_REACH: f64 = 105.0;
const OPENING: Vec2 = Vec2::new(16.0, 84.0);
const OPENING_REACH: f64 = 90.0;

/// What a picture of the rooms does.
#[derive(Clone, Debug, PartialEq)]
enum Does {
    Nothing,
    /// Another picture in its place while the windows flash.
    Flashes(PictureId),
    /// The fire's light on what lies under it, as strong as the fire is.
    LightsUp,
    /// One picture after the other, each standing for so many tenths of a second.
    Moves {
        pictures: Vec<PictureId>,
        each: i64,
    },
}

/// One picture of the building where it is laid.
#[derive(Clone, Debug, PartialEq)]
struct Laid {
    drawn: Drawn,
    on: Rect,
    does: Does,
}

/// The building's pictures, laid once, and how long they have moved.
#[derive(Clone, Debug)]
pub struct Rooms {
    laid: Vec<Laid>,
    /// Where the fire's light falls from, and how far it reaches.
    shines_from: [(Vec2, f64); 2],
    going_for: f64,
}

impl Rooms {
    /// The rooms of `building`, their pictures out of `pictures`. A picture the table does not have is left out.
    pub fn new(building: &Building, pictures: &dyn Pictures) -> Self {
        let mut laying = Laying {
            pictures,
            laid: Vec::new(),
        };
        lay_the_lobby(building, &mut laying);
        let corner =
            |place: Part, within: Cell| (building.plan.start_of(place) - within).to_vec2() * TILE;
        let of_a_hallway = Cell::new(HALLWAY_START_COLUMN, 1);
        let lower_hallway = corner(Part::HallwayFirst, of_a_hallway);
        let burning_stairs = corner(Part::StairwellLeft, STAIRWELL_TOP_LANDING);
        laying.hallway(corner(Part::HallwaySecond, of_a_hallway), true);
        laying.hallway(lower_hallway, false);
        laying.burning_stairwell(burning_stairs);
        laying.stairwell(corner(Part::StairwellRight, STAIRWELL_TOP_LANDING));
        laying.basement(corner(Part::Basement, BASEMENT_ENTRY));
        Self {
            laid: laying.laid,
            shines_from: [
                (lower_hallway + OPENING, OPENING_REACH),
                (burning_stairs + FIRE_MIDDLE, FIRE_REACH),
            ],
            going_for: 0.0,
        }
    }

    /// A picture of a game that is not stopped.
    pub fn picture(&mut self, delta: f64) {
        self.going_for += maxf(delta, 0.0);
    }

    /// Draws what of the building is in view, its windows lit or dark, under the light the list was begun with.
    pub fn draw(&self, windows_flash: bool, list: &mut DrawList) {
        let step = (self.going_for * PICTURES_A_SECOND) as i64;
        for laid in self
            .laid
            .iter()
            .filter(|laid| list.shows(laid.on))
            .collect::<Vec<_>>()
        {
            let mut drawn = laid.drawn.clone();
            match &laid.does {
                Does::Nothing => {}
                Does::Flashes(lit) => {
                    if windows_flash {
                        drawn.what = Shape::picture(*lit, laid.on);
                    }
                }
                Does::LightsUp => {
                    let strength = flicker(self.going_for);
                    drawn.tint = Color::new(strength, strength, strength);
                }
                Does::Moves { pictures, each } => {
                    let index = (step / each) as usize % pictures.len();
                    drawn.what = Shape::picture(pictures[index], laid.on);
                }
            }
            list.add(drawn);
        }
    }

    /// What the fire's light lays over somebody's own colors who stands at `at` under the building's `light`: white far
    /// from it.
    pub fn firelight_on(&self, at: Vec2, light: Color) -> Color {
        let mut share = 0.0;
        for (from, reach) in self.shines_from {
            let off = at.distance_to(from) / reach;
            let here = FIRELIGHT_ON_HER * flicker(self.going_for) * exp(-off * off);
            share = maxf(share, here);
        }
        if share < 0.01 {
            return Color::WHITE;
        }
        let part = |fire: f32, light: f32| 1.0 + share * f64::from(fire) / f64::from(light);
        Color::new(
            part(FIRELIGHT.r, light.r),
            part(FIRELIGHT.g, light.g),
            part(FIRELIGHT.b, light.b),
        )
    }
}

/// How bright the fire is after `seconds`: it breathes slowly and never jumps.
fn flicker(seconds: f64) -> f64 {
    const TAU: f64 = std::f64::consts::TAU;
    1.0 + 0.10 * sin(TAU * 0.9 * seconds)
        + 0.06 * sin(TAU * 1.7 * seconds + 1.0)
        + 0.04 * sin(TAU * 3.1 * seconds + 2.0)
}

/// The pictures as they are laid.
struct Laying<'a> {
    pictures: &'a dyn Pictures,
    laid: Vec<Laid>,
}

impl Laying<'_> {
    /// Lays picture `name` with its corner at `at`, `scale` times its size.
    fn lay(
        &mut self,
        name: &str,
        at: Vec2,
        scale: f64,
        layer: Layer,
        feet: f64,
    ) -> Option<&mut Laid> {
        let picture = self.pictures.find(name)?;
        let on = Rect::at(at, self.pictures.region(picture).size * scale);
        self.laid.push(Laid {
            drawn: Drawn::new(layer, feet, Shape::picture(picture, on)),
            on,
            does: Does::Nothing,
        });
        self.laid.last_mut()
    }

    /// Under her.
    fn under(&mut self, name: &str, at: Vec2) -> Option<&mut Laid> {
        self.lay(name, at, 1.0, Layer::Buildings, at.y())
    }

    fn lights_up(laid: Option<&mut Laid>) {
        if let Some(laid) = laid {
            laid.does = Does::LightsUp;
            laid.drawn.shine = Shine::Light;
        }
    }

    /// The pictures `stem` with a number from 0, one after the other.
    fn moving(&self, stem: &str, count: usize, each: i64) -> Does {
        let pictures = (0..count)
            .filter_map(|index| self.pictures.find(&format!("{stem}{index}")))
            .collect();
        Does::Moves { pictures, each }
    }

    /// One that shines by itself, whatever light lies over the building.
    fn moves_in_its_own_light(laid: Option<&mut Laid>, does: Does) {
        if let Some(laid) = laid {
            laid.does = does;
            laid.drawn.shine = Shine::InItsOwnColor;
        }
    }

    fn flashing(&mut self, name: &str, at: Vec2, layer: Layer) {
        let dark = format!("{ROOMS}{name}");
        let lit = self.pictures.find(&format!("{dark}_flash"));
        if let (Some(laid), Some(lit)) = (self.lay(&dark, at, 1.0, layer, at.y()), lit) {
            laid.does = Does::Flashes(lit);
        }
    }

    fn hallway(&mut self, corner: Vec2, is_her_floor: bool) {
        let at = corner + HALLWAY_CORNER;
        let name = if is_her_floor {
            "hallway_top"
        } else {
            "hallway_lower"
        };
        self.flashing(name, at, Layer::Buildings);
        self.flashing("chandelier", at, Layer::Overhead);
        if is_her_floor {
            return;
        }
        Self::lights_up(self.under(&format!("{ROOMS}hallway_lower_firelight"), at));
        let does = self.moving(&format!("{ROOMS}haze_"), 16, STEPS_A_HAZE);
        let haze = self.under(&format!("{ROOMS}haze_0"), at + HAZE_CORNER);
        Self::moves_in_its_own_light(haze, does);
    }

    fn stairwell(&mut self, corner: Vec2) {
        let at = corner + STAIRWELL_CORNER;
        let lower = corner.y() + LOWER_RAIL_FOOT;
        self.under(&format!("{ROOMS}stairwell"), at);
        self.lay(
            &format!("{ROOMS}stairwell_rails"),
            at,
            1.0,
            Layer::Entities,
            lower,
        );
    }

    fn burning_stairwell(&mut self, corner: Vec2) {
        let at = corner + STAIRWELL_CORNER;
        let upper = corner.y() + UPPER_RAIL_FOOT;
        let lower = corner.y() + LOWER_RAIL_FOOT;
        self.under(&format!("{ROOMS}stairwell_burning"), at);
        Self::lights_up(self.under(&format!("{ROOMS}stairwell_burning_firelight"), at));
        let does = self.moving(&format!("{ROOMS}smoke_"), 16, 1);
        let smoke_at = at + SMOKE_CORNER;
        let smoke = self.lay(
            &format!("{ROOMS}smoke_0"),
            smoke_at,
            SMOKE_SCALE,
            Layer::Buildings,
            smoke_at.y(),
        );
        if let Some(smoke) = smoke {
            smoke.drawn.is_smooth = true;
            Self::moves_in_its_own_light(Some(smoke), does);
        }
        for (rail, from, foot) in [
            ("rail_upper", RAIL_UPPER_CORNER, upper),
            ("rail_lower", RAIL_LOWER_CORNER, lower),
        ] {
            let name = format!("{ROOMS}stairwell_burning_{rail}");
            self.lay(&name, at + from, 1.0, Layer::Entities, foot);
            let lit = self.lay(
                &format!("{name}_firelight"),
                at + from,
                1.0,
                Layer::Entities,
                foot,
            );
            Self::lights_up(lit);
        }
        let does = self.moving(&format!("{ROOMS}sparks_"), 16, 1);
        let sparks = self.lay(
            &format!("{ROOMS}sparks_0"),
            at + SPARKS_CORNER,
            1.0,
            Layer::Entities,
            lower,
        );
        Self::moves_in_its_own_light(sparks, does);
    }

    fn basement(&mut self, corner: Vec2) {
        self.under(&format!("{BASEMENT}basement"), corner + BASEMENT_CORNER);
        let does = self.moving(&format!("{BASEMENT}rat_"), 12, 1);
        if let Some(rat) = self.under(&format!("{BASEMENT}rat_0"), corner + RAT_CORNER) {
            rat.does = does;
        }
    }

    /// A piece of the lobby, its lower edge's middle at `foot`.
    fn piece(&mut self, name: &str, foot: Vec2, layer: Layer) -> Option<&mut Laid> {
        let size = self
            .pictures
            .find(name)
            .map(|picture| self.pictures.region(picture).size)?;
        self.lay(
            name,
            foot - Vec2::new(size.x() * 0.5, size.y()),
            1.0,
            layer,
            foot.y(),
        )
    }
}

/// The floor in tiles, then the wall with the wide doors last, so that no wall piece beside one crops it, what bars the
/// entrance, and the sills.
fn lay_the_lobby(building: &Building, laying: &mut Laying<'_>) {
    let plan = &building.plan;
    let grid = building.grid();
    for (tile, kind) in plan
        .floor
        .iter()
        .filter(|(tile, _)| Part::at(**tile) == Some(Part::Lobby))
    {
        let name = match kind {
            Kind::HallwayFloorEdgeN => "interior/hallway_floor_edge_n",
            Kind::HallwayFloorEdgeS => "interior/hallway_floor_edge_s",
            _ => "interior/stairwell_floor",
        };
        let corner = grid.start_of(*tile);
        laying.lay(name, corner, 1.0, Layer::Ground, corner.y());
    }
    let foot = |tile: Cell| Vec2::new((f64::from(tile.x) + 0.5) * TILE, f64::from(tile.y) * TILE);
    let is_wide = |kind: Kind| matches!(kind, Kind::LiftDoor | Kind::EntranceDoor);
    for wide_ones in [false, true] {
        for (tile, kind) in plan
            .walls
            .iter()
            .filter(|(_, kind)| is_wide(**kind) == wide_ones)
        {
            let name = match kind {
                Kind::Window => "interior/hallway_wall_window",
                Kind::WallLamp => "interior/wall_lamp",
                Kind::LiftDoor => "interior/lift_door_dead",
                _ => "interior/entrance_door",
            };
            let lit = laying.pictures.find("interior/hallway_wall_window_flash");
            let laid = laying.piece(name, foot(*tile), Layer::Buildings);
            if let (Some(laid), Some(lit), Kind::Window) = (laid, lit, kind) {
                laid.does = Does::Flashes(lit);
            }
        }
    }
    let before_it = foot(plan.entrance) + Vec2::new(0.0, TILE * 0.5);
    laying.piece("interior/entrance_barricade", before_it, Layer::Buildings);
    for door in plan
        .doors
        .iter()
        .filter(|door| Part::at(door.tile) == Some(Part::Lobby))
    {
        let sill = foot(door.tile + Cell::DOWN);
        laying.piece("interior/open_threshold", sill, Layer::Doors);
    }
}

#[cfg(test)]
mod tests;
