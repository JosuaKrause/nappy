//! What the browser answers later.

use super::listen::Heard;
use super::storage::said;
use paint::SheetId;
use std::cell::RefCell;
use std::rc::Rc;
use wasm_bindgen::prelude::*;
use web_sys::{
    Blob, ColorSpaceConversion, ImageBitmap, ImageBitmapOptions, PremultiplyAlpha, Response, Window,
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
    let (window, asked) = (window.clone(), Ok(window.fetch_with_str(address)));
    let (no_answer, no_file, no_picture) = (tell.clone(), tell.clone(), tell.clone());
    let decode = move |blob: JsValue| {
        let how = ImageBitmapOptions::new();
        how.set_premultiply_alpha(PremultiplyAlpha::None);
        how.set_color_space_conversion(ColorSpaceConversion::None);
        let blob: Blob = blob.unchecked_into();
        let picture = window.create_image_bitmap_with_blob_and_image_bitmap_options(&blob, &how);
        let came = move |picture: JsValue| tell(Ok(picture.unchecked_into()));
        when(picture, came, move |why| no_picture(Err(why)));
    };
    let read = move |answer: JsValue| {
        let answer: Response = answer.unchecked_into();
        if answer.ok() {
            when(answer.blob(), decode, move |why| no_file(Err(why)));
        } else {
            no_file(Err(format!("the server answered {}", answer.status())));
        }
    };
    when(asked, read, move |why| no_answer(Err(why)));
}

/// What waits for the texts, and the texts that came so far.
struct Waiting<Then> {
    texts: Vec<Option<String>>,
    then: Option<Then>,
}

/// Fetches texts side by side and hands all of them to `then` at once, in the order they were asked for. One that does not
/// come stops the page, which says so: there is no game without it.
pub(super) fn fetch_texts(
    window: &Window,
    addresses: &[&'static str],
    then: impl FnOnce(Vec<String>) + 'static,
) {
    if addresses.is_empty() {
        return then(Vec::new());
    }
    let waiting = Rc::new(RefCell::new(Waiting {
        texts: vec![None; addresses.len()],
        then: Some(then),
    }));
    for (line, address) in addresses.iter().copied().enumerate() {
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
        let did_not_come = move |why: String| panic!("{address} did not load: {why}");
        let read = move |answer: JsValue| {
            let answer: Response = answer.unchecked_into();
            if answer.ok() {
                when(answer.text(), came, did_not_come);
            } else {
                did_not_come(format!("the server answered {}", answer.status()));
            }
        };
        when(Ok(window.fetch_with_str(address)), read, did_not_come);
    }
}
