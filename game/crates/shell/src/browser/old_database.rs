//! The old game's files. Its engine keeps them in a database of the browser's named after the folder, in a store
//! `FILE_DATA`, each under its path with its bytes in `contents`. **They are only ever read**: the database is opened as
//! it is, and looked into for reading alone.

use super::listen::Heard;
use super::storage::said;
use crate::old_files::{DATABASE, path_of};
use js_sys::{ArrayBuffer, Uint8Array};
use std::cell::{Cell, RefCell};
use std::rc::Rc;
use wasm_bindgen::prelude::*;
use web_sys::{Event, IdbDatabase, IdbOpenDbRequest, IdbRequest, Window};

const STORE: &str = "FILE_DATA";

/// A file's bytes, `None` where the old game has left no such file, or why neither can be said.
pub(super) type Came = Result<Option<Vec<u8>>, String>;

/// Tells what came of one file, and only once.
#[derive(Clone)]
struct Tells {
    name: Rc<RefCell<Option<String>>>,
    heard: Rc<RefCell<Heard>>,
}

impl Tells {
    fn tell(&self, came: Came) {
        if let Some(name) = self.name.borrow_mut().take() {
            self.heard.borrow_mut().old_files.push((name, came));
        }
    }
}

pub(super) fn read(window: &Window, name: String, heard: &Rc<RefCell<Heard>>) {
    let path = path_of(&name);
    let tells = Tells {
        name: Rc::new(RefCell::new(Some(name))),
        heard: Rc::clone(heard),
    };
    if let Err(why) = open(window, path, &tells) {
        tells.tell(Err(why));
    }
}

fn open(window: &Window, path: String, tells: &Tells) -> Result<(), String> {
    let here = window.indexed_db().map_err(|why| said(&why))?;
    let here = here.ok_or("this browser has no database for the page")?;
    let asked: IdbOpenDbRequest = here.open(DATABASE).map_err(|why| said(&why))?;
    let (made_new, opened) = (asked.clone(), asked.clone());
    // There is no old game here, and none is left behind: a database that is only now made is taken back, which the
    // browser then tells as a failure.
    let is_new = Rc::new(Cell::new(false));
    let was_new = Rc::clone(&is_new);
    let on_new = Closure::once_into_js(move |_: Event| {
        is_new.set(true);
        if let Some(change) = made_new.transaction() {
            let _ = change.abort();
        }
    });
    asked.set_onupgradeneeded(Some(on_new.unchecked_ref()));
    let on_failed = {
        let (tells, asked) = (tells.clone(), asked.clone());
        Closure::once_into_js(move |_: Event| {
            tells.tell(if was_new.get() {
                Ok(None)
            } else {
                Err(why_of(&asked))
            });
        })
    };
    asked.set_onerror(Some(on_failed.unchecked_ref()));
    let on_opened = {
        let tells = tells.clone();
        Closure::once_into_js(move |_: Event| {
            let base = opened.result().map(JsCast::unchecked_into::<IdbDatabase>);
            let asked = base
                .map_err(|why| said(&why))
                .and_then(|base| get(&base, &path, &tells));
            if let Err(why) = asked {
                tells.tell(Err(why));
            }
        })
    };
    asked.set_onsuccess(Some(on_opened.unchecked_ref()));
    Ok(())
}

/// Why the browser did not do what it was asked, in its own words.
fn why_of(asked: &IdbRequest) -> String {
    match asked.error() {
        Ok(Some(why)) => said(&why),
        _ => "the browser gives no reason".to_owned(),
    }
}

fn get(base: &IdbDatabase, path: &str, tells: &Tells) -> Result<(), String> {
    let store = base
        .transaction_with_str(STORE)
        .and_then(|reading| reading.object_store(STORE));
    let asked = store.and_then(|store| store.get(&path.into()));
    // The old game must be able to open it anew while this page is there.
    base.close();
    let asked: IdbRequest = asked.map_err(|why| said(&why))?;
    let (answered, there) = (asked.clone(), tells.clone());
    let on_read = Closure::once_into_js(move |_: Event| {
        let file = answered.result().unwrap_or_default();
        there.tell(if file.is_undefined() {
            Ok(None)
        } else {
            let bytes = js_sys::Reflect::get(&file, &"contents".into()).ok();
            let bytes = bytes.and_then(|bytes| bytes_of(&bytes));
            bytes.map(Some).ok_or("it is kept as no file is".to_owned())
        });
    });
    asked.set_onsuccess(Some(on_read.unchecked_ref()));
    let (tells, failed) = (tells.clone(), asked.clone());
    let on_failed = Closure::once_into_js(move |_: Event| tells.tell(Err(why_of(&failed))));
    asked.set_onerror(Some(on_failed.unchecked_ref()));
    Ok(())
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
