//! Replaces `src/ground_shape.gd`.

use crate::angles::{PI, TAU, cos, sin};
use crate::floats::{clampf, is_zero_approx, maxf, minf};
use crate::polygons::{closest_between_segments, convex_hull};
use crate::{Cell, CellRect, Rect, TileGrid, Vec2, field};

/// Which of the three kinds this shape is. A point and a segment could still be told apart by its half-length
/// being positive, the way this file did before the rectangle existed, but a rectangle needs its own tag —
/// nothing about its half extents alone says "this is the one in use" the way a positive half-length does for a
/// segment.
#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash)]
enum Kind {
    Point,
    Segment,
    Rect,
}

/// The fixed rounding a spread-drawn or stationary-vehicle row's segment carries, whatever its own reach — see
/// `band()`. **Both halves of why 24, together**: a 48px-thick band on the middle of a pavement of 72px or 80px
/// leaves 12px or 16px a side, under the 28px she is wide (`tuning::PLAYER_BODY_RADIUS`), so every pavement a
/// band blocks today stays blocked; and a capsule of a given reach lies entirely inside the disc of the same
/// reach it replaces (a capsule's every point is within `reach()` of its own centre, same as a circle's), so
/// every reachability guarantee stated over `obstructs_within()` as a disc radius holds for the capsule by
/// inclusion.
pub const BAND_RADIUS: f64 = 24.0;

/// The ground-plane squash every point contact shadow in the game already draws with: the oblique view's own
/// foreshortening of a shadow lying flat on the ground, not a per-object choice — a point's ellipse is `radius`
/// wide and `radius * SHADOW_SQUASH` tall.
pub const SHADOW_SQUASH: f64 = 0.4;

pub(crate) const ELLIPSE_SAMPLES: i64 = 28;

/// Half a pixel: below this every sample of the outline rounds onto the same point.
pub const MIN_DRAWN_SHADOW_RADIUS: f64 = 0.5;

/// How far a point-shaped vehicle's two wheel pairs stand from its centre, and how far each reaches to either
/// side, as a share of its radius. A point has no spine to put an axle at either end of, and its radius is its
/// reach every way at once, longer than the vehicle is wide: 0.6 puts the parked delivery van's two pairs (22px
/// radius) 13px either side of its centre, where its side view draws its tyres, and the army truck's (26px)
/// 16px either side, between its front axle and its rear pair.
pub const POINT_WHEEL_SHARE: f64 = 0.6;

/// How far each wheel pair's oval reaches along the vehicle, as a share of the smaller of how far the pair
/// stands from the vehicle's centre and how far it reaches to either side: under one, so the two ovals never
/// meet and read as two patches of ground under two pairs of tyres rather than one slab under the body — the
/// crowd car's reach 6.6px either side of its axle, a little more than its tyres' 5px radius.
pub const WHEEL_OVAL_SHARE: f64 = 0.6;

/// How far behind the nearer wheel pair the other is drawn, as a share of how far behind it the ground puts it.
/// The vehicle pictures foreshorten what lies behind: a diagonal view draws its far tyre about 0.6 of the
/// ground's distance above its near one (the crowd car's 8px where the ground has 15.6px, the parked van's 10px
/// where it has 18.6px), and a far pair laid at its full distance stands clear of the body beside the roof. End
/// on, the far pair is under the body either way.
pub const WHEEL_DEPTH: f64 = 0.6;

/// How many samples a side each pixel of the baked picture is covered by: 16 samples a pixel, so the edge's
/// coverage steps are finer than the alpha `palette::SHADOW` draws them at.
#[cfg_attr(
    not(test),
    expect(dead_code, reason = "who draws the shadows' picture is another part")
)]
pub(crate) const PICTURE_SUPERSAMPLES: i64 = 4;

/// One ground-plane shape for an object, independent of its picture — the datum the shadow and the collision
/// body are both derived from. See docs/TODO.md, M61, "one shape per object", and docs/EVENTS.md, "Solid things
/// are solid".
///
/// A shape is a **spine** plus a **radius**: the spine is either a point or a segment of half-length along
/// local +X, and the radius is the rounding around it. That gives a disc (point spine) and a capsule (segment
/// spine). **A third kind, a rectangle, is a building's footprint and a parked vehicle's**
/// (`BodySpec::vehicle()`) — its half extents, a box in the object's own frame. Every other obstructing thing
/// reduces to a point or a band, which is why `band()` below hands out only those two. There is no polygon.
///
/// **The excitement field is the Minkowski sum of this datum and a kernel** — `field_distance()` and
/// `field_outline()` below, read by an event's field (`EventInstance::field_at()`), a crowd body's
/// (`CrowdExcitement`) and the debug view's fields layer. A disc kernel for a stationary body
/// (`distance_to_spine()`, the ordinary case) and an ellipse for a moving one (`eccentric_distance()`,
/// eccentricity from speed) are the only two kernels built: nobody computes the general capsule-and-ellipse
/// sum, because every emitting segment row in the catalogue is stationary but one, and that one — the patrol
/// car — is priced as the point at its centre while it moves, its body lying inside its own field's core. See
/// docs/EVENTS.md, "The emission model".
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct GroundShape {
    /// Starts as `Kind::Point`.
    kind: Kind,
    /// The spine's half-length along local +X. Zero for a point or a rectangle. Starts as `0.0`.
    half_length: f64,
    /// The rounding around the spine — the shape's half-thickness perpendicular to it. Zero for a rectangle,
    /// whose own half-thickness is the smaller of its half extents. Starts as `0.0`.
    radius: f64,
    /// Half-width and half-depth of a rectangle, in the object's own frame, local X by local Y. Zero for a
    /// point or a segment. Starts as `Vec2::ZERO`.
    half_extents: Vec2,
}

impl GroundShape {
    /// Whether this is a rectangle (a building's lot), which lies its own frame rather than a spine.
    pub fn is_rect(&self) -> bool {
        self.kind == Kind::Rect
    }

    /// Whether this is a segment: a spine with a rounding around it (a band, a fence, a car).
    pub fn is_segment(&self) -> bool {
        self.kind == Kind::Segment
    }

    /// The spine's half-length (zero for a point or a rectangle).
    pub fn spine_half_length(&self) -> f64 {
        self.half_length
    }

    /// The rounding around the spine, the half-thickness across it (zero for a rectangle).
    pub fn rounding_radius(&self) -> f64 {
        self.radius
    }

    /// A rectangle's half-width and half-depth in its own frame (zero for a point or a segment).
    pub fn rect_half_extents(&self) -> Vec2 {
        self.half_extents
    }

    pub fn new(half_length_in: f64, radius_in: f64) -> Self {
        Self {
            kind: Kind::Point,
            half_length: half_length_in,
            radius: radius_in,
            half_extents: Vec2::ZERO,
        }
    }

    /// A point shape: the disc every stationary point object in the game already draws and collides as.
    pub fn point(radius_in: f64) -> Self {
        Self::new(0.0, radius_in)
    }

    /// A segment shape: a spine of `half_length_in` along local +X, rounded by `radius_in` — the capsule a
    /// spread-drawn row or a wide vehicle reduces to.
    pub fn segment(half_length_in: f64, radius_in: f64) -> Self {
        Self {
            kind: Kind::Segment,
            ..Self::new(half_length_in, radius_in)
        }
    }

    /// A rectangle shape: `half_extents_in` in the object's own frame — the footprint of a building
    /// (`Building`) or of a vehicle (`VehicleFootprint::shape()`), halved.
    pub fn rect(half_extents_in: Vec2) -> Self {
        Self {
            kind: Kind::Rect,
            half_extents: half_extents_in,
            ..Self::new(0.0, 0.0)
        }
    }

    /// The shape a row whose silhouette's total reach along its own long axis is `reach` reduces to: a segment
    /// of `BAND_RADIUS` rounding once there is enough of it to have a spine at all, and otherwise simply a
    /// point of `reach` — "nothing changes" for a row too narrow to be a band in the first place. See
    /// `BAND_RADIUS` for why 24 is the fixed rounding rather than a per-row number.
    pub fn band(reach: f64) -> Self {
        if reach > BAND_RADIUS {
            Self::segment(reach - BAND_RADIUS, BAND_RADIUS)
        } else {
            Self::point(reach)
        }
    }

    /// The furthest any point of the shape lies from its own origin — the worst axis a planner has to clear,
    /// and the number every disc-shaped guarantee in the game (`obstructs_within()`, a lethal radius, a park's
    /// obstruction allowance) is stated over. A rectangle's is its half-diagonal, the corner rather than an
    /// edge.
    pub fn reach(&self) -> f64 {
        if self.is_rect() {
            self.half_extents.length()
        } else {
            self.half_length + self.radius
        }
    }

    /// Every tile of the lattice this shape's own body stands on when it is placed at `at` in world space,
    /// lying along `axis` — turned into the tiles `CityMap::obstructed_tiles` records so the crowd can ask
    /// about a body it cannot see.
    ///
    /// **A tile is in when the body covers the middle of it, and the middle is the whole of the rule.** A
    /// walker goes down a lane a tile wide, `CrowdLanes::SIDEWALK_LANE_SPREAD` (8px) either side of its middle,
    /// so a tile whose centre the body leaves clear still has a line down it to walk, and a tile whose centre
    /// it covers has none — which is exactly the question a walker asks of this record. A car's lane may be
    /// wider than a tile and is asked by its own line, the same rule read for a lane (`ShutLanes`). Counting
    /// every tile a body merely *touches* reads a 22px body whose middle is 18px from the kerb, and which
    /// reaches four pixels over it, as a whole lane of carriageway taken, and turns every car on the street for
    /// something standing on the pavement.
    ///
    /// **The tile the body's own centre stands on is always in**, whatever its rounding reaches: a body is on
    /// the ground underneath it. It is what stops a small body dropped near a tile corner — a 14px disc is 22px
    /// from the nearest tile centre there — from standing on no ground at all.
    ///
    /// **Exact for any `axis`**, cardinal or not: the tile centre is rotated into the shape's own frame and
    /// measured against the spine, the same `distance_to_spine()` the field is priced over, rather than against
    /// the spine's axis-aligned bounding box. **The tiles are those of `grid`**, the grid of the map the body
    /// stands on (`WorldMap::grid()`): a street's tiles need not be 32 px.
    ///
    /// Where a caller has none of its own: `axis` is `Vec2::RIGHT`.
    pub fn tiles_under(&self, grid: &TileGrid, at: Vec2, axis: Vec2) -> Vec<Cell> {
        let along = axis.normalized();
        let own = grid.tile_at(at);
        let reach = self.spine_half_extents(along) + Vec2::new(self.radius, self.radius);
        let low = grid.tile_at(at - reach);
        let high = grid.tile_at(at + reach);
        let mut covered = vec![own];
        covered.extend(
            CellRect::at(low, high + Cell::ONE - low)
                .cells()
                .filter(|here| *here != own && self.covers(grid.middle_of(*here), at, along)),
        );
        covered
    }

    /// Whether this shape's own body covers `point` when it is placed at `at`, lying along `axis`: exact for
    /// any `axis`, as `tiles_under()` asks it of the middle of every tile.
    ///
    /// Where a caller has none of its own: `axis` is `Vec2::RIGHT`.
    pub fn covers(&self, point: Vec2, at: Vec2, axis: Vec2) -> bool {
        self.distance_to_spine((point - at).rotated(-axis.angle())) <= self.radius
    }

    /// **The point of this shape's own body nearest `point`**, when it is placed at `at`, lying along `axis`:
    /// `point` itself where the body covers it. Asked of a point or a segment, as `reaches_over()` is.
    ///
    /// Where a caller has none of its own: `axis` is `Vec2::RIGHT`.
    pub fn nearest_to(&self, point: Vec2, at: Vec2, axis: Vec2) -> Vec2 {
        let along = axis.normalized();
        if self.is_rect() {
            let half = self.spine_half_extents(along);
            return point.clamp(at - half, at + half);
        }
        let on_it = clampf((point - at).dot(along), -self.half_length, self.half_length);
        let on_spine = at + along * on_it;
        on_spine + (point - on_spine).limit_length(self.radius)
    }

    /// **Whether this shape's own body reaches over `ground`**, a world rect, when it is placed at `at`, lying
    /// along `axis`: exact for any `axis`, and false where the two only touch. A rectangle is asked lying along
    /// the screen's own axes, as a parked vehicle does.
    ///
    /// Where a caller has none of its own: `axis` is `Vec2::RIGHT`.
    pub fn reaches_over(&self, ground: Rect, at: Vec2, axis: Vec2) -> bool {
        let along = axis.normalized();
        if self.is_rect() {
            let half = self.spine_half_extents(along);
            return Rect::at(at - half, half * 2.0).intersects(ground);
        }
        let from = at - along * self.half_length;
        let to = at + along * self.half_length;
        if ground.has_point(from) {
            return true;
        }
        let (start, end) = (ground.position, ground.end());
        let corners = [
            start,
            Vec2 {
                x: end.x,
                y: start.y,
            },
            end,
            Vec2 {
                x: start.x,
                y: end.y,
            },
        ];
        (0..4).any(|side| {
            let (a, b) = (corners[side], corners[(side + 1) % 4]);
            let (near, there) = closest_between_segments(from, to, a, b);
            near.distance_to(there) < self.radius
        })
    }

    /// Distance from a local point to the spine: zero on the spine itself, the perpendicular distance beside a
    /// segment's middle, and the Euclidean distance to the nearer end once `local` is past it. Zero for a point
    /// shape, whose spine is the origin. Zero anywhere inside a rectangle, and the ordinary point-to-box
    /// distance outside it. What `field_distance()` below prices a stationary emitter's field over — a point
    /// body's field is exactly the circle this always gave, and a segment's is the capsule it always gave, the
    /// field's core and outer radii meaning distance from the spine rather than from the centre.
    pub fn distance_to_spine(&self, local: Vec2) -> f64 {
        match self.kind {
            Kind::Rect => {
                let beyond = |at: f64, half: f64| maxf(at.abs() - half, 0.0);
                Vec2::new(
                    beyond(local.x(), self.half_extents.x()),
                    beyond(local.y(), self.half_extents.y()),
                )
                .length()
            }
            Kind::Segment => {
                let on_it = clampf(local.x(), -self.half_length, self.half_length);
                local.distance_to(Vec2::new(on_it, 0.0))
            }
            Kind::Point => local.length(),
        }
    }

    /// The distance `field::falloff()` prices this shape's field at, from `at` (its own centre, in world space)
    /// to `point`, given the emitter's current `velocity` — zero for a stationary body, in which case this is
    /// `distance_to_spine()` in the shape's own frame (rotated by `axis`, the same one the shadow and the
    /// collision body use): a point body's field is the circle it always was, and a segment's is a capsule
    /// about the spine. Nonzero, and the body is set aside — **moving objects are points** (see the class doc)
    /// — and this is `eccentric_distance()` instead, the emitter itself at one focus of an ellipse rather than
    /// at its centre.
    pub fn field_distance(&self, at: Vec2, axis: Vec2, velocity: Vec2, point: Vec2) -> f64 {
        if velocity.is_zero_approx() {
            self.distance_to_spine((point - at).rotated(-axis.angle()))
        } else {
            Self::eccentric_distance(at, velocity, point)
        }
    }

    /// The effective distance under a moving emitter's own field: a conic with its **focus at `from`** — *"the
    /// entity itself lives in one of the focus points"* — rather than its centre, so the field reaches further
    /// ahead of the emitter than behind it. `e` is `field::eccentricity()` of `velocity`'s own speed; `θ` is
    /// the angle between `velocity` and the vector to `point`.
    ///
    /// **The resting disc's own width is what the ellipse keeps** — *"the stretching should retain the area so
    /// an unstretched car field should be the same width with shorter height", "if anything the moving size
    /// should be bigger than the rest size"* — so the boundary at level `R` is `r(θ) = R / (1 − e·cosθ)`:
    /// exactly `R` abeam (`θ = π/2`) whatever the speed, `R · field::scale(e)` (`R/(1−e)`) dead ahead,
    /// `R/(1+e)` behind. Inverting that for the level a given `r` sits on: `d_eff = r · (1 − e·cosθ)`, with no
    /// `field::scale()` term of its own — the growth `field::scale()` gives the boundary is exactly what
    /// cancels out of its own inverse, which is why only `_eccentric_field_outline()` below calls it directly.
    /// Zero `velocity` (or a `point` sitting on `from`) falls back to the plain Euclidean distance a disc
    /// always used.
    pub fn eccentric_distance(from: Vec2, velocity: Vec2, point: Vec2) -> f64 {
        if velocity.is_zero_approx() {
            return from.distance_to(point);
        }
        let to_point = point - from;
        let r = to_point.length();
        if is_zero_approx(r) {
            return 0.0;
        }
        let e = field::eccentricity(velocity.length());
        let ahead = velocity.normalized().dot(to_point) / r;
        r * (1.0 - e * ahead)
    }

    /// The level set `field_distance()` reaches `level` at — the actual boundary `field::falloff()` draws for
    /// this shape, read by the debug view's fields layer (`DebugLayers`, see docs/TELEMETRY.md, "The debug
    /// view") so a screenshot cannot disagree with the arithmetic. Same split as `field_distance()`: stationary
    /// is this shape's own boundary (a circle for a point, a stadium for a segment, both at radius `level`);
    /// moving sets the shape aside and traces the polar ellipse `eccentric_distance()` inverts, focus at `at`,
    /// abeam reach `level` and forward reach `level · field::scale(e)` along `velocity`.
    ///
    /// Where a caller has none of its own: `samples` is `ELLIPSE_SAMPLES`.
    pub fn field_outline(
        &self,
        at: Vec2,
        axis: Vec2,
        velocity: Vec2,
        level: f64,
        samples: i64,
    ) -> Vec<Vec2> {
        if !velocity.is_zero_approx() {
            eccentric_field_outline(at, velocity, level, samples)
        } else if self.is_segment() {
            self.stadium_field_outline(at, axis, level, samples)
        } else {
            circle(at, level, samples)
        }
    }

    /// The field boundary for a point or a moving emitter at `at`, without a body of its own to be offset by —
    /// the shape `DebugLayers` reads for a crowd agent (always a point in field terms) and for one bird of a
    /// flock (its own position, its own velocity), neither of which owns a `GroundShape` worth asking.
    ///
    /// Where a caller has none of its own: `samples` is `ELLIPSE_SAMPLES`.
    pub fn field_outline_at(at: Vec2, velocity: Vec2, level: f64, samples: i64) -> Vec<Vec2> {
        Self::point(0.0).field_outline(at, Vec2::RIGHT, velocity, level, samples)
    }

    /// The polygon this shape's shadow is, at `at`: what an object fills inside its own drawing
    /// (`--polygon-shadows`, and a capsule or a rectangle, which no picture on the shadow page is) and what the
    /// debug view's shadow layer (`DebugLayers`) traces, one geometry for both so the two cannot drift apart. A
    /// shadow narrower than a pixel has none to fill (`casts_a_shadow()`).
    ///
    /// For a point this is exactly the contact-shadow ellipse every point object in the game already casts, so
    /// every point shadow is visually unchanged by this shape existing. For a segment, the spine is rotated by
    /// `axis` **on the ground plane, unsquashed** — the ground itself is drawn 1:1, tiles are square, so there
    /// is no foreshortening to apply to a direction lying flat on it — an ellipse is placed at each end, and
    /// the convex hull of the two ellipses' outlines is the result: a north-south band therefore gets a tall
    /// thin shadow spanning its whole length, rather than the single oval every shape stood on before this. For
    /// a rectangle, the four corners are rotated by `axis` the same way the segment's spine is, and **then**
    /// squashed on Y by `SHADOW_SQUASH` — the point case's own foreshortening, applied after the rotation
    /// rather than to the rectangle's own local frame, so a rectangle turned to face `axis` still reads as
    /// lying flat in the same oblique view every other shadow does.
    ///
    /// Where a caller has none of its own: `axis` is `Vec2::RIGHT`.
    pub fn shadow_outline(&self, at: Vec2, axis: Vec2) -> Vec<Vec2> {
        let along = axis.normalized();
        match self.kind {
            Kind::Point => Self::oval_outline(self.point_oval(at)),
            Kind::Rect => self.rect_points(at, along),
            Kind::Segment => {
                let end = along * self.half_length;
                let mut points = circle(at + end, self.radius, ELLIPSE_SAMPLES);
                points.extend(circle(at - end, self.radius, ELLIPSE_SAMPLES));
                convex_hull(&points)
            }
        }
    }

    /// Whether this shape's shadow covers a pixel at all. A radius that has shrunk toward zero — a bird's
    /// contact shadow fading as it climbs to `BIRD_SHADOW_CEILING`, anything else that scales a shadow away —
    /// collapses every sample of the outline onto one point, and the renderer refuses the polygon with "Invalid
    /// polygon data, triangulation failed" once a frame for as long as it lasts. Nothing is lost by skipping
    /// it: it would have covered no pixel.
    pub fn casts_a_shadow(&self) -> bool {
        self.radius >= MIN_DRAWN_SHADOW_RADIUS
    }

    /// The ovals a vehicle's shadow is, one per wheel pair (the looks' `shadow_ovals()` hand them to the shadow
    /// node), for a vehicle centred on `at` and lying along `axis`, whose picture stands `ground_line` below
    /// `at` — the drop from its centre to the bottom row of its picture: zero for one drawn standing on its own
    /// node, the southern reach of its body for a car drawn over its body (`CarLook::ground_line()`,
    /// `EventLook::body_anchor()`).
    ///
    /// A segment's two wheel pairs are its spine's two ends and reach its rounding to either side; a point's
    /// stand `POINT_WHEEL_SHARE` of its radius from its centre and reach as far to either side. **The nearer
    /// pair is set down on the picture's ground line and the other behind it, its depth foreshortened by
    /// `WHEEL_DEPTH`** as the pictures draw it: side on, both pairs stand on the ground line under the two
    /// tyres the picture draws; end on, the near pair lies along the bottom of the picture and the far one
    /// behind it, under the body; on a diagonal the far pair lies under the far tyre the picture draws.
    ///
    /// **Each oval lies flat and level on the screen, as every point shadow does**: as wide as the pair looks
    /// from where the picture is drawn (its reach to either side times `|across.x|`, plus its own reach along
    /// the vehicle times `|along.x|`), so a pair seen side on is a tyre's width and one seen end on the
    /// vehicle's width, and as deep as the point shadow of something the vehicle's width (`SHADOW_SQUASH` of
    /// its reach to either side) in every view, centred on the pair, so it reaches a little below the tyres the
    /// way every standing thing's shadow reaches a little below its feet. A rectangle has no wheels and gives
    /// its ordinary outline.
    pub fn paired_shadow_ovals(&self, at: Vec2, axis: Vec2, ground_line: f64) -> Vec<Rect> {
        if self.is_rect() {
            return Vec::new();
        }
        let along = if axis.is_zero_approx() {
            Vec2::RIGHT
        } else {
            axis.normalized()
        };
        let across = left_of(along);
        let (from_center, to_either_side) = if self.is_segment() {
            (self.half_length, self.radius)
        } else {
            let share = self.radius * POINT_WHEEL_SHARE;
            (share, share)
        };
        let along_the_pair = minf(from_center, to_either_side) * WHEEL_OVAL_SHARE;
        let half = Vec2::new(
            across.x().abs() * to_either_side + along.x().abs() * along_the_pair,
            to_either_side * SHADOW_SQUASH,
        );
        let nearer = along.y().abs() * from_center;
        [-1.0, 1.0]
            .map(|end| {
                let axle = along * from_center * end;
                let behind = (axle.y() - nearer) * WHEEL_DEPTH;
                oval(at + Vec2::new(axle.x(), behind + ground_line), half)
            })
            .to_vec()
    }

    /// The same ovals as polygons, what the debug view traces and what a drawing that is not on the shadow page
    /// fills; a rectangle has no wheels and gives its ordinary outline.
    pub fn paired_shadow_outlines(&self, at: Vec2, axis: Vec2, ground_line: f64) -> Vec<Vec<Vec2>> {
        if self.is_rect() {
            return vec![self.shadow_outline(at, axis)];
        }
        let ovals = self.paired_shadow_ovals(at, axis, ground_line);
        ovals.into_iter().map(Self::oval_outline).collect()
    }

    /// The polygon of a level oval (`_oval()`'s rectangle): the ellipse sampled at `ELLIPSE_SAMPLES` points,
    /// what an object fills when it draws its own shadow and the debug view traces.
    pub fn oval_outline(oval: Rect) -> Vec<Vec2> {
        let (center, half) = (oval.center(), oval.size * 0.5);
        round(ELLIPSE_SAMPLES)
            .map(|angle| center + Vec2::new(cos(angle) * half.x(), sin(angle) * half.y()))
            .collect()
    }

    /// The level ovals this shape's shadow is with the shape at `at`, for a shape whose shadow is one oval (a
    /// point), empty for a shape too small to cast one (`casts_a_shadow()`) and for a capsule or a rectangle,
    /// whose shadows are polygons (`shadow_outline()`) that no picture on the shadow page draws (a capsule's
    /// length and a rectangle's corners are turned to any axis). A vehicle's ovals are `paired_shadow_ovals()`.
    pub fn shadow_ovals(&self, at: Vec2) -> Vec<Rect> {
        if self.kind == Kind::Point && self.casts_a_shadow() {
            vec![self.point_oval(at)]
        } else {
            Vec::new()
        }
    }

    /// How far the spine, or the whole of a rect, reaches to each side of its middle along the screen's two ways.
    fn spine_half_extents(&self, along: Vec2) -> Vec2 {
        match self.kind {
            Kind::Rect => {
                let across = left_of(along);
                let (long, wide) = (self.half_extents.x(), self.half_extents.y());
                Vec2::new(
                    along.x().abs() * long + across.x().abs() * wide,
                    along.y().abs() * long + across.y().abs() * wide,
                )
            }
            Kind::Segment => along.abs() * self.half_length,
            Kind::Point => Vec2::ZERO,
        }
    }

    fn point_oval(&self, center: Vec2) -> Rect {
        oval(center, Vec2::new(self.radius, self.radius * SHADOW_SQUASH))
    }

    fn rect_points(&self, at: Vec2, along: Vec2) -> Vec<Vec2> {
        let across = left_of(along);
        let Vec2 { x, y } = self.half_extents;
        let corners = [(-x, -y), (x, -y), (x, y), (-x, y)];
        corners
            .map(|(x, y)| {
                let turned = along * f64::from(x) + across * f64::from(y);
                at + Vec2::new(turned.x(), turned.y() * SHADOW_SQUASH)
            })
            .to_vec()
    }

    /// Half a circle round each end of the spine, the one it points to first.
    fn stadium_field_outline(&self, at: Vec2, axis: Vec2, level: f64, samples: i64) -> Vec<Vec2> {
        let along = axis.normalized();
        let base = along.angle();
        let half_samples = (samples / 2).max(2);
        let half_round = |center: Vec2, from: f64| {
            (0..=half_samples).map(move |i| {
                let angle = from + PI * i as f64 / half_samples as f64;
                center + Vec2::new(cos(angle), sin(angle)) * level
            })
        };
        half_round(at + along * self.half_length, base - PI * 0.5)
            .chain(half_round(at - along * self.half_length, base + PI * 0.5))
            .collect()
    }
}

/// The angles of `samples` places round a circle, from the right-hand way on.
fn round(samples: i64) -> impl Iterator<Item = f64> {
    (0..samples).map(move |i| TAU * i as f64 / samples as f64)
}

fn circle(center: Vec2, radius: f64, samples: i64) -> Vec<Vec2> {
    round(samples)
        .map(|angle| center + Vec2::new(cos(angle), sin(angle)) * radius)
        .collect()
}

fn eccentric_field_outline(at: Vec2, velocity: Vec2, level: f64, samples: i64) -> Vec<Vec2> {
    let e = field::eccentricity(velocity.length());
    let l = level * field::scale(e);
    let heading = velocity.angle();
    round(samples)
        .map(|angle| {
            let r = l * (1.0 - e) / (1.0 - e * cos(angle));
            let seen = heading + angle;
            at + Vec2::new(cos(seen), sin(seen)) * r
        })
        .collect()
}

fn oval(center: Vec2, half: Vec2) -> Rect {
    Rect::at(center - half, half * 2.0)
}

/// A quarter turn: `(-y, x)`.
fn left_of(way: Vec2) -> Vec2 {
    Vec2 {
        x: -way.y,
        y: way.x,
    }
}

#[cfg(test)]
mod tests;
