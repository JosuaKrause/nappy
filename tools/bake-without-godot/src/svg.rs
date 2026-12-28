//! One SVG drawing made into pixels, as near as this program comes to what Godot's loader makes of
//! it.
//!
//! Godot reads an SVG with `ThorVG` (`Image.load_svg_from_buffer(bytes, 1.0)`): the picture's own
//! width and height, rounded, is the canvas, and the pixels come out with straight alpha. `resvg`'s
//! reader reads the drawing here too, but its painter does not paint it as `ThorVG` does, so the
//! painting is done here, shape by shape, with `tiny-skia`'s masks:
//!
//! - **A fill that is one upright rectangle is snapped to whole pixels**, its edges rounded with a
//!   half going up, and is not smoothed, a color and a gradient alike. A rectangle 0.7 wide can
//!   vanish. In a clip path a half goes to the even pixel.
//! - **Every other edge is smoothed by the share of the pixel the shape covers**, its points kept in
//!   64ths of a pixel; a share of 1 in 255 is nothing.
//! - **`shape-rendering` is not read**: `crispEdges` changes nothing.
//! - A gradient on another shape is left to `resvg`'s painter; an upright rectangle is painted
//!   here whatever its fill and its stroke are.
//! - What none of this paints (a mask, a filter, a blend mode, an image, a text, a broken
//!   reference, a name that is not known) stops the bake and is named (`unpainted.rs`).
//!
//! The constants below were set against Godot's own bake of the drawings (`tools/compare-bakes.py`).

use resvg::{tiny_skia, usvg};
use tiny_skia::{
    Color, FillRule, GradientStop, LinearGradient, Mask, Path, PathBuilder, Pixmap, RadialGradient,
    Rect, Shader, SpreadMode, Transform,
};
use usvg::tiny_skia_path::{PathSegment, Point};

use crate::picture::Picture;
use crate::unpainted;

/// How many times finer than a pixel, each way, the mask is that a shape's coverage is measured on.
const SAMPLES: u32 = 4;
/// The least coverage of a pixel, out of 255, that paints it.
const LEAST_COVERAGE: u8 = 2;
/// How many times more closely than `tiny-skia`'s own painter a stroke's outline follows a curve.
const STROKE_PRECISION: f32 = 32.0;

/// Renders `source` at scale 1, as it is baked.
///
/// # Errors
/// As `rasterize_at`.
pub fn rasterize(source: &str) -> Result<Picture, String> {
    rasterize_at(source, 1.0)
}

/// Renders `source` at `scale` pixels to each of its own, the canvas being its width and height
/// times that and rounded, as Godot's loader makes it.
///
/// # Errors
/// Says what the parser found wrong, what it draws that this program does not paint, or that the
/// canvas cannot be made.
pub fn rasterize_at(source: &str, scale: f32) -> Result<Picture, String> {
    let options = usvg::roxmltree::ParsingOptions {
        allow_dtd: true,
        ..usvg::roxmltree::ParsingOptions::default()
    };
    let xml = usvg::roxmltree::Document::parse_with_options(source, options)
        .map_err(|e| e.to_string())?;
    unpainted::refuse(&xml)?;
    let (picture, warnings) = unpainted::listened(|| render(&xml, scale));
    let picture = picture?;
    match warnings.first() {
        Some(warning) => Err(format!("a part of it would be left out: {warning}")),
        None => Ok(picture),
    }
}

fn render(xml: &usvg::roxmltree::Document, scale: f32) -> Result<Picture, String> {
    let tree =
        usvg::Tree::from_xmltree(xml, &usvg::Options::default(), &usvg::Resolvers::default())
            .map_err(|e| e.to_string())?;
    let size = tree.size();
    let (width, height) = (
        canvas_side(size.width() * scale),
        canvas_side(size.height() * scale),
    );
    let mut canvas = Canvas::new(width, height, false)?;
    #[allow(clippy::cast_precision_loss, reason = "a canvas side is at most 16384")]
    let onto = Transform::from_scale(width as f32 / size.width(), height as f32 / size.height());
    canvas.group(tree.root(), onto)?;
    let mut data = canvas.pixels.take();
    straighten(&mut data);
    Ok(Picture {
        width: i32::try_from(width).map_err(|e| e.to_string())?,
        height: i32::try_from(height).map_err(|e| e.to_string())?,
        data,
    })
}

#[allow(
    clippy::cast_possible_truncation,
    clippy::cast_sign_loss,
    reason = "clamped to 1..=16384 first"
)]
fn canvas_side(length: f32) -> u32 {
    length.round().clamp(1.0, 16384.0) as u32
}

/// A canvas being painted, its color multiplied by alpha.
struct Canvas {
    width: u32,
    height: u32,
    pixels: Pixmap,
    /// Whether this is a clip path's shape, whose rectangles round a half down.
    clipping: bool,
}

impl Canvas {
    fn new(width: u32, height: u32, clipping: bool) -> Result<Self, String> {
        let pixels =
            Pixmap::new(width, height).ok_or_else(|| format!("no canvas of {width}x{height}"))?;
        Ok(Self {
            width,
            height,
            pixels,
            clipping,
        })
    }

    fn group(&mut self, group: &usvg::Group, transform: Transform) -> Result<(), String> {
        for node in group.children() {
            match node {
                usvg::Node::Group(child) => self.child_group(child, transform)?,
                usvg::Node::Path(path)
                    if solid(path)
                        || snapped_rectangle(path.data(), transform, false).is_some() =>
                {
                    self.path(path, transform);
                }
                usvg::Node::Path(_) => self.path_by_resvg(node, transform),
                usvg::Node::Image(_) | usvg::Node::Text(_) => {
                    return Err("an image or a text is not painted by this program".to_owned());
                }
            }
        }
        Ok(())
    }

    /// A group with an opacity or a clip is painted on a canvas of its own and laid over this one.
    fn child_group(&mut self, group: &usvg::Group, transform: Transform) -> Result<(), String> {
        if group.mask().is_some() || !group.filters().is_empty() {
            return Err("a mask or a filter is not painted by this program".to_owned());
        }
        if group.blend_mode() != usvg::BlendMode::Normal {
            return Err("a blend mode is not painted by this program".to_owned());
        }
        let inner = transform.pre_concat(group.transform());
        let opacity = group.opacity().get();
        if opacity >= 1.0 && group.clip_path().is_none() {
            return self.group(group, inner);
        }
        let mut layer = Self::new(self.width, self.height, self.clipping)?;
        layer.group(group, inner)?;
        if let Some(clip) = group.clip_path() {
            let coverage = self.clip_coverage(clip, inner)?;
            layer.keep(&coverage);
        }
        self.lay(&layer, alpha_of(opacity));
        Ok(())
    }

    /// A path painted by its own coverage, fill and stroke in the order the drawing asks.
    fn path(&mut self, path: &usvg::Path, transform: Transform) {
        if !path.is_visible() {
            return;
        }
        let stroke_first = path.paint_order() == usvg::PaintOrder::StrokeAndFill;
        for filling in [!stroke_first, stroke_first] {
            if filling {
                let Some(fill) = path.fill() else { continue };
                let rule = match fill.rule() {
                    usvg::FillRule::NonZero => FillRule::Winding,
                    usvg::FillRule::EvenOdd => FillRule::EvenOdd,
                };
                let coverage = match snapped_rectangle(path.data(), transform, self.clipping) {
                    Some(corners) => Some(self.rectangle(corners)),
                    None => self.coverage(path.data(), rule, transform),
                };
                if let Some(coverage) = coverage {
                    self.paint(fill.paint(), fill.opacity(), &coverage, transform);
                }
            } else {
                let Some(stroke) = path.stroke() else {
                    continue;
                };
                let precision =
                    STROKE_PRECISION * tiny_skia::PathStroker::compute_resolution_scale(&transform);
                let pen = stroke.to_tiny_skia();
                // tiny-skia's outline is of the whole path: the dashes are cut out of it first.
                let dashed = pen
                    .dash
                    .as_ref()
                    .and_then(|dash| path.data().dash(dash, precision));
                let coverage = dashed
                    .as_ref()
                    .unwrap_or_else(|| path.data())
                    .stroke(&pen, precision)
                    .and_then(|outline| self.coverage(&outline, FillRule::Winding, transform));
                if let Some(coverage) = coverage {
                    self.paint(stroke.paint(), stroke.opacity(), &coverage, transform);
                }
            }
        }
    }

    /// Any other path with a gradient, which `resvg` paints whole, edge and all.
    fn path_by_resvg(&mut self, node: &usvg::Node, transform: Transform) {
        // resvg moves a lone node to its own corner; the move is taken back.
        if let Some(bounds) = node.abs_layer_bounding_box() {
            resvg::render_node(
                node,
                transform.pre_translate(bounds.x(), bounds.y()),
                &mut self.pixels.as_mut(),
            );
        }
    }

    /// How much of each pixel the path covers, 0 to 255; `None` for a path with no area.
    fn coverage(&self, path: &Path, rule: FillRule, transform: Transform) -> Option<Vec<u8>> {
        let placed = in_64ths(&path.clone().transform(transform)?)?;
        let (wide, high) = (self.width * SAMPLES, self.height * SAMPLES);
        let mut fine = Mask::new(wide, high)?;
        #[allow(clippy::cast_precision_loss, reason = "a small whole number")]
        let finer = Transform::from_scale(SAMPLES as f32, SAMPLES as f32);
        fine.fill_path(&placed, rule, true, finer);
        let (width, side) = (self.width as usize, SAMPLES as usize);
        let mut sums = vec![0_u32; width * self.height as usize];
        for (y, row) in fine.data().chunks(wide as usize).enumerate() {
            let into = &mut sums[(y / side) * width..][..width];
            for (sum, block) in into.iter_mut().zip(row.chunks(side)) {
                *sum += block.iter().map(|&v| u32::from(v)).sum::<u32>();
            }
        }
        // The remainder is cut off, not rounded.
        Some(
            sums.into_iter()
                .map(|sum| u8::try_from(sum / (SAMPLES * SAMPLES)).unwrap_or(255))
                .collect(),
        )
    }

    /// The coverage of a rectangle of whole pixels: all or nothing.
    fn rectangle(&self, [left, top, right, bottom]: [i64; 4]) -> Vec<u8> {
        let mut coverage = vec![0; self.width as usize * self.height as usize];
        let clamp = |v: i64, most: u32| usize::try_from(v.clamp(0, i64::from(most))).unwrap_or(0);
        let (left, right) = (clamp(left, self.width), clamp(right, self.width));
        for y in clamp(top, self.height)..clamp(bottom, self.height) {
            coverage[y * self.width as usize..][left..right].fill(255);
        }
        coverage
    }

    /// Blends a paint over the canvas where `coverage` says.
    fn paint(
        &mut self,
        paint: &usvg::Paint,
        opacity: usvg::Opacity,
        coverage: &[u8],
        transform: Transform,
    ) {
        if let usvg::Paint::Color(color) = paint {
            let alpha = alpha_of(opacity.get());
            let source = [
                times(color.red, alpha),
                times(color.green, alpha),
                times(color.blue, alpha),
                alpha,
            ];
            self.blend(coverage, |_| source);
        } else if let Some(layer) = self.in_gradient(paint, opacity, transform) {
            let colors = layer.data().as_chunks::<4>().0;
            self.blend(coverage, |index| colors[index]);
        }
    }

    /// Blends over each pixel covered what `source` has for it, color multiplied by alpha.
    fn blend(&mut self, coverage: &[u8], source: impl Fn(usize) -> [u8; 4]) {
        let pixels = self.pixels.data_mut().chunks_mut(4);
        for (index, (pixel, &covered)) in pixels.zip(coverage).enumerate() {
            if covered >= LEAST_COVERAGE {
                over(pixel, source(index).map(|channel| times(channel, covered)));
            }
        }
    }

    /// The whole canvas in a gradient's colors, sampled where the drawing places them; `None` for
    /// a paint that is no gradient.
    fn in_gradient(
        &self,
        paint: &usvg::Paint,
        opacity: usvg::Opacity,
        transform: Transform,
    ) -> Option<Pixmap> {
        let mut shader = shader(paint, opacity)?;
        shader.transform(transform);
        let mut layer = Pixmap::new(self.width, self.height)?;
        #[allow(clippy::cast_precision_loss, reason = "a canvas side is at most 16384")]
        let whole = Rect::from_xywh(0.0, 0.0, self.width as f32, self.height as f32)?;
        let paint = tiny_skia::Paint {
            shader,
            anti_alias: false,
            ..tiny_skia::Paint::default()
        };
        layer.fill_rect(whole, &paint, Transform::identity(), None);
        Some(layer)
    }

    /// What the clip path lets through of each pixel.
    fn clip_coverage(
        &self,
        clip: &usvg::ClipPath,
        transform: Transform,
    ) -> Result<Vec<u8>, String> {
        if clip.clip_path().is_some() {
            return Err("a clip of a clip is not painted by this program".to_owned());
        }
        let mut shape = Self::new(self.width, self.height, true)?;
        shape.group(clip.root(), transform.pre_concat(clip.transform()))?;
        Ok(shape.pixels.data().chunks(4).map(|p| p[3]).collect())
    }

    fn keep(&mut self, coverage: &[u8]) {
        let pixels = self.pixels.data_mut().chunks_mut(4);
        for (pixel, &covered) in pixels.zip(coverage) {
            for channel in pixel {
                *channel = times(*channel, covered);
            }
        }
    }

    fn lay(&mut self, layer: &Self, alpha: u8) {
        let pixels = self.pixels.data_mut().chunks_mut(4);
        for (pixel, from) in pixels.zip(layer.pixels.data().chunks(4)) {
            if from[3] != 0 {
                let source = [from[0], from[1], from[2], from[3]];
                over(pixel, source.map(|channel| times(channel, alpha)));
            }
        }
    }
}

/// A gradient as `resvg` hands it to `tiny-skia`.
fn shader(paint: &usvg::Paint, opacity: usvg::Opacity) -> Option<Shader<'static>> {
    let stops = |gradient: &[usvg::Stop]| {
        gradient
            .iter()
            .map(|stop| {
                let color = stop.color();
                let alpha = alpha_of(stop.opacity().get() * opacity.get());
                GradientStop::new(
                    stop.offset().get(),
                    Color::from_rgba8(color.red, color.green, color.blue, alpha),
                )
            })
            .collect::<Vec<_>>()
    };
    let spread = |method| match method {
        usvg::SpreadMethod::Pad => SpreadMode::Pad,
        usvg::SpreadMethod::Reflect => SpreadMode::Reflect,
        usvg::SpreadMethod::Repeat => SpreadMode::Repeat,
    };
    match paint {
        usvg::Paint::LinearGradient(line) => LinearGradient::new(
            (line.x1(), line.y1()).into(),
            (line.x2(), line.y2()).into(),
            stops(line.stops()),
            spread(line.spread_method()),
            line.transform(),
        ),
        usvg::Paint::RadialGradient(disc) => RadialGradient::new(
            (disc.fx(), disc.fy()).into(),
            disc.fr().get(),
            (disc.cx(), disc.cy()).into(),
            disc.r().get(),
            stops(disc.stops()),
            spread(disc.spread_method()),
            disc.transform(),
        ),
        usvg::Paint::Color(_) | usvg::Paint::Pattern(_) => None,
    }
}

/// Whether every paint of the path is one color.
fn solid(path: &usvg::Path) -> bool {
    let color = |paint: &usvg::Paint| matches!(paint, usvg::Paint::Color(_));
    path.fill().is_none_or(|fill| color(fill.paint()))
        && path.stroke().is_none_or(|stroke| color(stroke.paint()))
}

/// The path with each point cut down to a 64th of a pixel, as `ThorVG` keeps it.
fn in_64ths(path: &Path) -> Option<Path> {
    let cut = |v: f32| (v * 64.0).trunc() / 64.0;
    let at = |p: Point| (cut(p.x), cut(p.y));
    let mut out = PathBuilder::new();
    for segment in path.segments() {
        match segment {
            PathSegment::MoveTo(p) => out.move_to(at(p).0, at(p).1),
            PathSegment::LineTo(p) => out.line_to(at(p).0, at(p).1),
            PathSegment::QuadTo(a, p) => out.quad_to(at(a).0, at(a).1, at(p).0, at(p).1),
            PathSegment::CubicTo(a, b, p) => {
                out.cubic_to(at(a).0, at(a).1, at(b).0, at(b).1, at(p).0, at(p).1);
            }
            PathSegment::Close => out.close(),
        }
    }
    out.finish()
}

/// The corners (left, top, right, bottom, in whole pixels) of a path that is one upright
/// rectangle: a move, three lines and the close.
fn snapped_rectangle(data: &Path, transform: Transform, clipping: bool) -> Option<[i64; 4]> {
    let mut points: Vec<Point> = Vec::with_capacity(4);
    let mut closed = false;
    for segment in data.segments() {
        match segment {
            PathSegment::MoveTo(p) if points.is_empty() => points.push(p),
            PathSegment::LineTo(p) if !points.is_empty() && !closed => points.push(p),
            PathSegment::Close if !closed => closed = true,
            _ => return None,
        }
    }
    if points.len() != 4 || !closed {
        return None;
    }
    transform.map_points(&mut points);
    let across = Point::from_xy(points[0].x, points[2].y);
    let down = Point::from_xy(points[2].x, points[0].y);
    let upright =
        (points[1] == across && points[3] == down) || (points[1] == down && points[3] == across);
    if !upright {
        return None;
    }
    let (first, third) = (points[0], points[2]);
    Some(
        [
            first.x.min(third.x),
            first.y.min(third.y),
            first.x.max(third.x),
            first.y.max(third.y),
        ]
        .map(|place| whole(place, clipping)),
    )
}

/// A place rounded to a whole pixel as `ThorVG` rounds it: in a fill from its 64ths with a half
/// going up, in a clip path with a half going to the even pixel.
#[allow(clippy::cast_possible_truncation, reason = "a place on a small canvas")]
fn whole(place: f32, clipping: bool) -> i64 {
    if clipping {
        place.round_ties_even() as i64
    } else {
        ((place * 64.0) as i64 + 32) >> 6
    }
}

#[allow(
    clippy::cast_possible_truncation,
    clippy::cast_sign_loss,
    reason = "an opacity is from 0 to 1"
)]
fn alpha_of(opacity: f32) -> u8 {
    (opacity * 255.0).round() as u8
}

/// `value` times `share` out of 255, to the nearest.
fn times(value: u8, share: u8) -> u8 {
    u8::try_from((u32::from(value) * u32::from(share) + 127) / 255).unwrap_or(255)
}

fn over(pixel: &mut [u8], source: [u8; 4]) {
    let rest = 255 - source[3];
    for (below, above) in pixel.iter_mut().zip(source) {
        *below = above.saturating_add(times(*below, rest));
    }
}

/// From color already multiplied by alpha to straight alpha, the remainder cut off.
fn straighten(data: &mut [u8]) {
    for pixel in data.chunks_mut(4) {
        let alpha = u32::from(pixel[3]);
        if alpha == 0 || alpha == 255 {
            continue;
        }
        for channel in &mut pixel[..3] {
            *channel = u8::try_from((u32::from(*channel) * 255 / alpha).min(255)).unwrap_or(255);
        }
    }
}
