use wasm_bindgen::prelude::*;
use web_sys::{HtmlCanvasElement, WebGl2RenderingContext as Gl};
#[wasm_bindgen]
pub struct Page { gl: Gl, numbers: Vec<f32> }
#[wasm_bindgen]
impl Page {
    #[wasm_bindgen(constructor)]
    pub fn new(canvas: HtmlCanvasElement) -> Result<Page, JsValue> {
        let gl: Gl = canvas.get_context("webgl2")?.ok_or("no webgl2")?.dyn_into()?;
        let vs = gl.create_shader(Gl::VERTEX_SHADER).ok_or("shader")?;
        gl.shader_source(&vs, "#version 300 es\nin vec2 p;void main(){gl_Position=vec4(p,0.,1.);}");
        gl.compile_shader(&vs);
        let buffer = gl.create_buffer().ok_or("buffer")?;
        gl.bind_buffer(Gl::ARRAY_BUFFER, Some(&buffer));
        Ok(Page { gl, numbers: vec![0.0; 6] })
    }
    pub fn draw(&mut self, t: f32) {
        self.numbers[0] = t.sin();
        unsafe {
            let view = js_sys::Float32Array::view(&self.numbers);
            self.gl.buffer_data_with_array_buffer_view(Gl::ARRAY_BUFFER, &view, Gl::DYNAMIC_DRAW);
        }
        self.gl.clear_color(0.09, 0.09, 0.11, 1.0);
        self.gl.clear(Gl::COLOR_BUFFER_BIT);
        self.gl.draw_arrays(Gl::TRIANGLES, 0, 3);
    }
}
