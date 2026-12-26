//! The drawing surface: WebGL 2 on the page's canvas, and the sheets that lie on the card.

use super::storage::said;
use crate::Surface;
use base::{Color, Rect};
use paint::SheetId;
use std::collections::BTreeMap;
use wasm_bindgen::JsCast;
use web_sys::{HtmlCanvasElement, ImageBitmap, WebGl2RenderingContext as Gl, WebGlTexture};

pub(super) struct Card {
    gl: Gl,
    is_lost: bool,
    sheets: BTreeMap<SheetId, WebGlTexture>,
}

impl Card {
    /// A browser without WebGL 2 stops here, and the page says so: the fault's words name it.
    pub fn new(canvas: &HtmlCanvasElement) -> Self {
        let how = js_sys::Object::new();
        for name in ["alpha", "antialias", "depth", "stencil"] {
            js_sys::Reflect::set(&how, &name.into(), &false.into()).expect("an empty object");
        }
        let gl = canvas.get_context_with_context_options("webgl2", &how);
        let gl = gl.ok().flatten().expect("this browser has no WebGL 2");
        let mut card = Self {
            gl: gl.unchecked_into(),
            is_lost: false,
            sheets: BTreeMap::new(),
        };
        card.make();
        card
    }

    pub fn is_lost(&self) -> bool {
        self.is_lost
    }

    /// The browser took it away. What lay on it is gone and is not freed.
    pub fn lose(&mut self) {
        self.is_lost = true;
        self.sheets.clear();
    }

    /// Sets what stays set, at the start and when the browser gave it back.
    pub fn make(&mut self) {
        self.is_lost = false;
        self.gl.enable(Gl::BLEND);
        self.gl.blend_func(Gl::ONE, Gl::ONE_MINUS_SRC_ALPHA);
    }

    /// Puts a sheet on the card and answers with its size.
    pub fn take(&mut self, sheet: SheetId, picture: &ImageBitmap) -> Result<(u32, u32), String> {
        if self.is_lost {
            return Err("the drawing surface is gone".to_owned());
        }
        self.let_go(sheet);
        let gl = &self.gl;
        let size = (picture.width(), picture.height());
        let texture = gl.create_texture().ok_or("the card gives no texture")?;
        gl.bind_texture(Gl::TEXTURE_2D, Some(&texture));
        for (what, how) in [
            (Gl::TEXTURE_MIN_FILTER, Gl::LINEAR),
            (Gl::TEXTURE_MAG_FILTER, Gl::LINEAR),
            (Gl::TEXTURE_WRAP_S, Gl::CLAMP_TO_EDGE),
            (Gl::TEXTURE_WRAP_T, Gl::CLAMP_TO_EDGE),
        ] {
            gl.tex_parameteri(Gl::TEXTURE_2D, what, how as i32);
        }
        let put = gl.tex_image_2d_with_u32_and_u32_and_image_bitmap(
            Gl::TEXTURE_2D,
            0,
            Gl::RGBA as i32,
            Gl::RGBA,
            Gl::UNSIGNED_BYTE,
            picture,
        );
        // The decoded picture is a second one of the same size, and goes at once.
        picture.close();
        put.map_err(|why| said(&why))?;
        self.sheets.insert(sheet, texture);
        Ok(size)
    }

    pub fn let_go(&mut self, sheet: SheetId) {
        if let Some(texture) = self.sheets.remove(&sheet) {
            self.gl.delete_texture(Some(&texture));
        }
    }
}

impl Surface for Card {
    fn clear(&mut self, color: Color) {
        let gl = &self.gl;
        gl.viewport(0, 0, gl.drawing_buffer_width(), gl.drawing_buffer_height());
        gl.clear_color(color.r, color.g, color.b, color.a);
        gl.clear(Gl::COLOR_BUFFER_BIT);
    }

    fn fill(&mut self, on: Rect, color: Color) {
        let gl = &self.gl;
        gl.enable(Gl::SCISSOR_TEST);
        // The card counts from the lower edge.
        let up = f64::from(gl.drawing_buffer_height()) - on.end().y();
        let px = |place: f64| place.round() as i32;
        gl.scissor(
            px(on.position.x()),
            px(up),
            px(on.size.x()),
            px(on.size.y()),
        );
        self.clear(color);
        self.gl.disable(Gl::SCISSOR_TEST);
    }
}
