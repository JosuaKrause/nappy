//! What the browser tells the page, written down until the next picture.

use crate::keys::{is_taken_from_the_browser, key_of};
use paint::SheetId;
use ports::{Key, Pointer, ScreenInput};
use std::cell::RefCell;
use std::rc::Rc;
use wasm_bindgen::prelude::*;
use web_sys::{
    AddEventListenerOptions, Document, Event, EventTarget, HtmlAnchorElement, HtmlCanvasElement,
    HtmlElement, ImageBitmap, KeyboardEvent, MouseEvent, TouchEvent, VisibilityState, Window,
};

/// What came in, with places in px of the page.
#[derive(Clone, Copy)]
pub(super) enum Raw {
    Down(Pointer, f64, f64),
    Moved(Pointer, f64, f64),
    /// The mouse, with no button down.
    Hovered(f64, f64),
    Up(Pointer, f64, f64),
    Other(ScreenInput),
}

/// All that the callbacks tell.
#[derive(Clone, Default)]
pub(super) struct Heard {
    pub input: Vec<Raw>,
    pub was_hidden: bool,
    pub surface_was_lost: bool,
    pub surface_is_back: bool,
    pub sheets: Vec<(SheetId, Result<ImageBitmap, String>)>,
    /// A sheet for each piece of a file that came.
    pub pieces: Vec<SheetId>,
    pub old_files: Vec<(String, super::old_database::Came)>,
    pub links: Vec<&'static str>,
}

type Told = fn(Pointer, f64, f64) -> Raw;
type Shared = Rc<RefCell<Heard>>;

/// The left button in `MouseEvent.button`, and in `buttons`.
const LEFT: i16 = 0;
const LEFT_IS_HELD: u16 = 1;

/// Has `on` tell `call` of every `kind`, for as long as the page lives. The event may be kept from the browser.
fn hear<Kind: JsCast + 'static>(on: &EventTarget, kind: &str, call: impl Fn(&Kind) + 'static) {
    let call = Closure::<dyn Fn(Event)>::new(move |event: Event| call(event.unchecked_ref()));
    let how = AddEventListenerOptions::new();
    how.set_passive(false);
    let call = call.into_js_value();
    on.add_event_listener_with_callback_and_add_event_listener_options(
        kind,
        call.unchecked_ref(),
        &how,
    )
    .expect("whatever stands in a page can be listened to");
}

pub(super) fn on_click(link: &HtmlElement, heard: &Shared, name: &'static str) {
    let heard = Rc::clone(heard);
    hear(link, "click", move |event: &Event| {
        event.prevent_default();
        heard.borrow_mut().links.push(name);
    });
}

pub(super) fn listen(window: &Window, document: &Document, canvas: &HtmlCanvasElement) -> Shared {
    let heard = Shared::default();
    fingers(canvas, &heard);
    mouse(window, canvas, &heard);
    keys(window, &heard);
    comings(window, document, &heard);
    surface(canvas, &heard);
    heard
}

fn fingers(canvas: &HtmlCanvasElement, heard: &Shared) {
    let kinds: [(&str, Told); 4] = [
        ("touchstart", Raw::Down),
        ("touchmove", Raw::Moved),
        ("touchend", Raw::Up),
        ("touchcancel", Raw::Up),
    ];
    for (kind, told) in kinds {
        let heard = Rc::clone(heard);
        hear(canvas, kind, move |event: &TouchEvent| {
            // No scrolling, no zoom, and no click made of it.
            event.prevent_default();
            let touches = event.changed_touches();
            for touch in (0..touches.length()).filter_map(|line| touches.item(line)) {
                let who = Pointer::Finger(touch.identifier());
                let (x, y) = place(&touch);
                heard.borrow_mut().input.push(told(who, x, y));
            }
        });
    }
}

/// Where a finger or the mouse is, in px of the page, with the fraction a phone reports: web-sys gives whole ones.
fn place(of: &JsValue) -> (f64, f64) {
    let part = |name: &str| {
        let part = js_sys::Reflect::get(of, &name.into()).ok();
        part.and_then(|part| part.as_f64()).unwrap_or_default()
    };
    (part("clientX"), part("clientY"))
}

fn mouse(window: &Window, canvas: &HtmlCanvasElement, heard: &Shared) {
    let down = Rc::clone(heard);
    hear(canvas, "mousedown", move |event: &MouseEvent| {
        if event.button() == LEFT {
            let (x, y) = place(event);
            down.borrow_mut()
                .input
                .push(Raw::Down(Pointer::Mouse, x, y));
        }
    });
    // On the window: a drag that leaves the page is followed, and its end is heard.
    let moved = Rc::clone(heard);
    hear(window, "mousemove", move |event: &MouseEvent| {
        let (x, y) = place(event);
        let heard = if event.buttons() & LEFT_IS_HELD != 0 {
            Raw::Moved(Pointer::Mouse, x, y)
        } else {
            Raw::Hovered(x, y)
        };
        moved.borrow_mut().input.push(heard);
    });
    let up = Rc::clone(heard);
    hear(window, "mouseup", move |event: &MouseEvent| {
        if event.button() == LEFT {
            let (x, y) = place(event);
            up.borrow_mut().input.push(Raw::Up(Pointer::Mouse, x, y));
        }
    });
    hear(canvas, "contextmenu", |event: &Event| {
        event.prevent_default()
    });
}

fn keys(window: &Window, heard: &Shared) {
    for (kind, is_down) in [("keydown", true), ("keyup", false)] {
        let heard = Rc::clone(heard);
        hear(window, kind, move |event: &KeyboardEvent| {
            let Some(key) = key_of(&event.code()) else {
                return;
            };
            // Enter on a link that has the keyboard's focus is the link's, which the browser makes a press of it.
            let is_on_a_link = || {
                let on = event.target();
                on.is_some_and(|on| on.has_type::<HtmlAnchorElement>())
            };
            if is_down && key == Key::Enter && is_on_a_link() {
                return;
            }
            if is_taken_from_the_browser(key) {
                event.prevent_default();
            }
            let has_modifier =
                event.shift_key() || event.ctrl_key() || event.alt_key() || event.meta_key();
            heard.borrow_mut().input.push(Raw::Other(ScreenInput::Key {
                key,
                is_down,
                is_repeat: event.repeat(),
                has_modifier,
            }));
        });
    }
}

fn comings(window: &Window, document: &Document, heard: &Shared) {
    for (kind, told) in [
        ("blur", ScreenInput::KeysLost),
        ("focus", ScreenInput::CameBack),
    ] {
        let heard = Rc::clone(heard);
        hear(window, kind, move |_: &Event| {
            heard.borrow_mut().input.push(Raw::Other(told));
        });
    }
    let (heard, page) = (Rc::clone(heard), document.clone());
    hear(document, "visibilitychange", move |_: &Event| {
        let mut heard = heard.borrow_mut();
        let is_seen = page.visibility_state() == VisibilityState::Visible;
        heard.was_hidden |= !is_seen;
        heard.input.push(Raw::Other(if is_seen {
            ScreenInput::CameBack
        } else {
            ScreenInput::Hidden
        }));
    });
}

fn surface(canvas: &HtmlCanvasElement, heard: &Shared) {
    let lost = Rc::clone(heard);
    hear(canvas, "webglcontextlost", move |event: &Event| {
        // Without this the browser never gives it back.
        event.prevent_default();
        lost.borrow_mut().surface_was_lost = true;
    });
    let back = Rc::clone(heard);
    hear(canvas, "webglcontextrestored", move |_: &Event| {
        back.borrow_mut().surface_is_back = true;
    });
}
