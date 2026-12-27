//! **The picture a thought about an event's thing shows**: the part of the thing that is the lesson, laid as the street
//! lays it, never a figure who only stands beside it.
//!
//! - **The dog walker**: the dog alone, from the side, barking: the dog makes the noise, and the walker who holds the
//!   lead makes none.
//! - **The schoolchildren**: three side by side, so the cloud shows a pack of children where one child would be a
//!   passer-by.
//! - Every other look shows its badge's silhouette, over one canvas.
//!
//! Replaces `EventPictures.thought_picture_of()`.

use rows::event_def::Look;
use rows::thought_picture::ThoughtPicture;
use rows::{PictureSizes, barrier_kit, event_pictures};

/// The barking dog on the walker's lead, from the side, cut to what is drawn on it.
const WALKED_DOG: &str = "illustrated/walked-dog/badge";

/// How many children a thought about the schoolchildren shows: three fit the bubble's box by its height as one does.
const CHILDREN: usize = 3;

/// The picture of a thought about a thing drawn as `look`; `force` is whose roadblocks stand on the day.
pub fn thought_picture_of(
    sizes: &PictureSizes,
    look: Look,
    force: barrier_kit::Force,
) -> ThoughtPicture {
    let names = match look {
        Look::DogWalker => vec![WALKED_DOG.to_owned()],
        Look::Schoolchildren => return schoolchildren(sizes),
        _ => event_pictures::silhouette_of(look, force),
    };
    let canvas = names.first().map_or_else(Default::default, |name| {
        event_pictures::native_size(sizes, name)
    });
    ThoughtPicture::overlaid(&names, canvas)
}

/// The pack in the side view it runs in, the two children alternating as they do down the pack, the first child at each
/// end.
fn schoolchildren(sizes: &PictureSizes) -> ThoughtPicture {
    let second = event_pictures::SCHOOLCHILD_B_BY_VIEW
        .iter()
        .find(|(view, _)| *view == "side")
        .expect("every table has its side")
        .1;
    let mut children = ThoughtPicture::default();
    for slot in 0..CHILDREN {
        let child = if slot % 2 == 0 {
            event_pictures::SCHOOLCHILD_A
        } else {
            second
        };
        children.beside(child, event_pictures::native_size(sizes, child));
    }
    children
}

#[cfg(test)]
mod tests;
