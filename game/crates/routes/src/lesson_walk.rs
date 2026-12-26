//! Lays a lesson day's walk on a map: from the ground the generator set aside for it, her streets in order, the side of
//! each her line keeps to, what opens onto them and what no other route may use.
//!
//! **The walk is read and never searched for**: the generator lays both walks' parks and streets before anything else and
//! asks here whether the finished city still has them, so every city has both.
//!
//! Replaces the laying half of `src/routes/tutorial_route.gd`.

use crate::lesson_line::LineGround;
use base::{Cell, CellRect, OrderedMap, OrderedSet, StreetId, TileType};
use facts::{
    AlleyMouth, Bend, CityMap, CityNow, LaidLessonWalk, LessonMouth, LessonWalk, Segment,
    TutorialRoute, WalkUnit, alley_mouth_rect,
};
use rows::tutorial_lessons::{Layout, Lesson};

/// The lessons as the progression numbers them.
const LESSONS: [Lesson; 7] = [
    Lesson::AShutSidewalk,
    Lesson::NoiseWithLessRoom,
    Lesson::CrossingWithNoCars,
    Lesson::CrossingWithCars,
    Lesson::TimingTheYeller,
    Lesson::APinchOnHerSidewalk,
    Lesson::CrossingInTraffic,
];

/// `walk` as it lies on `city`, with the lessons of `layout`. The ground is the run's first day's, as the generator leaves
/// it: the parks are found among the calm areas of that day. None where there is no street at her door, or a street or a
/// park of the walk is missing. The generator's own check asks with no lessons, since it wants to know of none.
pub fn lesson_route(
    city: CityNow<'_>,
    walk: &LessonWalk,
    layout: &Layout,
) -> Option<TutorialRoute> {
    let map = city.map;
    let door = map.grid().tile_at(map.doorstep_world_position());
    let home = map.street_network().segment_containing(door)?;
    let streets = walk
        .lesson_street_keys()
        .into_iter()
        .map(|key| street_of(map, key))
        .collect::<Option<Vec<_>>>()?;
    let park_street = street_of(map, walk.park_street_key())?;
    let areas = city.calm_areas();
    let ground_of = |block: Cell| {
        let area = areas.iter().find(|area| area.block == block);
        area.map(|area| area.rect)
    };
    let (also_open, remembered_park) = match walk.walked_before() {
        Some(before) => (
            vec![street_of(map, before.park_street_key())?],
            ground_of(before.park_block())?,
        ),
        None => (Vec::new(), CellRect::default()),
    };
    let laying = Laying {
        city,
        map,
        home,
        streets,
        junctions: walk.junctions(),
        park_block: walk.park_block(),
        park_rect: ground_of(walk.park_block())?,
        park_street: Some(park_street),
        also_open,
        remembered_park,
        layout,
    };
    Some(TutorialRoute::laid(laying.lay(), map))
}

/// The street with `key`, where the city has it.
fn street_of(map: &CityMap, key: StreetId) -> Option<&Segment> {
    let street = map.street_network().by_key(key)?;
    map.has_street(key).then_some(street)
}

/// A walk of which the streets and the parks are found, and nothing else yet.
struct Laying<'a> {
    city: CityNow<'a>,
    map: &'a CityMap,
    /// The doorstep's street, which she starts in.
    home: &'a Segment,
    streets: Vec<&'a Segment>,
    /// From the one where she leaves the doorstep's street to the last street's far end, at the park's corner.
    junctions: Vec<Cell>,
    park_block: Cell,
    park_rect: CellRect,
    /// The street that goes on along the park, which the walk ends beside and does not run down.
    park_street: Option<&'a Segment>,
    /// The other streets the walk leaves open: on day 2 the one along day 1's park.
    also_open: Vec<&'a Segment>,
    /// The calm ground of the park of the day before; no area for none.
    remembered_park: CellRect,
    layout: &'a Layout,
}

impl Laying<'_> {
    fn lay(&self) -> LaidLessonWalk {
        let end_cell = self.end_cell();
        let line = LineGround {
            map: self.map,
            home: self.home,
            streets: &self.streets,
            junctions: &self.junctions,
            layout: self.layout,
            remembered_park: self.remembered_park,
            end_cell,
        };
        let mouths = self.side_street_mouths();
        let left_open: Vec<CellRect> = self
            .streets_left_open()
            .flat_map(|street| [street.tile_rect(), self.box_of(self.far_end(street))])
            .collect();
        LaidLessonWalk {
            doorstep_street: self.home.key(),
            junctions: self.junctions.clone(),
            lesson_streets: self.streets.iter().map(|street| street.key()).collect(),
            lessons: LESSONS
                .into_iter()
                .map(|lesson| (lesson, self.layout.street_of(lesson)))
                .filter(|(_, street)| *street >= 0)
                .collect(),
            sides: line.sides(),
            also_open: self.also_open.iter().map(|street| street.key()).collect(),
            park_block: self.park_block,
            park_rect: self.park_rect,
            park_street: self.park_street.map(Segment::key),
            remembered_park: self.remembered_park,
            units: self.units(end_cell),
            slots: self.layout.slots().to_vec(),
            bend: self.bend(),
            alley_mouths: self.alley_mouths(&mouths),
            named_mouths: self.named_mouths(&mouths),
            kept_ground: self.kept_ground(&left_open, &mouths),
            left_open,
            side_street_mouths: mouths
                .iter()
                .map(|(street, opens_at_a)| LessonMouth {
                    street: street.key(),
                    opens_at_a: *opens_at_a,
                })
                .collect(),
        }
    }

    fn box_of(&self, junction: Cell) -> CellRect {
        self.map.lattice().box_rect(junction)
    }

    fn streets_left_open(&self) -> impl Iterator<Item = &Segment> {
        self.park_street
            .into_iter()
            .chain(self.also_open.iter().copied())
    }

    /// The end of a street the walk leaves open that is not one of the walk's junctions.
    fn far_end(&self, street: &Segment) -> Cell {
        if self.junctions.contains(&street.a()) {
            street.b()
        } else {
            street.a()
        }
    }

    /// Where the walk touches the park: the first cell of the park's edge beside the last junction's box, on the street along
    /// the park where there is one. No area where the park does not touch that junction.
    fn end_cell(&self) -> CellRect {
        let edge = if self.park_rect.has_area() {
            self.map.calm_edge(self.park_block)
        } else {
            None
        };
        let (Some(edge), Some(last)) = (edge, self.junctions.last()) else {
            return CellRect::default();
        };
        edge.end_cells_at(*last)
            .into_iter()
            .map(|cell| self.map.route_cells().rect_of(cell))
            .find(|cell| {
                self.park_street
                    .is_none_or(|street| street.tile_rect().encloses(*cell))
            })
            .unwrap_or_default()
    }

    /// The mouths of every street that opens onto the walk past its first street and is no part of it: at each junction past
    /// the first, and at the far end of each street left open. A street with both its ends there has two.
    fn side_street_mouths(&self) -> Vec<(Segment, bool)> {
        let own: OrderedSet<StreetId> = self
            .streets
            .iter()
            .copied()
            .chain(self.streets_left_open())
            .map(Segment::key)
            .collect();
        let far_ends = self.streets_left_open().map(|street| self.far_end(street));
        let meeting = self.junctions.iter().copied().skip(1).chain(far_ends);
        meeting
            .flat_map(|junction| {
                let arms = self.map.street_network().at_junction(junction);
                arms.into_iter().map(move |arm| {
                    let opens_at_a = arm.a() == junction;
                    (arm, opens_at_a)
                })
            })
            .filter(|(arm, _)| !own.has(&arm.key()) && self.map.has_street(arm.key()))
            .collect()
    }

    /// The mouths whose seal the walk's lessons name: each the street straight on at a junction.
    fn named_mouths(&self, mouths: &[(Segment, bool)]) -> OrderedMap<(StreetId, bool), String> {
        let mut found = OrderedMap::new();
        for named in self.layout.named_mouths() {
            let Some((came_from, junction)) = usize::try_from(named.junction())
                .ok()
                .and_then(|at| Some((*self.junctions.get(at.checked_sub(1)?)?, at)))
                .and_then(|(before, at)| Some((before, *self.junctions.get(at)?)))
            else {
                continue;
            };
            for (arm, opens_at_a) in mouths {
                let opens_at = if *opens_at_a { arm.a() } else { arm.b() };
                if opens_at == junction
                    && arm.other_end(junction) - junction == junction - came_from
                {
                    found.insert((arm.key(), *opens_at_a), named.picture().to_string());
                }
            }
        }
        found
    }

    /// The alleys that open onto a lesson street, a street left open or the near half of a side street, each with the mouth
    /// that does.
    fn alley_mouths(&self, mouths: &[(Segment, bool)]) -> Vec<AlleyMouth> {
        let ground: OrderedSet<Cell> = self
            .streets
            .iter()
            .copied()
            .chain(self.streets_left_open())
            .map(Segment::tile_rect)
            .chain(near_halves(mouths))
            .flat_map(CellRect::cells)
            .collect();
        let mut found = Vec::new();
        for &alley in self.map.alley_lots() {
            if self.city.tile_at(alley.position) != TileType::Alley {
                continue;
            }
            let runs_up = alley.size.x < alley.size.y;
            for at_start in [true, false] {
                let mouth = alley_mouth_rect(alley, runs_up, at_start);
                let outward = match (runs_up, at_start) {
                    (true, true) => Cell::UP,
                    (true, false) => Cell::new(0, mouth.size.y),
                    (false, true) => Cell::LEFT,
                    (false, false) => Cell::new(mouth.size.x, 0),
                };
                if ground.has(&(mouth.position + outward)) {
                    found.push(AlleyMouth { alley, at_start });
                }
            }
        }
        found
    }

    /// The ground no other branch of the day's tree may use: the lesson streets, every junction's box past the first, what is
    /// left open, the park, and the near half of each side street, where its seal stands. An area that opens onto a side street
    /// is then come to along the far half, so that no seal stands on a route.
    fn kept_ground(&self, left_open: &[CellRect], mouths: &[(Segment, bool)]) -> OrderedSet<Cell> {
        let boxes = self.junctions.iter().skip(1).map(|at| self.box_of(*at));
        self.streets
            .iter()
            .map(|street| street.tile_rect())
            .chain(boxes)
            .chain(left_open.iter().copied())
            .chain([self.park_rect])
            .chain(near_halves(mouths))
            .flat_map(CellRect::cells)
            .collect()
    }

    /// The walk in pieces, in the order she walks them: her front step, the doorstep's street, each junction's box with the
    /// street that leaves it, and the end cell. Her step and the street she comes out on both begin the count, so that standing
    /// at her door is neither ahead nor wrong.
    fn units(&self, end_cell: CellRect) -> Vec<WalkUnit> {
        let mut units = Vec::new();
        let Some(&first) = self.junctions.first() else {
            return units;
        };
        let front_step = self.map.home_tile_rect();
        if front_step.has_area() {
            units.push(WalkUnit {
                rect: front_step,
                step: step_toward(self.home.tile_rect(), front_step),
                starts_after: 0,
                is_street: false,
            });
        }
        let mut walked = 0;
        let mut go_on = |rect: CellRect, step: Cell, is_street: bool| {
            units.push(WalkUnit {
                rect,
                step,
                starts_after: walked,
                is_street,
            });
            walked += match (is_street, step.x != 0) {
                (false, _) => 1,
                (true, true) => i64::from(rect.size.x),
                (true, false) => i64::from(rect.size.y),
            };
        };
        go_on(
            self.home.tile_rect(),
            first - self.home.other_end(first),
            true,
        );
        for (index, junction) in self.junctions.iter().enumerate() {
            let street = self.streets.get(index);
            let leaving =
                street.map_or(Cell::ZERO, |street| street.other_end(*junction) - *junction);
            go_on(self.box_of(*junction), leaving, false);
            if let Some(street) = street {
                go_on(street.tile_rect(), leaving, true);
            }
        }
        if end_cell.has_area() {
            go_on(end_cell, Cell::ZERO, false);
        }
        units
    }

    /// Where the walk first turns off the street she comes by. None on a walk that never turns, on one she has walked before,
    /// and where the city has no street straight on: nothing then stands ahead of her that would be the reason to turn.
    fn bend(&self) -> Option<Bend> {
        if self.remembered_park.has_area() {
            return None;
        }
        let (index, came, way_on) = self
            .junctions
            .windows(3)
            .zip(1..)
            .map(|(at, index)| (index, at[1] - at[0], at[2] - at[1]))
            .find(|(_, came, way_on)| came != way_on)?;
        let junction = self.junctions[index];
        let straight_on = self
            .map
            .street_network()
            .at_junction(junction)
            .into_iter()
            .find(|arm| {
                arm.other_end(junction) - junction == came && self.map.has_street(arm.key())
            })?;
        let near_half = near_half_of(&straight_on, straight_on.a() == junction);
        let lattice = self.map.lattice();
        let bands = lattice.sidewalk_bands(straight_on.tile_rect(), straight_on.is_horizontal());
        let past_it = self.streets.iter().zip(&self.junctions[1..]).skip(index);
        Some(Bend {
            came,
            way_on,
            corners: (0..bands.len() as i64)
                .map(|side| lattice.corner_rect(junction, straight_on.corner_at(side, junction)))
                .collect(),
            ahead: bands
                .into_iter()
                .map(|band| band.intersection(near_half))
                .collect(),
            ground: vec![self.box_of(junction), self.streets[index].tile_rect()],
            beyond: std::iter::once(self.park_rect)
                .chain(past_it.flat_map(|(street, far)| [street.tile_rect(), self.box_of(*far)]))
                .collect(),
        })
    }
}

/// The halves of side streets that the seals at their mouths stand on.
fn near_halves(mouths: &[(Segment, bool)]) -> impl Iterator<Item = CellRect> {
    mouths
        .iter()
        .map(|(street, opens_at_a)| near_half_of(street, *opens_at_a))
}

/// The half of `street` nearest one of its ends.
fn near_half_of(street: &Segment, at_a: bool) -> CellRect {
    let rect = street.tile_rect();
    if street.is_horizontal() {
        let half = rect.size.x / 2;
        let x = if at_a {
            rect.position.x
        } else {
            rect.end().x - half
        };
        CellRect::new(x, rect.position.y, half, rect.size.y)
    } else {
        let half = rect.size.y / 2;
        let y = if at_a {
            rect.position.y
        } else {
            rect.end().y - half
        };
        CellRect::new(rect.position.x, y, rect.size.x, half)
    }
}

/// The screen step from `from` to the rect `to` beside it.
fn step_toward(to: CellRect, from: CellRect) -> Cell {
    if to.position.y >= from.end().y {
        Cell::DOWN
    } else if to.end().y <= from.position.y {
        Cell::UP
    } else if to.position.x >= from.end().x {
        Cell::RIGHT
    } else {
        Cell::LEFT
    }
}

#[cfg(test)]
mod tests;
