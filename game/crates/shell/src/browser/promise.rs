//! What the browser answers later.

use super::listen::Heard;
use super::storage::said;
use crate::sheets::NO_ANSWER_AFTER_MS;
use paint::SheetId;
use std::cell::RefCell;
use std::rc::Rc;
use wasm_bindgen::prelude::*;
use web_sys::{
    AbortSignal, Blob, ColorSpaceConversion, ImageBitmap, ImageBitmapOptions, PremultiplyAlpha,
    RequestInit, Response, Window,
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
    // The signal ends the fetch and the reading of what it brought alike.
    let how = RequestInit::new();
    how.set_signal(Some(&AbortSignal::timeout_with_u32(NO_ANSWER_AFTER_MS)));
    let asked = Ok(window.fetch_with_str_and_init(address, &how));
    let window = window.clone();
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
