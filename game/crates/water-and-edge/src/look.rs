//! The city's edge as what is drawn: the tunnel at the north end of the main road, the hanging bridge at its south end,
//! the guard rail along the sea wall and the lanterns that stand in it. Replaces `src/city/city_edge.gd`,
//! `src/city/quay_rail.gd` and `src/city/quay_lantern.gd`.
//!
//! **Each way out is several pieces, told apart by which side of a car and of her they are on.** The tunnel's front
//! stands on the map's edge among the walkers, but only its lowest 50 px and what is beside the arch; everything of it
//! higher than that, with the dark inside, lies over the entities, since a car is sorted by its rear bumper and its
//! nose would else lie over the arch's crown. The bridge's deck and its shadow are ground, under a car; the towers,
//! their beams and the cables lie over it. Every mark over her or over a thing is drawn over all of it, and what hangs
//! over the street says so ([`EdgeLook::overhangs`]).
//!
//! **A piece out of view is left out whole, and only once none of it can be seen.** What a piece is left out by is the
//! box round all that it lays, measured once from the pictures' own sizes, so no picture of it reaches further.
//!
//! **The lamps go by the city's own switch.** The lanterns burn when the street lamps do and lay the same light; the
//! lamps inside the tunnel burn by day too, and all of them are out while the city has no power.

use crate::{Edge, RailRun};
use base::{Rect, Vec2, floats, palette};
use paint::{DrawList, Drawn, LampLight, Layer, Look, PictureId, PictureNow, Pictures, Shape};
use rows::city_edge_sizes::{BRIDGE_DECK_PX, DARK_FROM_PX, ROOF_PX};

/// How much further than a car drives the bridge is drawn: she is walked to its end in the escape, and there the view
/// reaches on past her.
const DECK_DRAWN_ON: f64 = 512.0;
/// How far down the deck and what hangs over it are drawn.
const DRAWN_LONG: f64 = BRIDGE_DECK_PX + DECK_DRAWN_ON;

/// How wide the front with its mountain is.
const FRONT_WIDE: f64 = 640.0;

/// Where the first tower stands, south of the map's edge, and how far it is from one to the next.
const FIRST_TOWER: f64 = 330.0;
const TOWERS_APART: f64 = 680.0;
/// The cables' width, where each hangs from the middle of the road, and how far their picture reaches from the shore
/// to the first tower's picture; the rest of it goes from one tower's picture to the next.
const CABLE: f64 = 12.0;
const CABLES_AT: [f64; 2] = [-89.0, 77.0];
const CABLES_ASHORE: f64 = 85.0;
/// The shadow on the water is baked at half its size: so much of it lies west of the deck and the rest east, from these
/// places on, and it comes round with the towers from this row on.
const SHADOW_SCALE: f64 = 2.0;
const SHADOW_WEST: f64 = 220.0;
const SHADOWS_AT: [f64; 2] = [-290.0, 70.0];
const SHADOW_FIRST: f64 = 338.0;

/// How far below the rail picture's top edge the posts' foot is.
const RAIL_FOOT_IN_PICTURE: f64 = 25.0;
/// Where the quay lantern's foot is on its picture.
const LANTERN_FOOT: Vec2 = Vec2::new(16.0, 82.0);

/// Where the light of a way out's lantern lies for the one at the west; the one at the east lies as far on the other
/// side.
const TUNNEL_POOL: Vec2 = Vec2::new(-123.0, 12.0);
const BRIDGE_POOL: Vec2 = Vec2::new(-97.0, -10.0);

/// The pictures, each with the point of its ground on it, in the picture's own px: the middle of the road at the map's
/// edge, or for the tower and the plate the middle of the road at the tower. Zero where the picture is laid by another
/// point.
#[derive(Clone, Copy)]
enum Named {
    TunnelWest,
    TunnelEast,
    TunnelFeet,
    TunnelInside,
    TunnelDark,
    TunnelDarkOff,
    TunnelLamps,
    TunnelLampsOff,
    TunnelOver,
    TunnelGlowWest,
    TunnelGlowEast,
    BridgeLandingWest,
    BridgeLandingEast,
    BridgeGlowWest,
    BridgeGlowEast,
    BridgeTower,
    BridgeSign,
    BridgeDeck,
    BridgeShadow,
    BridgeCables,
    Rail,
    Lantern,
    LanternGlass,
    Pool,
}

const PICTURES: [(&str, Vec2); 24] = [
    ("illustrated/city-edge/tunnel_west", Vec2::new(320.0, 384.0)),
    (
        "illustrated/city-edge/tunnel_east",
        Vec2::new(-150.0, 384.0),
    ),
    ("illustrated/city-edge/tunnel_feet", Vec2::new(150.0, 50.0)),
    ("illustrated/city-edge/tunnel_inside", Vec2::new(84.0, 92.0)),
    ("illustrated/city-edge/tunnel_dark", Vec2::new(84.0, 92.0)),
    (
        "illustrated/city-edge/tunnel_dark_off",
        Vec2::new(84.0, 92.0),
    ),
    ("illustrated/city-edge/tunnel_lamps", Vec2::new(84.0, 92.0)),
    (
        "illustrated/city-edge/tunnel_lamps_off",
        Vec2::new(84.0, 92.0),
    ),
    ("illustrated/city-edge/tunnel_over", Vec2::new(150.0, 384.0)),
    (
        "illustrated/city-edge/tunnel_glow_west",
        Vec2::new(150.0, 90.0),
    ),
    (
        "illustrated/city-edge/tunnel_glow_east",
        Vec2::new(-50.0, 90.0),
    ),
    (
        "illustrated/city-edge/bridge_landing_west",
        Vec2::new(124.0, 52.0),
    ),
    (
        "illustrated/city-edge/bridge_landing_east",
        Vec2::new(-62.0, 52.0),
    ),
    (
        "illustrated/city-edge/bridge_glow_west",
        Vec2::new(124.0, 52.0),
    ),
    (
        "illustrated/city-edge/bridge_glow_east",
        Vec2::new(-62.0, 52.0),
    ),
    (
        "illustrated/city-edge/bridge_tower",
        Vec2::new(128.0, 245.0),
    ),
    ("illustrated/city-edge/bridge_sign", Vec2::new(128.0, 245.0)),
    ("illustrated/city-edge/bridge_deck", Vec2::new(0.0, 0.0)),
    ("illustrated/city-edge/bridge_shadow", Vec2::new(0.0, 0.0)),
    ("illustrated/city-edge/bridge_cables", Vec2::new(0.0, 0.0)),
    ("illustrated/city-edge/quay_rail", Vec2::new(0.0, 0.0)),
    ("illustrated/city-edge/quay_lantern", LANTERN_FOOT),
    ("illustrated/city-edge/quay_lantern_glass", LANTERN_FOOT),
    ("props/street_lamp_light", Vec2::new(0.0, 0.0)),
];

/// The edge's pictures, found once, so that a picture of the game asks for no name. Made once and shared by every city.
#[derive(Clone, Debug)]
pub struct EdgeLook {
    found: [Option<PictureId>; PICTURES.len()],
    reach: Reach,
}

/// How far each piece reaches from the place it stands at: the box round all it lays, or none where the table has no
/// picture of it. The rail's runs go by their own length and are not here.
#[derive(Clone, Copy, Debug, Default)]
struct Reach {
    tunnel: Option<Rect>,
    /// The bridge's deck and shadow and what hangs over them, the whole length of it.
    span: Option<Rect>,
    /// The stone the bridge comes ashore on, with its lanterns.
    ashore: Option<Rect>,
    lantern: Option<Rect>,
}

impl EdgeLook {
    pub fn new(pictures: &dyn Pictures) -> Self {
        let mut look = Self {
            found: PICTURES.map(|(name, _)| pictures.find(name)),
            reach: Reach::default(),
        };
        let at = Vec2::default();
        look.reach = Reach {
            tunnel: reach_of(|list| look.tunnel(at, pictures, list)),
            span: reach_of(|list| {
                look.deck_and_shadow(at, pictures, list);
                look.hang(at, pictures, list);
            }),
            ashore: reach_of(|list| look.ashore(at, pictures, list)),
            lantern: reach_of(|list| look.lantern(at, pictures, list)),
        };
        look
    }

    /// The names of the pictures the table has not: what is not drawn, for the log.
    pub fn missing(&self) -> impl Iterator<Item = &'static str> {
        PICTURES
            .iter()
            .zip(&self.found)
            .filter(|(_, found)| found.is_none())
            .map(|((name, _), _)| *name)
    }

    /// What of the edge hangs over the street, each with the part of it that is wholly dark, of no size for none. The
    /// tunnel's front either side of its mouth and the dark over the road, the bridge's towers over its deck, and each
    /// lantern on the sea wall. Whatever is still wholly in the dark inside the tunnel has no mark.
    pub fn overhangs(&self, edge: &Edge, pictures: &dyn Pictures) -> Vec<(Rect, Rect)> {
        let mut areas = Vec::with_capacity(2 + edge.lanterns().len());
        let none = |at: Vec2| Rect::at(at, Vec2::default());
        let moved = |at: Vec2, area: Rect| Rect::at(at + area.position, area.size);
        let over = self.rect_of(Named::TunnelOver, pictures);
        let dark = self.rect_of(Named::TunnelDark, pictures);
        if let (Some(over), Some(dark)) = (over, dark) {
            let full = Rect::new(
                -FRONT_WIDE * 0.5,
                -ROOF_PX,
                FRONT_WIDE,
                ROOF_PX - DARK_FROM_PX,
            );
            areas.push((
                moved(edge.tunnel(), over.merge(dark)),
                moved(edge.tunnel(), full),
            ));
        }
        if let Some((_, size)) = self.sized(Named::BridgeTower, pictures) {
            let wide = size.x();
            let area = Rect::new(-wide * 0.5, 0.0, wide, DRAWN_LONG);
            areas.push((moved(edge.bridge(), area), none(edge.bridge())));
        }
        if let Some((_, size)) = self.sized(Named::Lantern, pictures) {
            for foot in edge.lanterns() {
                let area = Rect::at(-LANTERN_FOOT, size);
                areas.push((moved(*foot, area), none(*foot)));
            }
        }
        areas
    }

    fn sized(&self, named: Named, pictures: &dyn Pictures) -> Option<(PictureId, Vec2)> {
        let picture = self.found[named as usize]?;
        Some((picture, pictures.region(picture).size))
    }

    /// Where the whole picture lies, from the place its piece stands at.
    fn rect_of(&self, named: Named, pictures: &dyn Pictures) -> Option<Rect> {
        let (_, size) = self.sized(named, pictures)?;
        Some(Rect::at(-PICTURES[named as usize].1, size))
    }

    /// Lays one picture whole, its ground point `at` from the piece's place.
    fn lay(
        &self,
        named: Named,
        at: Vec2,
        piece: Piece,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        let (Some(picture), Some(rect)) =
            (self.found[named as usize], self.rect_of(named, pictures))
        else {
            return;
        };
        let on = Rect::at(piece.anchor + (rect.position + at), rect.size);
        list.add(Drawn::new(
            piece.layer,
            piece.anchor.y(),
            Shape::picture(picture, on),
        ));
    }

    /// The two lanterns of a way out, each its glass and the light it lays.
    fn light(
        &self,
        glows: [Named; 2],
        pool_at: Vec2,
        piece: Piece,
        pictures: &dyn Pictures,
        list: &mut DrawList,
    ) {
        for (side, glass) in glows.into_iter().enumerate() {
            let at = if side == 0 {
                pool_at
            } else {
                Vec2::new(-pool_at.x(), pool_at.y())
            };
            let (Some(picture), Some(rect)) =
                (self.found[glass as usize], self.rect_of(glass, pictures))
            else {
                continue;
            };
            let pool = self.sized(Named::Pool, pictures).map(|(pool, size)| {
                let on = Rect::at(piece.anchor + (at - size * 0.5), size);
                (pool, on)
            });
            let glass = (picture, Rect::at(piece.anchor + rect.position, rect.size));
            LampLight { glass, pool }.shine(list.now().lamps, piece.layer, piece.anchor.y(), list);
        }
    }

    fn tunnel(&self, anchor: Vec2, pictures: &dyn Pictures, list: &mut DrawList) {
        let is_powered = list.now().is_powered;
        // The foot of the front, and the mountain beside it.
        let foot = Piece::new(anchor, Layer::Entities);
        for part in [Named::TunnelWest, Named::TunnelEast, Named::TunnelFeet] {
            self.lay(part, Vec2::default(), foot, pictures, list);
        }
        self.light(
            [Named::TunnelGlowWest, Named::TunnelGlowEast],
            TUNNEL_POOL,
            foot,
            pictures,
            list,
        );
        // The walk on either side of the road inside.
        let inside = Piece::new(anchor, Layer::Buildings);
        self.lay(Named::TunnelInside, Vec2::default(), inside, pictures, list);
        // The dark inside with its lamps, and the front and the mountain over the arch.
        let over = Piece::new(anchor, Layer::Overhangs);
        let dark = if is_powered {
            Named::TunnelDark
        } else {
            Named::TunnelDarkOff
        };
        self.lay(dark, Vec2::default(), over, pictures, list);
        if !is_powered {
            self.lay(Named::TunnelLampsOff, Vec2::default(), over, pictures, list);
        }
        self.lay(Named::TunnelOver, Vec2::default(), over, pictures, list);
        if is_powered {
            let (Some(picture), Some(rect)) = (
                self.found[Named::TunnelLamps as usize],
                self.rect_of(Named::TunnelLamps, pictures),
            ) else {
                return;
            };
            let glass = (picture, Rect::at(anchor + rect.position, rect.size));
            // It burns whatever the light of the day, so it is shone at full strength.
            LampLight { glass, pool: None }.shine(1.0, over.layer, anchor.y(), list);
        }
    }

    fn deck_and_shadow(&self, anchor: Vec2, pictures: &dyn Pictures, list: &mut DrawList) {
        let ground = Piece::new(anchor, Layer::Buildings);
        self.shadow(ground, pictures, list);
        self.deck(ground, pictures, list);
    }

    /// The stone the bridge comes ashore on, among the walkers, and the two lanterns on it.
    fn ashore(&self, anchor: Vec2, pictures: &dyn Pictures, list: &mut DrawList) {
        let ends = Piece::new(anchor, Layer::Entities);
        for part in [Named::BridgeLandingWest, Named::BridgeLandingEast] {
            self.lay(part, Vec2::default(), ends, pictures, list);
        }
        self.light(
            [Named::BridgeGlowWest, Named::BridgeGlowEast],
            BRIDGE_POOL,
            ends,
            pictures,
            list,
        );
    }

    /// The deck, laid end to end, so that it never stops short of the last picture of the escape.
    fn deck(&self, piece: Piece, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some((picture, size)) = self.sized(Named::BridgeDeck, pictures) else {
            return;
        };
        for row in 0..floats::ceili(DRAWN_LONG / size.y()) {
            let corner = Vec2::new(-size.x() * 0.5, size.y() * row as f64);
            let on = Rect::at(piece.anchor + corner, size);
            list.add(Drawn::new(
                piece.layer,
                piece.anchor.y(),
                Shape::picture(picture, on),
            ));
        }
    }

    /// What the bridge throws on the water beside it, in the color of the city's shadows.
    fn shadow(&self, piece: Piece, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some((picture, on_sheet)) = self.sized(Named::BridgeShadow, pictures) else {
            return;
        };
        let size = on_sheet * SHADOW_SCALE;
        let (mut from, mut on_picture) = (0.0, 0.0);
        while from < DRAWN_LONG {
            let long = floats::minf(size.y() - on_picture, DRAWN_LONG - from);
            for (side, at) in SHADOWS_AT.into_iter().enumerate() {
                let left = if side == 0 { 0.0 } else { SHADOW_WEST };
                let wide = if side == 0 {
                    SHADOW_WEST
                } else {
                    size.x() - SHADOW_WEST
                };
                let on = Rect::new(at, from, wide, long);
                let part = Rect::at(
                    Vec2::new(left, on_picture) / SHADOW_SCALE,
                    Vec2::new(wide, long) / SHADOW_SCALE,
                );
                let what = Shape::Part {
                    picture,
                    part,
                    on: Rect::at(piece.anchor + on.position, on.size),
                };
                list.add(Drawn::new(piece.layer, piece.anchor.y(), what).tinted(palette::SHADOW));
            }
            from += long;
            on_picture = SHADOW_FIRST;
        }
    }

    /// The towers, the plate with the bridge's name on the first one, and the cables between.
    fn hang(&self, anchor: Vec2, pictures: &dyn Pictures, list: &mut DrawList) {
        let piece = Piece::new(anchor, Layer::Overhangs);
        let Some((_, tower)) = self.sized(Named::BridgeTower, pictures) else {
            return;
        };
        let tower_high = tower.y();
        let between = TOWERS_APART - tower_high;
        self.cables(piece, 0.0, 0.0, CABLES_ASHORE, list);
        let mut at = FIRST_TOWER;
        while at < DRAWN_LONG {
            self.lay(
                Named::BridgeTower,
                Vec2::new(0.0, at),
                piece,
                pictures,
                list,
            );
            let top = at - PICTURES[Named::BridgeTower as usize].1.y();
            self.cables(piece, top + tower_high, CABLES_ASHORE, between, list);
            at += TOWERS_APART;
        }
        self.lay(
            Named::BridgeSign,
            Vec2::new(0.0, FIRST_TOWER),
            piece,
            pictures,
            list,
        );
    }

    /// The cable at either side from `top` down, `high` px of the picture from its row `from` for the one at the west
    /// and as much beside it for the one at the east.
    fn cables(&self, piece: Piece, top: f64, from: f64, high: f64, list: &mut DrawList) {
        let Some(picture) = self.found[Named::BridgeCables as usize] else {
            return;
        };
        let part = Vec2::new(
            CABLE,
            floats::minf(Vec2::new(0.0, high).y(), DRAWN_LONG - top),
        );
        for (side, at) in CABLES_AT.into_iter().enumerate() {
            let on = Rect::at(piece.anchor + Vec2::new(at, top), part);
            let what = Shape::Part {
                picture,
                part: Rect::at(
                    Vec2::new(0.0, from) + Vec2::new(CABLE * side as f64, 0.0),
                    part,
                ),
                on,
            };
            list.add(Drawn::new(piece.layer, piece.anchor.y(), what));
        }
    }

    /// One run of the rail: its segments laid end to end eastward, the last cut where the run ends. Drawn as a whole or
    /// not at all, so the rail is never partly there.
    fn rail(&self, run: RailRun, pictures: &dyn Pictures, list: &mut DrawList) {
        let Some((picture, size)) = self.sized(Named::Rail, pictures) else {
            return;
        };
        let stretch = Rect::at(
            run.foot - Vec2::new(0.0, RAIL_FOOT_IN_PICTURE),
            Vec2::new(run.length, size.y()),
        );
        if !list.shows(stretch) {
            return;
        }
        for segment in 0..floats::ceili(run.length / size.x()) {
            let from = size.x() * segment as f64;
            let shown = Vec2::new(floats::minf(size.x(), run.length - from), size.y());
            let what = Shape::Part {
                picture,
                part: Rect::at(Vec2::default(), shown),
                on: Rect::at(run.foot + Vec2::new(from, -RAIL_FOOT_IN_PICTURE), shown),
            };
            list.add(Drawn::new(Layer::Entities, run.foot.y(), what));
        }
    }

    /// A lantern, and its glass and light where the street lamps burn.
    fn lantern(&self, foot: Vec2, pictures: &dyn Pictures, list: &mut DrawList) {
        let piece = Piece::new(foot, Layer::Entities);
        self.lay(Named::Lantern, Vec2::default(), piece, pictures, list);
        let (Some(glass), Some(rect)) = (
            self.found[Named::LanternGlass as usize],
            self.rect_of(Named::Lantern, pictures),
        ) else {
            return;
        };
        let pool = self
            .sized(Named::Pool, pictures)
            .map(|(pool, size)| (pool, Rect::at(foot + size * -0.5, size)));
        let glass = (glass, Rect::at(foot + rect.position, rect.size));
        LampLight { glass, pool }.shine(list.now().lamps, piece.layer, foot.y(), list);
    }
}

/// One piece of a way out: where it stands and the layer it is in.
#[derive(Clone, Copy)]
struct Piece {
    anchor: Vec2,
    layer: Layer,
}

impl Piece {
    fn new(anchor: Vec2, layer: Layer) -> Self {
        Self { anchor, layer }
    }
}

/// The box round every picture `lay` puts on a list, with every lamp burning and both with the power on and off, so that
/// nothing it can ever show is outside.
fn reach_of(lay: impl Fn(&mut DrawList)) -> Option<Rect> {
    let mut list = DrawList::default();
    let mut reach: Option<Rect> = None;
    for is_powered in [true, false] {
        list.begin(PictureNow {
            lamps: 1.0,
            is_powered,
            ..PictureNow::default()
        });
        lay(&mut list);
        for drawn in list.drawn() {
            if let Shape::Picture { on, .. } | Shape::Part { on, .. } = drawn.what {
                reach = Some(reach.map_or(on, |so_far| so_far.merge(on)));
            }
        }
    }
    reach
}

/// Whether the view meets the reach of a piece that stands at `at`.
fn is_near(reach: Option<Rect>, at: Vec2, list: &DrawList) -> bool {
    reach.is_some_and(|reach| list.shows(Rect::at(at + reach.position, reach.size)))
}

impl Look<Edge> for EdgeLook {
    fn draw(&self, seen: &Edge, _between: f64, pictures: &dyn Pictures, list: &mut DrawList) {
        let tunnel = seen.tunnel();
        if is_near(self.reach.tunnel, tunnel, list) {
            self.tunnel(tunnel, pictures, list);
        }
        let bridge = seen.bridge();
        let has_span = is_near(self.reach.span, bridge, list);
        if has_span {
            self.deck_and_shadow(bridge, pictures, list);
        }
        if is_near(self.reach.ashore, bridge, list) {
            self.ashore(bridge, pictures, list);
        }
        if has_span {
            self.hang(bridge, pictures, list);
        }
        for run in seen.rails() {
            self.rail(*run, pictures, list);
        }
        for foot in seen.lanterns() {
            if is_near(self.reach.lantern, *foot, list) {
                self.lantern(*foot, pictures, list);
            }
        }
    }
}

#[cfg(test)]
mod tests;
