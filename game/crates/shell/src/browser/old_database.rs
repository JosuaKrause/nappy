//! The old game's files. Its engine keeps them in a database of the browser's named after the folder, in a store
//! `FILE_DATA`, each under its path with its bytes in `contents`. **They are only ever read**: the database is opened as
//! it is, and looked into for reading alone.

use super::listen::Heard;
use crate::old_files::{DATABASE, path_of};
use js_sys::{ArrayBuffer, Uint8Array};
use std::cell::RefCell;
use std::rc::Rc;
use wasm_bindgen::prelude::*;
use web_sys::{Event, IdbDatabase, IdbOpenDbRequest, IdbRequest, Window};

const STORE: &str = "FILE_DATA";

/// Tells what came of one file, `None` for every way it can fail, and only once.
#[derive(Clone)]
struct Tells {
    name: Rc<RefCell<Option<String>>>,
    heard: Rc<RefCell<Heard>>,
}

impl Tells {
    fn tell(&self, bytes: Option<Vec<u8>>) {
        if let Some(name) = self.name.borrow_mut().take() {
            self.heard.borrow_mut().old_files.push((name, bytes));
        }
    }
}

pub(super) fn read(window: &Window, name: String, heard: &Rc<RefCell<Heard>>) {
    let path = path_of(&name);
    let tells = Tells {
        name: Rc::new(RefCell::new(Some(name))),
        heard: Rc::clone(heard),
    };
    if open(window, path, &tells).is_none() {
        tells.tell(None);
    }
}

fn open(window: &Window, path: String, tells: &Tells) -> Option<()> {
    let asked: IdbOpenDbRequest = window.indexed_db().ok()??.open(DATABASE).ok()?;
    let (made_new, opened) = (asked.clone(), asked.clone());
    // There is no old game here, and none is left behind: a database that is only now made is taken back.
    let on_new = Closure::once_into_js(move |_: Event| {
        if let Some(change) = made_new.transaction() {
            let _ = change.abort();
        }
    });
    asked.set_onupgradeneeded(Some(on_new.unchecked_ref()));
    let on_failed = no(tells);
    asked.set_onerror(Some(on_failed.unchecked_ref()));
    let on_opened = {
        let tells = tells.clone();
        Closure::once_into_js(move |_: Event| {
            let base = opened.result().map(JsCast::unchecked_into::<IdbDatabase>);
            let asked = base.ok().and_then(|base| get(&base, &path, &tells));
            if asked.is_none() {
                tells.tell(None);
            }
        })
    };
    asked.set_onsuccess(Some(on_opened.unchecked_ref()));
    Some(())
}

fn no(tells: &Tells) -> JsValue {
    let tells = tells.clone();
    Closure::once_into_js(move |_: Event| tells.tell(None))
}

fn get(base: &IdbDatabase, path: &str, tells: &Tells) -> Option<()> {
    let store = base
        .transaction_with_str(STORE)
        .and_then(|reading| reading.object_store(STORE));
    let asked: Option<IdbRequest> = store.and_then(|store| store.get(&path.into())).ok();
    // The old game must be able to open it anew while this page is there.
    base.close();
    let asked = asked?;
    let (answered, there) = (asked.clone(), tells.clone());
    let on_read = Closure::once_into_js(move |_: Event| {
        let file = answered.result().unwrap_or_default();
        let bytes = js_sys::Reflect::get(&file, &"contents".into()).ok();
        there.tell(bytes.and_then(|bytes| bytes_of(&bytes)));
    });
    asked.set_onsuccess(Some(on_read.unchecked_ref()));
    asked.set_onerror(Some(no(tells).unchecked_ref()));
    Some(())
}

/// The bytes of any view of them: the old engine writes an `Int8Array`.
fn bytes_of(view: &JsValue) -> Option<Vec<u8>> {
    if !ArrayBuffer::is_view(view) {
        return None;
    }
    let part = |name: &str| js_sys::Reflect::get(view, &name.into()).ok();
    let from = part("byteOffset")?.as_f64()? as u32;
    let length = part("byteLength")?.as_f64()? as u32;
    let bytes = Uint8Array::new_with_byte_offset_and_length(&part("buffer")?, from, length);
    Some(bytes.to_vec())
}
