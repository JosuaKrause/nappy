//! The browser's `localStorage`.

use crate::Kept;
use wasm_bindgen::JsValue;
use web_sys::Window;

#[derive(Clone, Debug)]
pub(super) struct Storage(Result<web_sys::Storage, String>);

impl Storage {
    /// A browser that lets a page keep nothing says so already when it is asked for the store.
    pub fn new(window: &Window) -> Self {
        let place = window.local_storage().map_err(|why| said(&why));
        Self(place.and_then(|place| place.ok_or_else(|| "this browser keeps nothing".to_owned())))
    }

    fn place(&self) -> Result<&web_sys::Storage, String> {
        self.0.as_ref().map_err(Clone::clone)
    }
}

/// A browser's error in its own words.
pub(super) fn said(why: &JsValue) -> String {
    let words = js_sys::Reflect::get(why, &"message".into());
    let words = words.ok().and_then(|words| words.as_string());
    words.unwrap_or_else(|| format!("{why:?}"))
}

impl Kept for Storage {
    fn get(&self, name: &str) -> Result<Option<String>, String> {
        self.place()?.get_item(name).map_err(|why| said(&why))
    }
    fn set(&mut self, name: &str, text: &str) -> Result<(), String> {
        self.place()?.set_item(name, text).map_err(|why| said(&why))
    }
    fn remove(&mut self, name: &str) -> Result<(), String> {
        self.place()?.remove_item(name).map_err(|why| said(&why))
    }
}
