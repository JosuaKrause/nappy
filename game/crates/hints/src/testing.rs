//! What the tests of this crate lend a watcher: a city with every street of the shipped lattice drawn by hand, what a
//! test shuts on it, events that stand where it puts them, the picture around her and the sheets.
//!
//! The street a test works on is [`Ground::street`], the one that runs right from junction (4, 4).

use crate::watcher::Ask;
use crate::{Around, frame::HintFrame, nearest_crossing::NearestCrossing, seen::SeenThings};
use base::{
    Cell, CellRect, CitySizes, GroundShape, OrderedMap, Rect, StreetId, StreetLattice, Vec2,
};
use facts::ways::tutorial_route::{Bend, LaidLessonWalk, TutorialRoute, WalkUnit};
use facts::{CityDraft, CityMap, CityNow, EventId, Today, WorldMap};
use paint::FakePictures;
use ports::{EventNow, EventSeen, LiveEvents, SeenGround};
use rows::{EventCatalogue, EventDef, PictureSizes, picture_sizes::PictureSize};
use std::{collections::BTreeSet, rc::Rc};

/// The events a test stands, each with the noise it is given: a level within a distance of its place.
#[derive(Clone, Default)]
pub(crate) struct Events {
    pub ids: Vec<EventId>,
    pub list: Vec<EventNow>,
    pub noise: Vec<(EventId, f64, f64)>,
    pub stances: Vec<(EventId, facts::BodyStance)>,
}

impl Events {
    fn find(&self, id: EventId) -> Option<&EventNow> {
        self.list.iter().find(|event| event.id == id)
    }
}

impl LiveEvents for Events {
    fn ids(&self) -> &[EventId] {
        &self.ids
    }
    fn now(&self, id: EventId) -> Option<&EventNow> {
        self.find(id)
    }
    fn seen(&self, _id: EventId) -> Option<&EventSeen> {
        None
    }
    fn bodies_on(&self, stretch: Rect) -> Vec<EventId> {
        self.list
            .iter()
            .filter(|event| {
                event
                    .solid_box
                    .is_some_and(|solid| stretch.intersects(solid))
            })
            .map(|event| event.id)
            .collect()
    }
    fn loudest_at(&self, id: EventId, place: Vec2) -> f64 {
        let Some(event) = self.find(id) else {
            return 0.0;
        };
        self.noise
            .iter()
            .find(|line| line.0 == id && event.place.distance_to(place) <= line.2)
            .map_or(0.0, |line| line.1)
    }
    fn mean_at(&self, id: EventId, place: Vec2) -> f64 {
        self.loudest_at(id, place)
    }
    fn landed(&self, _id: EventId) -> ports::Landed {
        unreachable!("no hint asks")
    }
    fn stance(&self, id: EventId) -> Option<&facts::BodyStance> {
        self.stances
            .iter()
            .find(|line| line.0 == id)
            .map(|line| &line.1)
    }
    fn ends_her_day_at(
        &self,
        _id: EventId,
        _world: &dyn WorldMap,
        _ways: &dyn ports::WayFinder,
        _her: &ports::HerNow,
    ) -> bool {
        unreachable!("no hint asks")
    }
    fn closes_on(&self, _id: EventId, _world: &dyn WorldMap, _her: &ports::HerNow) -> bool {
        unreachable!("no hint asks")
    }
    fn field_reaches(&self, _id: EventId, _at: Vec2) -> bool {
        unreachable!("no hint asks")
    }
    fn would_hold_her(&self, _at: Vec2) -> Option<EventId> {
        unreachable!("no hint asks")
    }
}

/// The junction the tests work at.
pub(crate) const JUNCTION: Cell = Cell::new(4, 4);

#[derive(Clone)]
pub(crate) struct Ground {
    pub lattice: Rc<StreetLattice>,
    pub map: CityMap,
    pub closed: BTreeSet<Cell>,
    pub fenced: BTreeSet<Cell>,
    pub today: Today,
    pub events: Events,
    pub view: SeenGround,
    pub pictures: FakePictures,
    pub sizes: PictureSizes,
    pub native: OrderedMap<String, PictureSize>,
    pub rows: EventCatalogue,
    pub route: Option<TutorialRoute>,
    pub mark: Option<Vec2>,
    pub things: SeenThings,
    pub crossings: NearestCrossing,
}

fn drawn_city(lattice: &StreetLattice, crossings: bool, square: bool, home: bool) -> CityMap {
    let size = lattice.map_tiles();
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x)
                .map(|x| {
                    let tile = Cell::new(x, y);
                    let offsets = lattice.offsets_at(tile);
                    let in_road = |offset: i32, vertical: bool| {
                        let width = lattice.streets(vertical).width() as i32;
                        let side = lattice.sidewalk() as i32;
                        offset >= side && offset < width - side
                    };
                    if home && tile == home_of(lattice) {
                        return 'H';
                    }
                    // The lesson walk's park, calm ground; and, where asked, a square right above the street.
                    if lattice
                        .block_rect(JUNCTION + Cell::new(0, -2))
                        .has_cell(tile)
                        || (square && lattice.block_rect(JUNCTION + Cell::UP).has_cell(tile))
                    {
                        return ',';
                    }
                    match (offsets.x >= 0, offsets.y >= 0) {
                        (false, false) => '#',
                        (true, false) if in_road(offsets.x, true) => '=',
                        (false, true) if in_road(offsets.y, false) => '=',
                        (true, true) => match (in_road(offsets.x, true), in_road(offsets.y, false))
                        {
                            (true, true) => '=',
                            (false, false) => '.',
                            _ if crossings => 'x',
                            _ => '=',
                        },
                        _ => '.',
                    }
                })
                .collect()
        })
        .collect();
    let lines: Vec<&str> = rows.iter().map(String::as_str).collect();
    CityDraft::drawn(lattice, &lines)
        .expect("a lattice of streets")
        .finish()
}

/// Where [`Ground::with_a_home`] has her doorstep.
pub(crate) fn home_of(lattice: &StreetLattice) -> Cell {
    lattice.block_rect(JUNCTION + Cell::RIGHT).position
}

impl Ground {
    pub fn new() -> Self {
        Self::of(true, false, false)
    }

    /// A city whose home is [`home_of`].
    pub fn with_a_home() -> Self {
        Self::of(true, false, true)
    }

    /// A city with open ground right above [`Ground::street`].
    pub fn with_a_square() -> Self {
        Self::of(true, true, false)
    }

    /// A city with no crosswalk anywhere.
    pub fn without_crossings() -> Self {
        Self::of(false, false, false)
    }

    fn of(crossings: bool, square: bool, home: bool) -> Self {
        let lattice = Rc::new(StreetLattice::new(
            &CitySizes::read(&OrderedMap::new()),
            None,
        ));
        let map = drawn_city(&lattice, crossings, square, home);
        let today = Today::new(&map);
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        Self {
            lattice,
            map,
            closed: BTreeSet::new(),
            fenced: BTreeSet::new(),
            today,
            events: Events::default(),
            view: SeenGround::around(Vec2::ZERO),
            pictures: FakePictures(Vec::new()),
            sizes: PictureSizes::default(),
            native: OrderedMap::new(),
            rows,
            route: None,
            mark: None,
            things: SeenThings::default(),
            crossings: NearestCrossing::default(),
        }
    }

    pub fn now(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    /// The street that runs right from [`JUNCTION`], and one of its two sidewalks: 0 the upper, 1 the lower.
    pub fn street(&self) -> CellRect {
        self.lattice.street_rect(JUNCTION, true)
    }

    pub fn band(&self, side: usize) -> CellRect {
        self.lattice.sidewalk_bands(self.street(), true)[side]
    }

    /// A tile of the sidewalk `side`, `along` tiles from the junction box and `lane` tiles in from its upper edge.
    pub fn tile(&self, side: usize, along: i32, lane: i32) -> Cell {
        self.band(side).position + Cell::new(along, lane)
    }

    pub fn at(&self, tile: Cell) -> Vec2 {
        self.now().tile_to_world(tile)
    }

    /// The middle of both lanes of sidewalk `side`, `along` tiles from the box.
    pub fn walk(&self, side: usize, along: i32) -> Vec2 {
        (self.at(self.tile(side, along, 0)) + self.at(self.tile(side, along, 1))) * 0.5
    }

    pub fn close(&mut self, tiles: &[Cell]) {
        self.closed.extend(tiles.iter().copied());
        self.reshut();
    }

    fn reshut(&mut self) {
        self.today.shut_as_recorded(
            self.closed.iter().copied().collect(),
            self.fenced.iter().copied().collect(),
        );
    }

    /// Looks from `at`, a picture's half extent to each side.
    pub fn look_from(&mut self, at: Vec2) {
        self.view = SeenGround::around(at);
    }

    /// Stands an event of `row` at `at`, running, drawing a square of `drawn` px there, noisy at `noise` within
    /// `within` px and solid over `solid` (a square's side, 0 for none).
    pub fn stand(&mut self, row: &Rc<EventDef>, at: Vec2, solid: f64) -> EventId {
        let id = EventId {
            seat: u32::try_from(self.events.list.len()).expect("few events") + 1,
            filling: 1,
        };
        let mut event = EventNow::standing(row, at);
        event.id = id;
        event.drawn = Rect::at(at - Vec2::new(8.0, 8.0), Vec2::new(16.0, 16.0));
        if solid > 0.0 {
            let half = Vec2::new(solid * 0.5, solid * 0.5);
            event.solid = Some((GroundShape::rect(half), Vec2::RIGHT));
            event.solid_box = Some(Rect::at(at - half, half * 2.0));
        }
        self.events.ids.push(id);
        self.events.list.push(event);
        id
    }

    pub fn noisy(&mut self, id: EventId, level: f64, within: f64) {
        self.events.noise.push((id, level, within));
    }

    /// The first row of the catalogue `matches` accepts.
    pub fn row(&self, matches: impl Fn(&EventDef) -> bool) -> Rc<EventDef> {
        Rc::clone(
            self.rows
                .all()
                .iter()
                .find(|row| matches(row))
                .expect("a row of this kind"),
        )
    }

    /// Puts `name` on the sheets at `size`, and at that size as its own.
    pub fn picture(&mut self, name: &str, size: Vec2) {
        self.pictures.0.push((name.to_owned(), size));
        let native = Cell::new(size.x() as i32, size.y() as i32);
        let drawn = CellRect::new(0, 0, native.x, native.y);
        self.native
            .insert(name.to_owned(), PictureSize { native, drawn });
        self.sizes = PictureSizes::default().with_pictures(self.native.clone());
    }

    pub fn around(&self) -> Around<'_> {
        Around {
            city: self.now(),
            events: &self.events,
            view: &self.view,
            pictures: &self.pictures,
            sizes: &self.sizes,
            route: self.route.as_ref(),
            mark: self.mark,
        }
    }

    /// Runs `question` with what a watcher is handed.
    pub fn ask<T>(&mut self, question: impl FnOnce(&mut Ask<'_, '_>) -> T) -> T {
        let mut things = std::mem::take(&mut self.things);
        let mut crossings = self.crossings;
        let around = self.around();
        let answer = question(&mut Ask {
            around: &around,
            things: &mut things,
            crossings: &mut crossings,
        });
        self.things = things;
        self.crossings = crossings;
        answer
    }

    /// The lesson walk of the tests: right to left along [`Ground::street`] to [`JUNCTION`], there up to the next
    /// junction, where its park is. With `bend` the thought to turn has its place; with `again` the walk was walked
    /// before.
    pub fn lay_route(&mut self, bend: bool, again: bool) {
        let up = JUNCTION + Cell::UP;
        let along = self.street();
        let box_here = self.lattice.box_rect(JUNCTION);
        let street_up = self.lattice.street_rect(up, false);
        let box_up = self.lattice.box_rect(up);
        let west = self.lattice.street_rect(JUNCTION + Cell::LEFT, true);
        let near_half = CellRect::new(
            west.end().x - west.size.x / 2,
            west.position.y,
            west.size.x / 2,
            west.size.y,
        );
        let ahead = self
            .lattice
            .sidewalk_bands(west, true)
            .into_iter()
            .map(|band| band.intersection(near_half))
            .collect();
        let corners = vec![
            self.lattice.corner_rect(JUNCTION, Cell::new(0, 0)),
            self.lattice.corner_rect(JUNCTION, Cell::new(0, 1)),
        ];
        let park_rect = self.lattice.block_rect(up + Cell::new(0, -1));
        let unit = |rect: CellRect, step: Cell, starts_after: i64, is_street: bool| WalkUnit {
            rect,
            step,
            starts_after,
            is_street,
        };
        let first = i64::from(along.size.x);
        let second = first + i64::from(box_here.size.y);
        let third = second + i64::from(street_up.size.y);
        let street = |junction: Cell, runs_up: bool| StreetId { junction, runs_up };
        let laid = LaidLessonWalk {
            doorstep_street: street(JUNCTION, false),
            junctions: vec![JUNCTION + Cell::RIGHT, JUNCTION, up],
            lesson_streets: vec![street(JUNCTION, false), street(up, true)],
            lessons: OrderedMap::new(),
            sides: vec![0, 0],
            also_open: Vec::new(),
            left_open: Vec::new(),
            park_block: up + Cell::new(0, -1),
            park_rect,
            park_street: None,
            remembered_park: if again {
                park_rect
            } else {
                CellRect::default()
            },
            units: vec![
                unit(along, Cell::LEFT, 0, true),
                unit(box_here, Cell::UP, first, false),
                unit(street_up, Cell::UP, second, true),
                unit(box_up, Cell::ZERO, third, false),
            ],
            slots: Vec::new(),
            bend: bend.then(|| Bend {
                came: Cell::LEFT,
                way_on: Cell::UP,
                corners,
                ahead,
                ground: vec![box_here, street_up],
                beyond: vec![park_rect, street_up, box_up],
            }),
            side_street_mouths: Vec::new(),
            alley_mouths: Vec::new(),
            named_mouths: OrderedMap::new(),
            kept_ground: std::iter::empty().collect(),
            shut_across: Default::default(),
            roads_out: Default::default(),
        };
        self.route = Some(TutorialRoute::laid(laid, &self.map));
    }
}

/// A step's frame: she stands at `position`, faces `heading`, walks.
pub(crate) fn frame(tick: u64, position: Vec2, heading: Vec2) -> HintFrame {
    HintFrame {
        tick,
        position,
        heading,
        delta: 0.1,
        walking: true,
        led: false,
        asleep: false,
    }
}
