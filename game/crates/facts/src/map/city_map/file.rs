//! A city in a file, in the form `CITY_FORM`: what the old game's recorder writes of a made city, and the same back.
//!
//! What follows from the facts is no part of the file, but for the posts: they are there to be compared, and a file whose
//! posts are not those of its precincts and squares is not read.

use super::*;
use crate::record::{
    BLOCK_LAYOUT_FORM, BLOCK_PLAN_FORM, CITY_FORM, FIXTURE_FORM, Form, NotRead, Reading, Recorded,
    STEP_FORM, bits, from_bits,
};
use base::StreetSide;

const PURPOSES: [BlockPurpose; 12] = [
    BlockPurpose::Park,
    BlockPurpose::Forest,
    BlockPurpose::QuietSquare,
    BlockPurpose::Courtyard,
    BlockPurpose::Residential,
    BlockPurpose::Commercial,
    BlockPurpose::Industrial,
    BlockPurpose::Civic,
    BlockPurpose::Requisitioned,
    BlockPurpose::BoardedUp,
    BlockPurpose::BurntOut,
    BlockPurpose::BigBuilding,
];
const CAUSES: [BlockCause; 4] = [
    BlockCause::Scheduled,
    BlockCause::Fire,
    BlockCause::Military,
    BlockCause::Taken,
];
const MONUMENTS: [Monument; 3] = [Monument::None, Monument::Statue, Monument::Fountain];
const FIXTURES: [FixtureKind; 12] = [
    FixtureKind::StreetTree,
    FixtureKind::StreetLamp,
    FixtureKind::SideLamp,
    FixtureKind::TrafficLight,
    FixtureKind::WalkLight,
    FixtureKind::Hydrant,
    FixtureKind::Mailbox,
    FixtureKind::RelayBox,
    FixtureKind::NewsBoxes,
    FixtureKind::BikeStand,
    FixtureKind::Bicycle,
    FixtureKind::Bin,
];

impl Recorded for CityMap {
    const FORM: &'static Form = &CITY_FORM;

    fn to_json(&self) -> Json {
        let facts = &self.facts;
        let door_street = facts.power_station.map(|station| station.door_street);
        let fixtures = FIXTURES
            .iter()
            .flat_map(|kind| self.fixtures().of_kind(*kind))
            .map(fixture)
            .collect();
        record(
            &CITY_FORM,
            vec![
                Json::Whole(facts.seed),
                cell(facts.size),
                Json::Text(
                    facts
                        .tiles
                        .iter()
                        .map(|byte| format!("{byte:02x}"))
                        .collect(),
                ),
                Json::Whole(facts.main_road),
                cell(facts.home_block),
                cells(facts.home_rect),
                cells(self.power_station_blocks()),
                door_street.map_or(Json::Null, street),
                cells(self.power_station_door_tiles()),
                pairs(&facts.block_plans, |at| cell(*at), plan),
                pairs(&facts.block_layouts, |at| cell(*at), layout),
                pairs(&facts.zones, |at| cell(*at), |zone| cells(*zone)),
                list(&facts.precincts, |span| {
                    list(
                        &[
                            i64::from(span.runs_up),
                            span.corridor,
                            span.from_block,
                            span.to_block,
                        ],
                        |number| Json::Whole(*number),
                    )
                }),
                Json::List(facts.absent_streets.iter().copied().map(street).collect()),
                pairs(&facts.built_over, |key| street(*key), |lot| cells(*lot)),
                list(&facts.big_buildings, |rect| cells(*rect)),
                list(&facts.building_lots, |rect| cells(*rect)),
                list(&facts.front_yards, |rect| cells(*rect)),
                list(&facts.alleys, |rect| cells(*rect)),
                list(&facts.squares, |rect| cells(*rect)),
                list(&facts.courtyards, |rect| cells(*rect)),
                list(&facts.region_of_junction, |region| {
                    Json::Whole((*region).into())
                }),
                list(&facts.region_has_calm, |calm| Json::Bool(*calm)),
                pairs(
                    &facts.boundary_wall_at_a,
                    |key| street(*key),
                    |at_a| Json::Bool(*at_a),
                ),
                Json::List(fixtures),
                Json::List(self.derived.posts.iter().copied().map(cell).collect()),
                list(&facts.diagnostics, |text| Json::Text(text.clone())),
            ],
        )
    }

    fn from_json(value: &Json, over: &Reading<'_>) -> Result<Self, NotRead> {
        Self::of_a_file(value, over.lattice, over.ground_rule)
    }
}

impl CityMap {
    /// The finished city a file's `value` holds (`CityDraft::of_a_file()`).
    pub fn of_a_file(
        value: &Json,
        lattice: &StreetLattice,
        rule: &GroundRule,
    ) -> Result<Self, NotRead> {
        CityDraft::of_a_file(value, lattice, rule).map(CityDraft::finish)
    }
}

impl CityDraft {
    /// The city a file's `value` holds, for whoever lays something on it first, an authored scene say. The tutorial's
    /// ground is made again from the main road, the seed and the home, as the generator makes it.
    ///
    /// **The file does not hold the sizes the city was made on**, so the caller has to know them and hands the `lattice`
    /// they lay out. A city of another number of tiles is refused; one whose tiles are only longer or shorter than the
    /// lattice's is read without a word, and lies in other places than it was made in.
    pub fn of_a_file(
        value: &Json,
        lattice: &StreetLattice,
        rule: &GroundRule,
    ) -> Result<Self, NotRead> {
        let read = Field {
            value,
            at: "value".to_owned(),
        };
        let size = read.field("size")?;
        if size.cell()? != lattice.map_tiles() {
            return size.fault("the lattice handed is of a city of another size");
        }
        let mut facts = CityFacts::nothing_laid(lattice.map_tiles());
        facts.seed = read.field("seed")?.whole()?;
        facts.tiles = read.field("tiles")?.tile_bytes(facts.tiles.len())?;
        facts.main_road = read.field("main_road")?.whole()?;
        facts.home_block = read.field("home_block")?.cell()?;
        facts.home_rect = read.field("home_rect")?.cells()?;
        let door_street = read.field("power_station_door_street")?;
        if *door_street.value != Json::Null {
            facts.power_station = Some(PowerStation {
                blocks: read.field("power_station")?.cells()?,
                door_street: door_street.street()?,
                door: read.field("power_station_door")?.cells()?,
            });
        }
        facts.block_plans = read.field("block_plans")?.pairs(Field::cell, Field::plan)?;
        facts.block_layouts = read
            .field("block_layouts")?
            .pairs(Field::cell, Field::layout)?;
        facts.zones = read.field("zones")?.pairs(Field::cell, Field::cells)?;
        facts.precincts = read.field("precincts")?.list(|span| {
            let [runs_up, corridor, from_block, to_block] = span.wholes()?;
            Ok(PrecinctSpan {
                runs_up: runs_up == 1,
                corridor,
                from_block,
                to_block,
            })
        })?;
        facts.absent_streets = read
            .field("absent_streets")?
            .list(Field::street)?
            .into_iter()
            .collect();
        facts.built_over = read
            .field("built_over")?
            .pairs(Field::street, Field::cells)?;
        facts.big_buildings = read.field("big_buildings")?.list(Field::cells)?;
        facts.building_lots = read.field("building_lots")?.list(Field::cells)?;
        facts.front_yards = read.field("front_yards")?.list(Field::cells)?;
        facts.alleys = read.field("alleys")?.list(Field::cells)?;
        facts.squares = read.field("squares")?.list(Field::cells)?;
        facts.courtyards = read.field("courtyards")?.list(Field::cells)?;
        facts.region_of_junction = read
            .field("region_of_junction")?
            .list(|region| Ok(region.whole()? as i32))?;
        facts.region_has_calm = read.field("region_has_calm")?.list(Field::yes_or_no)?;
        facts.boundary_wall_at_a = read
            .field("boundary_wall_at_a")?
            .pairs(Field::street, Field::yes_or_no)?;
        facts.diagnostics = read.field("diagnostics")?.list(Field::text)?;
        facts.tutorial_ground = Some(TutorialGround::for_city(
            facts.main_road,
            facts.seed,
            facts.home_block,
            lattice,
        ));
        let fixtures = read.field("fixtures")?.list(|one| one.fixture(lattice))?;
        let grid = lattice.grid();
        let mut draft = CityDraft::of_facts(facts, lattice, rule.clone());
        draft.lay_fixtures(CityFixtures::new(&fixtures, grid));
        let posts = read.field("posts")?;
        let laid: Vec<Cell> = draft.laid().post_tiles().iter().copied().collect();
        if posts.list(Field::cell)? != laid {
            return posts.fault("the posts are not those of the precincts and the squares");
        }
        Ok(draft)
    }
}

/// The fields of `form` with `values`, in its order.
fn record(form: &Form, values: Vec<Json>) -> Json {
    assert_eq!(form.fields.len(), values.len(), "every field of the form");
    Json::Record(
        form.fields
            .iter()
            .map(|field| field.name.to_owned())
            .zip(values)
            .collect(),
    )
}

fn list<T>(of: &[T], written: impl FnMut(&T) -> Json) -> Json {
    Json::List(of.iter().map(written).collect())
}

fn pairs<K: std::hash::Hash + Eq, V>(
    of: &OrderedMap<K, V>,
    key: impl Fn(&K) -> Json,
    value: impl Fn(&V) -> Json,
) -> Json {
    Json::List(
        of.iter()
            .map(|(one, other)| Json::List(vec![key(one), value(other)]))
            .collect(),
    )
}

fn cell(at: Cell) -> Json {
    list(&[at.x, at.y], |number| Json::Whole((*number).into()))
}

fn cells(rect: CellRect) -> Json {
    let (at, size) = (rect.position, rect.size);
    list(&[at.x, at.y, size.x, size.y], |number| {
        Json::Whole((*number).into())
    })
}

fn street(key: StreetId) -> Json {
    let at = key.junction;
    list(&[at.x, at.y, key.runs_up.into()], |number| {
        Json::Whole((*number).into())
    })
}

fn place(at: Vec2) -> Json {
    list(&[at.x(), at.y()], |number| bits(*number))
}

fn area(rect: Rect) -> Json {
    let (at, size) = (rect.position, rect.size);
    list(&[at.x(), at.y(), size.x(), size.y()], |number| {
        bits(*number)
    })
}

/// A value of an enum as the old enum spells it: `QuietSquare` is `QUIET_SQUARE`.
fn old_name(value: impl std::fmt::Debug) -> String {
    let mut name = String::new();
    for letter in format!("{value:?}").chars() {
        if letter.is_uppercase() && !name.is_empty() {
            name.push('_');
        }
        name.push(letter.to_ascii_uppercase());
    }
    name
}

fn plan(of: &BlockPlan) -> Json {
    let step = |step: &PlanStep| {
        record(
            &STEP_FORM,
            vec![
                Json::Text(old_name(step.becomes())),
                Json::Whole(step.earliest_day()),
                Json::Text(old_name(step.needs())),
            ],
        )
    };
    record(
        &BLOCK_PLAN_FORM,
        vec![
            list(&of.steps_in_order(), step),
            Json::Whole(of.forced_open_day()),
        ],
    )
}

fn layout(of: &BlockLayout) -> Json {
    record(
        &BLOCK_LAYOUT_FORM,
        vec![
            cells(of.open_ground()),
            cells(of.playground_rect()),
            cells(of.square_rect()),
            cells(of.alley_rect()),
            list(&of.passage_rects(), |rect| cells(*rect)),
            cells(of.monument_rect()),
            Json::Text(old_name(of.monument())),
        ],
    )
}

fn fixture(of: &Fixture) -> Json {
    record(
        &FIXTURE_FORM,
        vec![
            Json::Text(old_name(of.kind())),
            place(of.place()),
            cell(of.tile()),
            if of.is_on_a_street() {
                street(of.street())
            } else {
                Json::Null
            },
            cell(of.faces()),
            place(of.refused_extent()),
            area(of.foot()),
            area(of.hides()),
            Json::Bool(of.body().is_some()),
        ],
    )
}

/// A value in a file and the way to it.
struct Field<'a> {
    value: &'a Json,
    at: String,
}

impl<'a> Field<'a> {
    fn fault<T>(&self, why: &str) -> Result<T, NotRead> {
        Err(NotRead {
            at: self.at.clone(),
            why: why.to_owned(),
        })
    }

    fn field(&self, name: &str) -> Result<Field<'a>, NotRead> {
        match self.value.get(name) {
            Some(value) => Ok(Field {
                value,
                at: format!("{}.{name}", self.at),
            }),
            None => self.fault(&format!("it has no {name}")),
        }
    }

    fn entries(&self) -> Result<Vec<Field<'a>>, NotRead> {
        let Some(entries) = self.value.as_list() else {
            return self.fault("no list");
        };
        Ok(entries
            .iter()
            .enumerate()
            .map(|(number, value)| Field {
                value,
                at: format!("{}[{number}]", self.at),
            })
            .collect())
    }

    fn list<T>(&self, read: impl Fn(&Field<'a>) -> Result<T, NotRead>) -> Result<Vec<T>, NotRead> {
        self.entries()?.iter().map(read).collect()
    }

    fn pairs<K: std::hash::Hash + Eq, V>(
        &self,
        key: impl Fn(&Field<'a>) -> Result<K, NotRead>,
        value: impl Fn(&Field<'a>) -> Result<V, NotRead>,
    ) -> Result<OrderedMap<K, V>, NotRead> {
        self.entries()?
            .iter()
            .map(|pair| match pair.entries()?.as_slice() {
                [one, other] => Ok((key(one)?, value(other)?)),
                _ => pair.fault("no pair"),
            })
            .collect()
    }

    fn whole(&self) -> Result<i64, NotRead> {
        self.value
            .as_i64()
            .map_or_else(|| self.fault("no whole number"), Ok)
    }

    fn wholes<const N: usize>(&self) -> Result<[i64; N], NotRead> {
        self.list(Field::whole)?
            .try_into()
            .or_else(|_| self.fault(&format!("not {N} numbers")))
    }

    fn numbers<const N: usize>(&self) -> Result<[f64; N], NotRead> {
        self.list(|one| from_bits(one.value).map_or_else(|| one.fault("no bits"), Ok))?
            .try_into()
            .or_else(|_| self.fault(&format!("not {N} numbers")))
    }

    fn yes_or_no(&self) -> Result<bool, NotRead> {
        self.value
            .as_bool()
            .map_or_else(|| self.fault("neither true nor false"), Ok)
    }

    fn text(&self) -> Result<String, NotRead> {
        self.value
            .as_str()
            .map_or_else(|| self.fault("no text"), |text| Ok(text.to_owned()))
    }

    /// The one of `all` whose old name this is.
    fn named<T: Copy + std::fmt::Debug>(&self, all: &[T]) -> Result<T, NotRead> {
        let name = self.text()?;
        all.iter()
            .find(|value| old_name(**value) == name)
            .map_or_else(|| self.fault("no such name"), |value| Ok(*value))
    }

    fn cell(&self) -> Result<Cell, NotRead> {
        let [x, y] = self.wholes()?;
        Ok(Cell::new(x as i32, y as i32))
    }

    fn cells(&self) -> Result<CellRect, NotRead> {
        let [x, y, across, down] = self.wholes()?;
        Ok(CellRect::new(
            x as i32,
            y as i32,
            across as i32,
            down as i32,
        ))
    }

    fn street(&self) -> Result<StreetId, NotRead> {
        let [x, y, runs_up] = self.wholes()?;
        Ok(StreetId {
            junction: Cell::new(x as i32, y as i32),
            runs_up: runs_up == 1,
        })
    }

    fn place(&self) -> Result<Vec2, NotRead> {
        let [x, y] = self.numbers()?;
        Ok(Vec2::new(x, y))
    }

    fn area(&self) -> Result<Rect, NotRead> {
        let [x, y, across, down] = self.numbers()?;
        Ok(Rect::new(x, y, across, down))
    }

    /// `count` bytes, each the number of a tile's type.
    fn tile_bytes(&self, count: usize) -> Result<Vec<u8>, NotRead> {
        let text = self.text()?;
        if !text.is_ascii() || text.len() != count * 2 {
            return self.fault("not two digits for each tile of the city");
        }
        (0..count)
            .map(|index| {
                u8::from_str_radix(&text[index * 2..index * 2 + 2], 16)
                    .ok()
                    .filter(|byte| Tile::from_byte(*byte).is_some())
                    .map_or_else(|| self.fault("a number no type of tile has"), Ok)
            })
            .collect()
    }

    fn plan(&self) -> Result<BlockPlan, NotRead> {
        let steps = self.field("steps")?.list(|step| {
            Ok((
                step.field("purpose")?.named(&PURPOSES)?,
                step.field("from_day")?.whole()?,
                step.field("cause")?.named(&CAUSES)?,
            ))
        })?;
        let Some(((start, ..), later)) = steps.split_first() else {
            return self.fault("a plan without a first step");
        };
        let mut plan = later
            .iter()
            .fold(BlockPlan::of(*start), |plan, (purpose, day, cause)| {
                plan.then(*purpose, *day, *cause)
            });
        plan.force_open_on(self.field("forced_open_on")?.whole()?);
        Ok(plan)
    }

    fn layout(&self) -> Result<BlockLayout, NotRead> {
        let mut layout = BlockLayout::new();
        layout.carve_open_ground(self.field("open_ground")?.cells()?);
        layout.carve_playground(self.field("playground")?.cells()?);
        layout.carve_square(self.field("square")?.cells()?);
        layout.carve_alley(self.field("alley")?.cells()?);
        for passage in self.field("passages")?.list(Field::cells)? {
            layout.carve_passage(passage);
        }
        layout.carve_monument(
            self.field("monument")?.cells()?,
            self.field("monument_kind")?.named(&MONUMENTS)?,
        );
        Ok(layout)
    }

    /// A fixture, made by the maker of its kind of place: in a junction's box, on one side of a street, or in a pit.
    fn fixture(&self, lattice: &StreetLattice) -> Result<Fixture, NotRead> {
        let kind = self.field("kind")?.named(&FIXTURES)?;
        let at = self.field("place")?.place()?;
        let tile = self.field("tile")?.cell()?;
        let faces = self.field("faces")?.cell()?;
        let street = self.field("street")?;
        if *street.value == Json::Null {
            return Ok(Fixture::in_a_crossing(kind, at, tile, faces));
        }
        let key = street.street()?;
        if kind == FixtureKind::StreetTree {
            let refused = self.field("refused_extent")?.place()?;
            return Ok(Fixture::new(kind, at, tile, key, refused));
        }
        let section = lattice.streets(key.runs_up);
        let offset = section.offset_at(if key.runs_up { tile.x } else { tile.y }.into());
        let curbs = section.curb_lanes();
        let curb = curbs[usize::from(offset >= section.road_start())];
        let side = StreetSide::new(lattice, key, curb);
        Ok(Fixture::on_a_side(
            kind,
            self.field("foot")?.area()?,
            &side,
            faces,
        ))
    }
}

#[cfg(test)]
mod tests;
