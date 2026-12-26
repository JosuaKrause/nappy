//! What is asked of a day's routes, of the ground they grew on, of a lesson day's walk and of a region's wall: the other
//! half of `game/recordings/facts/routes_questions.gd`, function by function.

use crate::asking::{Answers, Inputs};
use base::{Cell, CellRect, FrontPlaces, GroundShape, OrderedSet, StreetId, Vec2};
use facts::{
    CityMap, CityNow, Corridor, EventPlan, ReachabilityGrid, RouteTree, TutorialRoute,
    alley_mouth_body_reach, alley_mouth_wall, lights_in_a_wall, place_hard_on, sealed_draft,
    sealed_variant,
};
use rows::{EventCatalogue, EventDef, tutorial_lessons::Lesson};
use std::rc::Rc;

/// The lessons in the order of their numbers.
const LESSONS: [Lesson; 7] = [
    Lesson::AShutSidewalk,
    Lesson::NoiseWithLessRoom,
    Lesson::CrossingWithCars,
    Lesson::CrossingWithNoVan,
    Lesson::TimingTheYeller,
    Lesson::APinchOnHerSidewalk,
    Lesson::CrossingInTraffic,
];

/// What every question is asked over.
pub struct City<'a> {
    map: &'a CityMap,
    rows: EventCatalogue,
}

/// Many answers as one number that each of them, and the order they come in, goes into.
fn sum(sum: i64, answer: i64) -> i64 {
    sum.wrapping_mul(1_099_511_628_211)
        .wrapping_add(answer)
        .wrapping_add(1)
}

fn cell_sum(so_far: i64, cell: Cell) -> i64 {
    sum(sum(so_far, cell.x.into()), cell.y.into())
}

fn cells<'a>(o: &mut Answers, cells: impl IntoIterator<Item = &'a Cell>) {
    let (mut count, mut all) = (0, 0);
    for cell in cells {
        count += 1;
        all = cell_sum(all, *cell);
    }
    o.whole(count);
    o.whole(all);
}

fn rect(o: &mut Answers, rect: CellRect) {
    o.cell(rect.position);
    o.cell(rect.size);
}

fn rects(o: &mut Answers, all: &[CellRect]) {
    o.whole(all.len() as i64);
    for one in all {
        rect(o, *one);
    }
}

fn key(o: &mut Answers, key: StreetId) {
    o.cell(key.junction);
    o.whole(key.runs_up.into());
}

fn keys<'a>(o: &mut Answers, all: impl ExactSizeIterator<Item = &'a StreetId>) {
    o.whole(all.len() as i64);
    for one in all {
        key(o, *one);
    }
}

fn heading(i: &mut Inputs) -> Vec2 {
    let way = i.whole(0, 5) as usize;
    if let Some(way) = [Vec2::RIGHT, Vec2::LEFT, Vec2::UP, Vec2::DOWN].get(way) {
        return *way;
    }
    let x = i.between(-1.0, 1.0);
    Vec2::new(x, i.between(-1.0, 1.0))
}

fn plan(o: &mut Answers, plan: &EventPlan) {
    let row = plan.row();
    o.text(row.id());
    o.whole(row.sidewalk_lane() as i64);
    o.whole(row.look().guard_sides().len() as i64);
    o.place(plan.placed_at());
    o.place(plan.faces());
    o.number(plan.obstructs_within());
    for disc in plan.body_ground().as_discs() {
        o.number(disc.middle.x());
        o.number(disc.middle.y());
        o.number(disc.radius());
    }
    o.rect(plan.body_ground().bounds(0.0));
    o.rect(plan.shut_ground().bounds(0.0));
}

impl<'a> City<'a> {
    pub fn new(map: &'a CityMap, rows: EventCatalogue) -> Self {
        Self { map, rows }
    }

    /// Each tile, a tile round the map's edge too, row by row.
    fn row_of_tiles(&self) -> impl Iterator<Item = impl Iterator<Item = Cell>> {
        let size = self.map.size_in_tiles();
        (-1..=size.y).map(move |y| (-1..=size.x).map(move |x| Cell::new(x, y)))
    }

    fn by_rows(&self, o: &mut Answers, answer: impl Fn(Cell) -> i64) {
        for row in self.row_of_tiles() {
            o.whole(row.fold(0, |all, tile| sum(all, answer(tile))));
        }
    }

    fn yes_by_rows(&self, o: &mut Answers, answer: impl Fn(Cell) -> bool) {
        self.by_rows(o, |tile| answer(tile).into());
    }

    fn in_all(&self, o: &mut Answers, answer: impl Fn(Cell) -> bool) {
        let tiles = self.row_of_tiles().flatten();
        o.whole(tiles.fold(0, |all, tile| sum(all, answer(tile).into())));
    }

    fn tile(&self, i: &mut Inputs) -> Cell {
        let size = self.map.size_in_tiles();
        let x = i.whole(-2, i64::from(size.x) + 1) as i32;
        Cell::new(x, i.whole(-2, i64::from(size.y) + 1) as i32)
    }

    fn place_on(&self, i: &mut Inputs, tile: Cell) -> Vec2 {
        let rect = self.map.grid().rect_of(CellRect::at(tile, Cell::ONE));
        let x = i.share();
        rect.position + rect.size * Vec2::new(x * 0.999, i.share() * 0.999)
    }

    pub fn whole_grid(&self, o: &mut Answers, grid: &ReachabilityGrid) {
        o.whole(grid.node_count());
        self.by_rows(o, |tile| grid.node_at(tile));
        let (mut all_cells, mut tiles, mut edges) = (0, 0, 0);
        for node in 0..grid.node_count() {
            all_cells = cell_sum(all_cells, grid.cell_of(node));
            tiles = cell_sum(tiles, grid.any_tile_of(node));
            for pair in grid.neighbors(node) {
                edges = cell_sum(cell_sum(sum(edges, pair.neighbor), pair.here), pair.there);
            }
        }
        o.whole(all_cells);
        o.whole(tiles);
        o.whole(edges);
    }

    pub fn flood(&self, i: &mut Inputs, o: &mut Answers, grid: &ReachabilityGrid) {
        let doorstep = self.map.doorstep_world_position();
        let mut sources = vec![self.map.grid().tile_at(doorstep)];
        for _ in 0..i.whole(0, 2) {
            sources.push(self.tile(i));
        }
        if i.whole(0, 3) == 0 {
            sources.remove(0);
        }
        let mut blocked = OrderedSet::new();
        for _ in 0..i.whole(0, 60) {
            let at = self.tile(i);
            for tile in CellRect::at(at, i.cell(1, 7)).cells() {
                blocked.insert(tile);
            }
        }
        let mut flood = grid.begin_flood(&sources, &blocked);
        let mut steps = 0;
        while !flood.is_done() {
            flood.advance(grid);
            steps += 1;
        }
        o.whole(steps);
        self.in_all(o, |tile| grid.reaches(tile, flood.reached()));
        let whole = grid.flood(&sources, &blocked);
        self.in_all(o, |tile| grid.reaches(tile, &whole));
    }

    pub fn tree(&self, o: &mut Answers, tree: &RouteTree, grid: &ReachabilityGrid) {
        cells(o, &tree.cells());
        for segment in self.map.street_network().segments() {
            o.yes(tree.is_on_the_tree(segment.key()));
            o.yes(tree.walks_the_street(segment));
        }
        for alley in self.map.alley_lots() {
            o.yes(tree.reaches_the_alley(self.map, *alley));
        }
        cells(o, tree.end_tiles().iter());
        let mut held = OrderedSet::new();
        let nodes = tree.found().branches_of_node.keys();
        let count = nodes.len();
        for node in nodes {
            // How `RouteTree` tells a node a route runs through from one it only ends at.
            o.yes(!tree.end_tiles().has(&grid.any_tile_of(*node)));
            held.insert(grid.cell_of(*node));
        }
        o.whole((count - held.len()) as i64);
        o.place(tree.start());
        cells(o, &tree.junctions());
        keys(o, tree.rim().iter());
        let mut depths = 0;
        for (node, depth) in tree.node_depths().iter() {
            depths = sum(sum(depths, *node), *depth);
        }
        o.whole(depths);
        let by_street = tree.segment_depths();
        keys(o, by_street.keys());
        for depth in by_street.values() {
            o.whole(*depth);
        }
        keys(o, tree.gaps().iter());
    }

    pub fn tree_by_rows(&self, o: &mut Answers, tree: &RouteTree) {
        self.yes_by_rows(o, |tile| tree.carries_a_route(tile));
        self.yes_by_rows(o, |tile| tree.marks_the_curb_at(tile));
        self.by_rows(o, |tile| tree.branches_on(tile).into_iter().fold(0, sum));
    }

    pub fn ahead(&self, i: &mut Inputs, o: &mut Answers, tree: &RouteTree) {
        let anywhere = self.tile(i);
        let mut at = self.place_on(i, anywhere);
        if !tree.branches().is_empty() && i.whole(0, 7) > 0 {
            let branch = i.one_of(tree.branches());
            let route = i.one_of(&branch.routes);
            let rect = self.map.route_cells().rect_of(i.one_of(&route));
            let along = Cell::new(i.whole(0, i64::from(rect.size.x) - 1) as i32, 0);
            at = self.place_on(i, rect.position + along);
        }
        let heading = heading(i);
        let limit = if i.whole(0, 3) > 0 {
            i.between(0.0, 2500.0)
        } else {
            f64::INFINITY
        };
        let ahead = tree.cells_ahead(at, heading, limit);
        o.whole(ahead.len() as i64);
        for (cell, distance) in ahead.iter() {
            o.cell(*cell);
            o.number(*distance);
        }
        for _ in 0..4 {
            let beside = self.map.grid().tile_at(at) + i.cell(-12, 12);
            let there = self.place_on(i, beside);
            o.yes(tree.is_ahead(at, heading, there));
            let cell = self
                .map
                .route_cells()
                .cell_of(self.map.grid().tile_at(there));
            o.place(tree.cell_center(cell));
        }
    }

    pub fn whole_corridor(&self, o: &mut Answers, corridor: &Corridor) {
        self.by_rows(o, |tile| corridor.depth(tile));
        self.yes_by_rows(o, |tile| corridor.carries_a_route(tile));
        self.yes_by_rows(o, |tile| corridor.is_in_a_gap(tile));
        cells(o, corridor.route_junctions());
        for segment in self.map.street_network().segments() {
            o.whole(corridor.view_of(segment) as i64);
        }
        for walked in corridor.walked_sidewalks() {
            key(o, walked.street);
            rect(o, walked.tiles);
            o.rect(walked.ground);
        }
    }

    pub fn view(&self, i: &mut Inputs, o: &mut Answers, corridor: &Corridor) {
        let at = self.tile(i);
        let ground = CellRect::at(at, i.cell(0, 9));
        o.whole(corridor.view_of_ground(ground) as i64);
    }

    pub fn whole_walk(&self, o: &mut Answers, now: CityNow<'_>, walk: &TutorialRoute) {
        o.cell(walk.park_block());
        key(o, walk.doorstep_street());
        cells(o, &walk.junctions());
        cells(o, walk.ground().iter());
        cells(o, walk.kept_ground().iter());
        cells(o, walk.line_ground().iter());
        cells(o, walk.corners_of_the_line().iter());
        cells(o, &walk.remembered_park_junction());
        rects(o, &walk.units_past_the_first_block());
        rects(o, &walk.left_open_units());
        rects(o, &walk.ground_where_the_cars_come_in());
        rects(o, &walk.ground_where_a_car_waits_for_her());
        rects(o, &walk.ground_before_the_crossing_with_cars());
        rects(o, &walk.ground_over_the_crossing_with_cars());
        let crossed = walk.street_crossed_with_cars();
        o.yes(crossed.is_some());
        if let Some(crossed) = crossed {
            key(o, crossed);
        }
        rects(o, &walk.quiet_ground());
        rect(o, walk.remembered_park());
        o.yes(walk.is_walked_again());
        o.yes(walk.reaches_a_second_area(now));
        for block in CellRect::new(-1, -1, 13, 13).cells() {
            o.yes(walk.has_its_park_among(&[block]));
        }
        for segment in self.map.street_network().segments() {
            o.cell(walk.arrives_at(segment));
            rect(o, walk.line_sidewalk(segment));
            rect(o, walk.far_sidewalk(segment));
            o.yes(walk.leaves_open(segment));
        }
        self.by_rows(o, |tile| walk.steps_along(tile));
        self.yes_by_rows(o, |tile| walk.runs_over(tile));
        self.by_rows(o, |tile| cell_sum(0, walk.way_on(tile)));
        self.by_rows(o, |tile| cell_sum(0, walk.way_to_park(tile)));
        self.yes_by_rows(o, |tile| walk.is_beside_its_park(tile));
        self.yes_by_rows(o, |tile| walk.touches_its_park(tile));
        self.yes_by_rows(o, |tile| walk.has_in_its_park(now, tile));
        self.by_rows(o, |tile| walk.place_at(now, tile) as i64);
        for lesson in &LESSONS {
            self.in_all(o, |tile| walk.is_on_lesson(lesson, tile));
            self.in_all(o, |tile| walk.is_coming_to_lesson(lesson, tile, false));
            self.in_all(o, |tile| walk.is_coming_to_lesson(lesson, tile, true));
            self.in_all(o, |tile| walk.lies_toward_the_park(lesson, tile));
        }
        o.yes(walk.bend().is_some());
        if let Some(bend) = walk.bend() {
            o.cell(bend.came_by());
            o.cell(bend.way_on());
            rects(o, &bend.sidewalks_ahead());
            self.yes_by_rows(o, |tile| bend.is_past(tile));
            self.by_rows(o, |tile| bend.corner_at(tile));
            self.yes_by_rows(o, |tile| bend.has_the_way_on_from(tile));
        }
    }

    pub fn walk(&self, i: &mut Inputs, o: &mut Answers, walk: &TutorialRoute) {
        let ground: Vec<Cell> = walk.ground().iter().copied().collect();
        let tile = i.one_of(&ground);
        let at = self.place_on(i, tile);
        o.place(walk.facing_from(at));
        let heading = heading(i);
        for lesson in &LESSONS {
            o.yes(walk.has_turned_onto_lesson(lesson, tile, heading));
            o.places(&walk.way_toward_her_along(lesson, at, i.yes()));
        }
    }

    pub fn wall(&self, i: &mut Inputs, o: &mut Answers, now: CityNow<'_>) {
        let rows: Vec<&Rc<EventDef>> = self
            .rows
            .all()
            .iter()
            .filter(|row| {
                row.body().obstructs_within() > 0.0 && !row.ends_the_day() && !row.detains_her()
            })
            .collect();
        let segment = i.one_of(&self.map.street_segments());
        key(o, segment.key());
        let mut doors = (i.whole(0, 3) > 0).then(FrontPlaces::default);
        let street = self.map.grid().rect_of(segment.tile_rect());
        for _ in 0..i.whole(0, 9) {
            let x = i.between(street.position.x(), street.end().x());
            if let Some(doors) = &mut doors {
                doors.add(Vec2::new(x, street.position.y()));
            }
        }
        let other = i.one_of(&rows).id();
        for id in ["roadblock", other] {
            for at_a in [true, false] {
                let wall = place_hard_on(&self.rows, now, &segment, id, at_a, doors.as_ref());
                o.whole(wall.len() as i64);
                for body in &wall {
                    plan(o, body);
                }
                o.places(&lights_in_a_wall(now, &segment, &wall));
            }
        }
    }

    pub fn alley_wall(&self, i: &mut Inputs, o: &mut Answers) {
        let all = self.rows.all();
        let filling: Vec<&Rc<EventDef>> = all
            .iter()
            .filter(|row| !row.body().fills_as().is_empty())
            .collect();
        let alley = i.one_of(self.map.alley_lots());
        let vertical = alley.size.x < alley.size.y;
        let reach = alley_mouth_body_reach(self.map.lattice(), vertical);
        o.number(reach);
        let roadblock = self.rows.by_id("roadblock").expect("a region's wall");
        let mut draft = sealed_draft(&roadblock, true);
        draft.body = roadblock.body().reshaped(GroundShape::point(reach));
        let mut doors = Vec::new();
        let middle = self.map.grid().rect_of(alley).center();
        for _ in 0..i.whole(0, 3) {
            let row = i.one_of(all);
            let along = i.between(-200.0, 200.0);
            let across = i.between(-60.0, 60.0);
            let away = if vertical {
                Vec2::new(across, along)
            } else {
                Vec2::new(along, across)
            };
            doors.push(EventPlan::new(&row, middle + away, &[]));
        }
        for row in [&draft.build(), i.one_of(&filling)] {
            for at_start in [true, false] {
                let wall = alley_mouth_wall(self.map, alley, vertical, at_start, row, &doors);
                plan(o, &wall);
            }
        }
    }

    pub fn sealed_rows(&self, o: &mut Answers) {
        for row in self.rows.all() {
            for at_the_curb in [true, false] {
                let sealed = sealed_variant(row, at_the_curb);
                o.text(sealed.id());
                o.whole(sealed.sidewalk_lane() as i64);
                let after = [sealed.leaves_behind(), sealed.scar_id(), sealed.calls_in()];
                o.text(&after.concat());
                o.number(sealed.body().obstructs_within());
            }
        }
    }
}
