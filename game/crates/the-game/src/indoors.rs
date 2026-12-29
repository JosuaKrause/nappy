//! The escape's building as the root holds it: the other world she walks in, with its doors, its night and its rooms.
//!
//! It is made each time she goes in: a section lost in it begins again with nothing of the last try on its ground. **Once she is
//! out nothing asks it for walls, ground or a picture**, since it lies on the same places as the city's northern streets.
//! What is left of it then is the black of its last door over the screen.

use crate::last_puffs::{Blowing, LastPuffs};
use base::{Color, Vec2};
use escape_building::{Building, Doors, Night, Rooms, ground_for_the_baby, light_over};
use facts::WorldMap as _;
use paint::{DrawList, Layer, Pictures, Shape};
use ports::{GroundForTheBaby, Told};
use rows::RunConfig;

pub(crate) struct Indoors {
    building: Building,
    doors: Doors,
    night: Night,
    rooms: Rooms,
    puffs: LastPuffs,
    /// The night's draws, one number for the run: each try has the same night.
    seed: i64,
    is_she_in: bool,
}

impl Indoors {
    pub fn new(config: &RunConfig, pictures: &dyn Pictures, seed: i64) -> Self {
        let building = Building::new(config.ground_rule().clone());
        Self {
            doors: Doors::new(&building),
            night: Night::new(config.building_flash_gap()),
            rooms: Rooms::new(&building, pictures),
            puffs: LastPuffs::default(),
            building,
            seed,
            is_she_in: false,
        }
    }

    /// She sets out in it, the first time or again. What stood in its way on the last try is gone.
    pub fn she_goes_in(&mut self) {
        self.building = Building::new(self.building.ground_rule().clone());
        self.is_she_in = true;
        self.night.begin(self.seed);
        self.doors.clear();
        self.puffs.clear();
    }

    /// She has gone out by the exit, whose black stays until [`Indoors::the_city_stands`].
    pub fn she_goes_out(&mut self) {
        self.is_she_in = false;
        self.night.end();
    }

    pub fn the_city_stands(&mut self) {
        self.doors.clear();
    }

    /// The building while she walks in it.
    pub fn walked(&self) -> Option<&Building> {
        self.is_she_in.then_some(&self.building)
    }

    pub fn walked_mut(&mut self) -> Option<&mut Building> {
        self.is_she_in.then_some(&mut self.building)
    }

    pub fn building(&self) -> &Building {
        &self.building
    }

    /// [`ports::StepPart::BuildingClock`].
    pub fn step(&mut self, delta: f64) {
        self.night.step(delta);
    }

    /// Behind the events' step: the vents that blow now.
    pub fn watch_the_vents(&mut self, delta: f64, blowing: Vec<Blowing>) {
        self.puffs.step(delta, blowing);
    }

    /// A bang outside lights the windows.
    pub fn hear(&mut self, told: &[Told]) {
        for told in told {
            if matches!(told, Told::BangOutside) {
                self.night.flash();
            }
        }
    }

    pub fn ground_for_the_baby(&self, her: Vec2) -> GroundForTheBaby {
        ground_for_the_baby(self.building.part_at(her))
    }

    /// [`ports::PicturePart::BuildingsDoors`], once a picture of a game that is not stopped.
    pub fn picture(&mut self, delta: f64, her: Vec2, is_chased: bool, told: &mut Vec<Told>) {
        if self.is_she_in {
            self.doors
                .picture(&self.building, her, is_chased, delta, told);
            self.night.picture(delta);
            self.rooms.picture(delta);
        } else {
            self.doors.picture_outside(delta);
        }
    }

    /// The light over the part she is in.
    pub fn light(&self) -> Color {
        light_over(self.doors.lit_for(), self.night.windows_flash())
    }

    pub fn draw(&self, pictures: &dyn Pictures, list: &mut DrawList) {
        self.rooms.draw(self.night.windows_flash(), list);
        self.puffs.draw(pictures, list);
    }

    /// The light of the fire on somebody who stands at `at`.
    pub fn firelight_on(&self, at: Vec2) -> Color {
        self.rooms.firelight_on(at, self.light())
    }

    /// The black of a door, over the world and under every screen.
    pub fn draw_the_black(&self, screen: base::Rect, list: &mut DrawList) {
        let black = self.doors.black();
        if black > 0.0 {
            let dark = Color::BLACK.faded_to(black);
            list.add(paint::Drawn::new(Layer::Screen, 0.0, Shape::Filled(screen)).tinted(dark));
        }
    }
}

#[cfg(test)]
mod tests;
