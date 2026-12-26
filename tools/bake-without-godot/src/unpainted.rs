//! What a drawing asks for that this program would leave out without a word, so that the bake
//! stops and names it instead.
//!
//! The reader (`usvg`) drops an element it does not know or was built without (a text), a reference
//! to nothing and an attribute it does not read, and it warns about a value it cannot read and goes
//! on. So the drawing is held to the elements and attributes that are painted before the reader
//! sees it, and whatever the reader warns of while it reads and paints stops the bake too.

use std::cell::RefCell;
use std::collections::HashMap;

use resvg::usvg::roxmltree::{Document, Node};

const SVG: &str = "http://www.w3.org/2000/svg";
const XLINK: &str = "http://www.w3.org/1999/xlink";

const GRADIENTS: [&str; 2] = ["linearGradient", "radialGradient"];

/// The elements that are painted, or that say how one is painted.
const ELEMENTS: [&str; 14] = [
    "svg",
    "g",
    "defs",
    "path",
    "rect",
    "circle",
    "ellipse",
    "polygon",
    "polyline",
    "line",
    "clipPath",
    "linearGradient",
    "radialGradient",
    "stop",
];

/// Words about the drawing; nothing inside them is painted by anything.
const NOTES: [&str; 3] = ["title", "desc", "metadata"];

/// What may be written as an attribute or in a `style`.
const PROPERTIES: [&str; 20] = [
    "clip-path",
    "clip-rule",
    "color",
    "display",
    "fill",
    "fill-opacity",
    "fill-rule",
    "opacity",
    "paint-order",
    "shape-rendering",
    "stop-color",
    "stop-opacity",
    "stroke",
    "stroke-dasharray",
    "stroke-dashoffset",
    "stroke-linecap",
    "stroke-linejoin",
    "stroke-miterlimit",
    "stroke-opacity",
    "stroke-width",
];

/// What else may be written as an attribute: the shapes' measures and the gradients'.
const ATTRIBUTES: [&str; 28] = [
    "clipPathUnits",
    "cx",
    "cy",
    "d",
    "fr",
    "fx",
    "fy",
    "gradientTransform",
    "gradientUnits",
    "height",
    "id",
    "offset",
    "points",
    "preserveAspectRatio",
    "r",
    "rx",
    "ry",
    "spreadMethod",
    "transform",
    "version",
    "viewBox",
    "width",
    "x",
    "x1",
    "x2",
    "y",
    "y1",
    "y2",
];

/// Each id of the drawing and the element that has it.
type Ids<'a> = HashMap<&'a str, &'a str>;

/// Refuses a drawing that holds an element, an attribute or a reference that would not be painted.
///
/// # Errors
/// Names what it is.
pub fn refuse(xml: &Document) -> Result<(), String> {
    let mut ids = Ids::new();
    for node in xml.descendants().filter(Node::is_element) {
        if let Some(id) = node.attribute("id") {
            ids.entry(id).or_insert_with(|| node.tag_name().name());
        }
    }
    // Every element first, so that a text is named as one and not for the font set round it.
    let mut painted = Vec::new();
    elements(xml.root_element(), true, &mut painted)?;
    painted
        .into_iter()
        .try_for_each(|node| attributes(node, &ids))
}

fn elements<'a, 'input>(
    node: Node<'a, 'input>,
    root: bool,
    painted: &mut Vec<Node<'a, 'input>>,
) -> Result<(), String> {
    let name = node.tag_name().name();
    let is_svg = node.tag_name().namespace() == Some(SVG);
    if is_svg && NOTES.contains(&name) {
        return Ok(());
    }
    // An `svg` inside the drawing is not one of them: it is a picture of its own with its own edges.
    if !is_svg || !ELEMENTS.contains(&name) || (name == "svg") != root {
        return Err(format!(
            "the element <{name}> is not painted by this program"
        ));
    }
    painted.push(node);
    node.children()
        .filter(Node::is_element)
        .try_for_each(|child| elements(child, false, painted))
}

fn attributes(node: Node, ids: &Ids) -> Result<(), String> {
    let name = node.tag_name().name();
    for given in node.attributes() {
        match given.namespace() {
            None | Some(SVG) => attribute(name, given.name(), given.value(), ids)?,
            Some(XLINK) if given.name() == "href" => {
                attribute(name, given.name(), given.value(), ids)?;
            }
            // Another program's own notes, and `xml:space`.
            Some(_) => {}
        }
    }
    Ok(())
}

fn attribute(element: &str, name: &str, value: &str, ids: &Ids) -> Result<(), String> {
    let value = value.trim();
    if name == "href" {
        if !GRADIENTS.contains(&element) {
            return Err(format!(
                "a reference from <{element}> ('{value}') is not painted by this program"
            ));
        }
        return find(value.strip_prefix('#'), value, &GRADIENTS, ids);
    }
    if name == "style" {
        for declaration in value.split(';').map(str::trim).filter(|d| !d.is_empty()) {
            let (property, value) = declaration.split_once(':').unwrap_or((declaration, ""));
            let property = property.trim();
            if !PROPERTIES.contains(&property) {
                return Err(format!(
                    "the style property '{property}' is not painted by this program"
                ));
            }
            reference(property, value.trim(), ids)?;
        }
        return Ok(());
    }
    if PROPERTIES.contains(&name) {
        return reference(name, value, ids);
    }
    if ATTRIBUTES.contains(&name) {
        return Ok(());
    }
    Err(format!(
        "the attribute '{name}' of <{element}> is not painted by this program"
    ))
}

/// A property that names another part of the drawing has to name one that is there and fits.
fn reference(property: &str, value: &str, ids: &Ids) -> Result<(), String> {
    let Some(rest) = value.strip_prefix("url(") else {
        if property == "clip-path" && value != "none" {
            return Err(format!(
                "the clip-path '{value}' is not painted by this program"
            ));
        }
        return Ok(());
    };
    let id = rest
        .split_once(')')
        .and_then(|(inside, _)| inside.trim().trim_matches(['\'', '"']).strip_prefix('#'));
    let wanted: &[&str] = match property {
        "clip-path" => &["clipPath"],
        "fill" | "stroke" => &GRADIENTS,
        _ => &[],
    };
    find(id, value, wanted, ids)
}

fn find(id: Option<&str>, value: &str, wanted: &[&str], ids: &Ids) -> Result<(), String> {
    match id.and_then(|id| ids.get(id)) {
        Some(found) if wanted.contains(found) => Ok(()),
        Some(found) => Err(format!(
            "'{value}' names a <{found}>, which is not painted from there"
        )),
        None => Err(format!(
            "'{value}' is a broken reference: nothing in the drawing has that id"
        )),
    }
}

thread_local! {
    static HEARD: RefCell<Vec<String>> = const { RefCell::new(Vec::new()) };
}

/// Keeps what the reader and the painter warn of, each thread its own.
struct Listener;

impl log::Log for Listener {
    fn enabled(&self, metadata: &log::Metadata) -> bool {
        metadata.level() <= log::Level::Warn
    }

    fn log(&self, record: &log::Record) {
        let theirs = record.target().starts_with("usvg") || record.target().starts_with("resvg");
        if theirs && self.enabled(record.metadata()) {
            HEARD.with_borrow_mut(|heard| heard.push(record.args().to_string()));
        }
    }

    fn flush(&self) {}
}

/// Runs `read` and gives back, beside its answer, what was warned of on this thread meanwhile.
pub fn listened<T>(read: impl FnOnce() -> T) -> (T, Vec<String>) {
    static LISTENER: Listener = Listener;
    // Refused from the second call on, when the listener is in place.
    let _ = log::set_logger(&LISTENER);
    log::set_max_level(log::LevelFilter::Warn);
    HEARD.with_borrow_mut(Vec::clear);
    let answer = read();
    (answer, HEARD.with_borrow_mut(std::mem::take))
}
