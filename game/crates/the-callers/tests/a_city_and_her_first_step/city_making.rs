//! `city_generator.gd`: generate, _attempt, _build_blocks, _place_hard_blockers, _place_power_station with its undo, validation.
use base::{
    BlockCause, BlockPurpose, Cell, CellRect, GroundRule, OrderedMap, OrderedSet, Random,
    StreetKind, StreetLattice, TileType, hash, tuning,
};
use facts::*;
use ports::CityChecks;

type Purposes = OrderedMap<Cell, BlockPurpose>;
type Rects = OrderedMap<Cell, Vec<CellRect>>;

pub fn generate(
    seed: i64,
    lattice: &StreetLattice,
    rule: &GroundRule,
    checks: &dyn CityChecks,
) -> (CityDraft, String) {
    let mut last = None;
    for attempt in 0..40 {
        let draft = attempt_one(seed + attempt, lattice, rule, checks);
        let problem = validate(draft.so_far(), checks);
        if problem.is_empty() {
            return (draft, problem);
        }
        last = Some((draft, problem));
    }
    last.expect("forty were tried")
}

fn attempt_one(
    seed: i64,
    lattice: &StreetLattice,
    rule: &GroundRule,
    checks: &dyn CityChecks,
) -> CityDraft {
    let mut rng = Random::new(seed);
    let mut map = CityDraft::new(lattice, rule.clone());
    map.generated_from(seed);
    street_kinds(&mut map);
    let mut purposes: Purposes = OrderedMap::new();
    let mut rects: Rects = OrderedMap::new();
    for y in 0..tuning::CITY_BLOCKS.y {
        for x in 0..tuning::CITY_BLOCKS.x {
            let block = Cell::new(x, y);
            if let Some(purpose) = purposes.get(&block).copied() {
                rects.insert(block, build_block(&mut map, block, purpose, &mut rng));
            }
        }
    }
    map.index_posts();
    plan_arcs(&mut map, &purposes, &mut rng);
    swing_park(&mut map);
    map.repaint();
    hard_blockers(&mut map, &mut purposes, &mut rects, &mut rng, checks);
    assign_regions(&mut map, checks);
    for (block, rects) in rects.iter() {
        let _least = map.so_far().map.starting_purpose(*block);
        map.add_building_lots(rects);
    }
    // `map.lay_fixtures()` and the calm edges are the root's to finish, once a city is accepted: `Game::start()`.
    map
}

fn assign_regions(map: &mut CityDraft, checks: &dyn CityChecks) {
    let mut rng = Random::new(hash::hash_text(&format!(
        "regions:{}",
        map.so_far().map.city_seed()
    )));
    checks.assign_regions(map, &mut rng);
}

fn street_kinds(map: &mut CityDraft) {
    let mut rng = Random::new(hash::hash_text(&format!(
        "street:{}",
        map.so_far().map.city_seed()
    )));
    map.lay_main_road(rng.randi_range(3, 7));
    let ground = {
        let m = map.so_far().map;
        TutorialGround::for_city(
            m.main_road_corridor(),
            m.city_seed(),
            Cell::new(5, 5),
            m.lattice(),
        )
    };
    map.lay_tutorial(ground);
    map.add_precinct(PrecinctSpan {
        runs_up: false,
        corridor: 3,
        from_block: 1,
        to_block: 3,
    });
    map.index_posts();
}

fn build_block(
    map: &mut CityDraft,
    block: Cell,
    purpose: BlockPurpose,
    rng: &mut Random,
) -> Vec<CellRect> {
    let lot = map.so_far().map.lot_rect(block);
    let mut layout = BlockLayout::new();
    map.carve_block(block, layout.clone());
    if BlockPlan::is_calm(purpose) && purpose != BlockPurpose::Courtyard {
        layout.carve_open_ground(lot);
        map.fill_rect(lot, CityMap::open_tile_for(purpose));
        if purpose == BlockPurpose::Park {
            let _ = rng.randi_range(0, 3);
            map.carve_block(block, layout.clone());
            let playground = map
                .so_far()
                .map
                .park_layout(block)
                .map(ParkLayout::playground);
            if let Some(playground) = playground {
                layout.carve_playground(playground);
            }
            map.fill_rect(layout.playground_rect(), TileType::Playground);
        }
        if purpose == BlockPurpose::QuietSquare {
            let stands = lot.cells().all(|tile| map.so_far().map.is_walkable(tile));
            let mut own = Random::new(hash::hash_text(&format!(
                "monument:{}:{}:{}",
                map.so_far().map.city_seed(),
                block.x,
                block.y
            )));
            if stands {
                layout.carve_monument(
                    CellRect::at(lot.position + lot.size / 2, Cell::ONE),
                    if own.randf() < 0.5 {
                        Monument::Fountain
                    } else {
                        Monument::Statue
                    },
                );
            }
        }
        map.carve_block(block, layout);
        return Vec::new();
    }
    map.fill_rect(lot, TileType::Building);
    let wants = rng.randf() < 0.25;
    if wants {
        let alley = CellRect::at(lot.position, Cell::new(2, lot.size.y));
        layout.carve_alley(alley);
        map.fill_rect(alley, TileType::Alley);
        map.add_alley(alley);
    }
    map.carve_block(block, layout);
    vec![lot]
}

fn plan_arcs(map: &mut CityDraft, purposes: &Purposes, rng: &mut Random) {
    for (block, purpose) in purposes.iter() {
        let mut plan = BlockPlan::of(*purpose);
        if rng.randf() < 0.3 {
            plan = plan.then(BlockPurpose::BurntOut, 3, BlockCause::Fire);
        }
        map.plan_block(*block, plan);
    }
}

fn swing_park(map: &mut CityDraft) {
    let day = rows::resistance_steps::swing_day();
    let mut parks = Vec::new();
    {
        let map = map.so_far().map;
        for y in 0..tuning::CITY_BLOCKS.y {
            for x in 0..tuning::CITY_BLOCKS.x {
                let block = Cell::new(x, y);
                let Some(plan) = map.plans_by_block().get(&block) else {
                    continue;
                };
                let has = map
                    .layout_of(block)
                    .is_some_and(BlockLayout::has_playground);
                if plan.starting_purpose() == BlockPurpose::Park && has {
                    parks.push((
                        block,
                        plan.steps_in_order()
                            .iter()
                            .any(|s| s.becomes() == BlockPurpose::Requisitioned),
                    ));
                }
            }
        }
    }
    if parks.is_empty() {
        return;
    }
    let which = hash::hash_text(&format!("swing park:{}", map.so_far().map.city_seed()))
        .rem_euclid(parks.len() as i64);
    let (chosen, taken) = parks[which as usize];
    let Some(mut plan) = map.so_far().map.plan_of(chosen).cloned() else {
        return;
    };
    plan.force_open_on(day);
    if !taken {
        plan = plan.then(BlockPurpose::Requisitioned, day, BlockCause::Taken);
    }
    map.plan_block(chosen, plan);
}

fn hard_blockers(
    map: &mut CityDraft,
    purposes: &mut Purposes,
    rects: &mut Rects,
    rng: &mut Random,
    checks: &dyn CityChecks,
) {
    let home = *map.so_far().map.home_street();
    let areas = map.so_far().calm_areas();
    if areas.is_empty() {
        return;
    }
    let reference = checks.runs_routes(map.so_far());
    let mut calm: OrderedSet<Cell> = OrderedSet::new();
    for anchor in map.so_far().today.calm_blocks_now() {
        for block in map.so_far().map.lot_blocks(*anchor).cells() {
            calm.insert(block);
        }
    }
    let wanted = rng.randi_range(1, 3);
    let mut made = 0;
    for segment in dead_ends(map.so_far(), &home, &reference, &calm, rng) {
        if made >= wanted {
            break;
        }
        map.mark_street_absent(segment.key());
        if calm_survives(map.so_far(), &home, &areas) {
            let wall = wall_off(map, &segment, rng);
            map.record_built_over(segment.key(), wall);
            made += 1;
        } else {
            map.restore_street(segment.key());
        }
    }
    let pool = vec![CellRect::new(2, 2, 2, 1)];
    power_station(map, purposes, rects, &home, &areas, &pool, checks);
}

fn dead_ends(
    city: CityNow<'_>,
    home: &Segment,
    reference: &RouteTree,
    calm: &OrderedSet<Cell>,
    rng: &mut Random,
) -> Vec<Segment> {
    let mut pool = Vec::new();
    for segment in city.map.street_network().segments() {
        let key = segment.key();
        if !city.map.has_street(key)
            || key == home.key()
            || reference.is_on_the_tree(key)
            || calm.has(&key.junction)
        {
            continue;
        }
        if city
            .map
            .tutorial_ground()
            .is_some_and(|ground| ground.marks(key))
        {
            continue;
        }
        let rect = segment.tile_rect();
        if city
            .map
            .street_kind_at(!segment.is_horizontal(), rect.position + rect.size / 2)
            != StreetKind::Ordinary
        {
            continue;
        }
        pool.push(*segment);
    }
    for i in (1..pool.len()).rev() {
        let j = rng.randi_range(0, i as i64);
        pool.swap(i, j as usize);
    }
    pool
}

fn calm_survives(city: CityNow<'_>, home: &Segment, areas: &[CalmArea]) -> bool {
    let blocked = city.blocked_segments(&OrderedSet::new());
    areas.iter().all(|area| {
        city.map
            .street_network()
            .route_count(home, &area.access, &blocked, 1)
            >= 1
    })
}

fn wall_off(map: &mut CityDraft, segment: &Segment, rng: &mut Random) -> CellRect {
    let wall = segment.mouth_rect(rng.randf() < 0.5);
    let _least = map.so_far().map.least_building_rows();
    map.fill_rect(wall, TileType::Building);
    map.add_building_lot(wall);
    // _seal_stub_crossings
    for tile in map.so_far().map.rect_tiles(wall.grow(1)) {
        if map.so_far().tile_at(tile) == TileType::Crossing {
            map.set_tile(tile, TileType::Sidewalk);
        }
    }
    wall
}

struct Undo {
    tiles: Vec<u8>,
    blocks: Vec<(Cell, BlockPurpose, BlockPlan, BlockLayout, Vec<CellRect>)>,
}
impl Undo {
    fn of(map: &CityDraft, purposes: &Purposes, rects: &Rects, pair: CellRect) -> Self {
        let now = map.so_far().map;
        let one = |block: Cell| {
            Some((
                block,
                *purposes.get(&block)?,
                now.plan_of(block)?.clone(),
                now.layout_of(block)?.clone(),
                rects.get(&block)?.clone(),
            ))
        };
        Self {
            tiles: map.tiles_snapshot(),
            blocks: pair.cells().filter_map(one).collect(),
        }
    }
    fn restore(
        self,
        map: &mut CityDraft,
        purposes: &mut Purposes,
        rects: &mut Rects,
        between: &Segment,
    ) {
        map.restore_tiles(&self.tiles);
        for (block, purpose, plan, layout, was) in self.blocks {
            purposes.insert(block, purpose);
            map.plan_block(block, plan);
            map.carve_block(block, layout);
            rects.insert(block, was);
        }
        map.drop_last_big_building();
        map.forget_built_over(between.key());
        map.restore_street(between.key());
    }
}

fn power_station(
    map: &mut CityDraft,
    purposes: &mut Purposes,
    rects: &mut Rects,
    home: &Segment,
    areas: &[CalmArea],
    pool: &[CellRect],
    checks: &dyn CityChecks,
) {
    for pair in pool {
        let far = pair.position + pair.size - Cell::ONE;
        let Some(between) = map
            .so_far()
            .map
            .street_network()
            .beside_block(far, BlockSide::West)
            .copied()
        else {
            continue;
        };
        map.mark_street_absent(between.key());
        if !calm_survives(map.so_far(), home, areas) {
            map.restore_street(between.key());
            continue;
        }
        let before = Undo::of(map, purposes, rects, *pair);
        for block in pair.cells() {
            purposes.insert(block, BlockPurpose::BigBuilding);
            map.plan_block(block, BlockPlan::of(BlockPurpose::BigBuilding));
            map.carve_block(block, BlockLayout::new());
            rects.insert(block, Vec::new());
        }
        map.add_big_building(*pair);
        let mass = map.so_far().map.lattice().blocks_rect(*pair);
        map.fill_rect(mass, TileType::Building);
        rects.insert(pair.position, vec![mass]);
        map.record_built_over(between.key(), between.tile_rect());
        assign_regions(map, checks);
        let home_region = map.so_far().map.home_region();
        for block in pair.cells() {
            let now = map.so_far().map;
            let Some(street) = now
                .street_network()
                .beside_block(block, BlockSide::South)
                .copied()
            else {
                continue;
            };
            if now.ground_region_of(&street) == Some(home_region) {
                continue;
            }
            map.record_power_station(*pair, street.key(), CellRect::at(block, Cell::ONE));
            return;
        }
        before.restore(map, purposes, rects, &between);
    }
}

fn validate(city: CityNow<'_>, checks: &dyn CityChecks) -> String {
    let map = city.map;
    if !map.home_tile_rect().has_area() {
        return "no home was placed".to_owned();
    }
    for yard in map.front_yard_lots() {
        if map.rect_tiles(*yard).iter().any(|t| map.is_walkable(*t))
            || map.building_lots().iter().any(|l| l.intersects(*yard))
        {
            return format!("front yard {yard:?}");
        }
    }
    let lasting = map
        .blocks_with_plans()
        .iter()
        .filter(|b| map.plan_of(**b).is_some_and(BlockPlan::stays_calm))
        .count();
    if lasting < 3 {
        return "calm".to_owned();
    }
    let field = city.walk_field(map.home_tile(), &OrderedSet::new());
    let reached = field.iter().filter(|far| **far >= 0).count();
    let standable = city.walk_tiles().iter().enumerate().count() - map.post_tiles().len();
    if reached != standable {
        return format!("{} cut off", standable - reached);
    }
    let from_calm = city.walk_field_from(&city.calm_tiles(), &OrderedSet::new());
    if map.distance_at(&from_calm, map.home_tile_rect().position) < 20 {
        return "home is near".to_owned();
    }
    if let Some(ground) = map.tutorial_ground() {
        for walk in ground.walks() {
            let Some(route) = checks.lesson_route(city, &walk) else {
                return "its route has a street missing".to_owned();
            };
            if !route.reaches_a_second_area(city) {
                return "no other calm area".to_owned();
            }
        }
    }
    String::new()
}
