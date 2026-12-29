//! What the browser answers later.

use super::listen::Heard;
use super::storage::said;
use crate::silence::{LOOK_EVERY_MS, Silence};
use paint::SheetId;
use std::cell::{Cell, RefCell};
use std::rc::Rc;
use wasm_bindgen::prelude::*;
use web_sys::{
    AbortController, Blob, ColorSpaceConversion, Document, ImageBitmap, ImageBitmapOptions,
    PremultiplyAlpha, ReadableStream, ReadableWritablePair, RequestInit, Response, TransformStream,
    TransformStreamDefaultController, Transformer, Window,
};

/// Calls one of the two once `asked` is answered.
fn when(
    asked: Result<js_sys::Promise, JsValue>,
    came: impl FnOnce(JsValue) + 'static,
    failed: impl FnOnce(String) + 'static,
) {
    let asked = match asked {
        Ok(asked) => asked,
        Err(why) => return failed(said(&why)),
    };
    let came = Closure::once_into_js(came);
    let failed = Closure::once_into_js(move |why: JsValue| failed(said(&why)));
    let then = js_sys::Reflect::get(&asked, &"then".into());
    let then: js_sys::Function = then.expect("a promise has it").unchecked_into();
    then.call2(&asked, &came, &failed)
        .expect("a promise takes two functions");
}

/// What each piece of an answer goes through on its way.
type Passes = Closure<dyn FnMut(JsValue, TransformStreamDefaultController)>;

/// **Ends a fetch once nothing has come of it for a while** ([`Silence`]), before its answer or in the middle of it. One
/// that is arriving, however slowly, is left to arrive.
struct Listens {
    window: Window,
    controller: AbortController,
    silence: Rc<Cell<Silence>>,
    /// Told of everything that comes.
    tell: Box<dyn Fn()>,
    /// What each look calls and what the pieces go through, both let go of once the fetch is over.
    look: RefCell<Option<Closure<dyn FnMut()>>>,
    passes: RefCell<Option<Passes>>,
    looks: Cell<Option<i32>>,
}

impl Listens {
    fn begin(window: &Window, tell: Box<dyn Fn()>) -> Result<Rc<Self>, JsValue> {
        let controller = AbortController::new()?;
        let silence = Rc::new(Cell::new(Silence::default()));
        let (ends, heard) = (controller.clone(), Rc::clone(&silence));
        let look = Closure::new(move || {
            let mut now = heard.get();
            if now.look() {
                ends.abort();
            }
            heard.set(now);
        });
        let call = look.as_ref().unchecked_ref();
        let looks =
            window.set_interval_with_callback_and_timeout_and_arguments_0(call, LOOK_EVERY_MS)?;
        Ok(Rc::new(Self {
            window: window.clone(),
            controller,
            silence,
            tell,
            look: RefCell::new(Some(look)),
            passes: RefCell::new(None),
            looks: Cell::new(Some(looks)),
        }))
    }

    /// Something came: the wait begins anew.
    fn anew(&self) {
        let mut now = self.silence.get();
        now.is_broken();
        self.silence.set(now);
        (self.tell)();
    }

    fn over(&self) {
        if let Some(looks) = self.looks.take() {
            self.window.clear_interval_with_handle(looks);
        }
        self.look.take();
        self.passes.take();
    }

    /// The same bytes, each piece of which is heard of as it comes.
    fn through(self: &Rc<Self>, body: &ReadableStream) -> Result<ReadableStream, JsValue> {
        let listens = Rc::downgrade(self);
        let passes = Passes::new(
            move |piece: JsValue, onward: TransformStreamDefaultController| {
                if let Some(listens) = listens.upgrade() {
                    listens.anew();
                }
                // It refuses only once the stream is over, when nobody waits for the piece.
                let _ = onward.enqueue_with_chunk(&piece);
            },
        );
        let how = Transformer::new();
        how.set_transform(passes.as_ref().unchecked_ref());
        let pass = TransformStream::new_with_transformer(&how)?;
        self.passes.replace(Some(passes));
        Ok(body.pipe_through(&ReadableWritablePair::new(
            &pass.readable(),
            &pass.writable(),
        )))
    }

    /// The whole of an answer, as `blob()` gives it.
    fn whole(self: &Rc<Self>, answer: &Response) -> Result<js_sys::Promise, JsValue> {
        let Some(body) = answer.body() else {
            return answer.blob();
        };
        Response::new_with_opt_readable_stream(Some(&self.through(&body)?))?.blob()
    }
}

/// Has the browser begin to fetch a file that is asked for in earnest later, which then takes what has come. A browser that
/// does not know how fetches it later, as if this had not been asked.
pub(super) fn fetch_ahead(document: &Document, address: &str) {
    if address.is_empty() {
        return;
    }
    let (Ok(link), Some(head)) = (document.create_element("link"), document.head()) else {
        return;
    };
    let how = [
        ("rel", "preload"),
        ("as", "fetch"),
        ("crossorigin", "anonymous"),
        ("href", address),
    ];
    if how
        .iter()
        .all(|(name, value)| link.set_attribute(name, value).is_ok())
    {
        let _ = head.append_child(&link);
    }
}

/// Fetches a file and hands over the whole of it, or why it did not come: a fetch nothing comes of for a while is ended.
/// `heard` is called for each piece that comes.
fn fetch_whole(
    window: &Window,
    address: &str,
    heard: impl Fn() + 'static,
    came: impl FnOnce(Blob) + 'static,
    failed: impl Fn(String) + Clone + 'static,
) {
    let listens = match Listens::begin(window, Box::new(heard)) {
        Ok(listens) => listens,
        Err(why) => return failed(said(&why)),
    };
    let how = RequestInit::new();
    how.set_signal(Some(&listens.controller.signal()));
    let asked = Ok(window.fetch_with_str_and_init(address, &how));
    // However the fetch ends, the wait for it ends with it.
    let gave_up = {
        let listens = Rc::clone(&listens);
        move |why: String| {
            let why = if listens.controller.signal().aborted() {
                format!("nothing came of it for {} s", Silence::seconds())
            } else {
                why
            };
            listens.over();
            failed(why);
        }
    };
    let (no_answer, no_file) = (gave_up.clone(), gave_up.clone());
    let arrived = Rc::clone(&listens);
    let whole = move |blob: JsValue| {
        arrived.over();
        came(blob.unchecked_into());
    };
    let read = move |answer: JsValue| {
        let answer: Response = answer.unchecked_into();
        if answer.ok() {
            listens.anew();
            when(listens.whole(&answer), whole, no_file);
        } else {
            gave_up(format!("the server answered {}", answer.status()));
        }
    };
    when(asked, read, no_answer);
}

/// Fetches a sheet and has the browser decode it beside the game's own work. Its colors come as they stand in the file.
pub(super) fn fetch_a_picture(
    window: &Window,
    address: &str,
    sheet: SheetId,
    heard: &Rc<RefCell<Heard>>,
) {
    let tell = {
        let heard = Rc::clone(heard);
        move |answer: Result<ImageBitmap, String>| heard.borrow_mut().sheets.push((sheet, answer))
    };
    let (no_file, no_picture) = (tell.clone(), tell.clone());
    let on = window.clone();
    let decode = move |blob: Blob| {
        let how = ImageBitmapOptions::new();
        how.set_premultiply_alpha(PremultiplyAlpha::None);
        how.set_color_space_conversion(ColorSpaceConversion::None);
        let picture = on.create_image_bitmap_with_blob_and_image_bitmap_options(&blob, &how);
        let came = move |picture: JsValue| tell(Ok(picture.unchecked_into()));
        when(picture, came, move |why| no_picture(Err(why)));
    };
    let pieces = Rc::clone(heard);
    let a_piece = move || pieces.borrow_mut().pieces.push(sheet);
    fetch_whole(window, address, a_piece, decode, move |why| {
        no_file(Err(why));
    });
}

/// What waits for the texts, and the texts that came so far.
struct Waiting<Then> {
    texts: Vec<Option<String>>,
    then: Option<Then>,
}

/// Fetches texts side by side and hands all of them to `then` at once, in the order they were asked for. One that does not
/// come, or falls silent, stops the page, which says so: there is no game without it. `files` are their plain names, and
/// they `lie` under these.
pub(super) fn fetch_texts(
    window: &Window,
    files: &[&'static str],
    lie: &[String],
    then: impl FnOnce(Vec<String>) + 'static,
) {
    if files.is_empty() {
        return then(Vec::new());
    }
    let waiting = Rc::new(RefCell::new(Waiting {
        texts: vec![None; files.len()],
        then: Some(then),
    }));
    for (line, (file, address)) in files.iter().copied().zip(lie).enumerate() {
        let waiting = Rc::clone(&waiting);
        let came = move |text: JsValue| {
            let mut now = waiting.borrow_mut();
            now.texts[line] = Some(text.as_string().unwrap_or_default());
            if now.texts.iter().all(Option::is_some) {
                let texts = now.texts.drain(..).flatten().collect();
                let then = now.then.take();
                drop(now);
                if let Some(then) = then {
                    then(texts);
                }
            }
        };
        let did_not_come = move |why: String| panic!("{file} did not load: {why}");
        let read = move |blob: Blob| when(Ok(blob.text()), came, did_not_come);
        fetch_whole(window, address, || {}, read, did_not_come);
    }
}
