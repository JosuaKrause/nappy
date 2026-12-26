//! Carries out what the painter wrote (`paint::card`) with WebGL 2. The shell needs the same and can take this over.

use paint::SheetId;
use paint::card::{
    CardCall, CardSetup, CardTarget, CardTexture, CardWork, QUAD_BYTES, QUAD_PARTS, READS,
};
use wasm_bindgen::JsValue;
use web_sys::{
    ImageBitmap, WebGl2RenderingContext as Gl, WebGlBuffer, WebGlFramebuffer, WebGlProgram,
    WebGlTexture, WebGlUniformLocation,
};

struct Program {
    program: WebGlProgram,
    surface: Option<WebGlUniformLocation>,
    numbers: Option<WebGlUniformLocation>,
}

struct Kept {
    texture: WebGlTexture,
    frame: WebGlFramebuffer,
    width: i32,
    height: i32,
}

pub struct Card {
    gl: Gl,
    programs: Vec<Program>,
    kept: Vec<Kept>,
    sheets: Vec<Option<WebGlTexture>>,
    noise: WebGlTexture,
    copied: WebGlTexture,
    clear: WebGlTexture,
    quads: WebGlBuffer,
    width: i32,
    height: i32,
}

type Told<T> = Result<T, JsValue>;

fn none(what: &str) -> JsValue {
    JsValue::from_str(&format!("the browser gives no {what}"))
}

impl Card {
    pub fn new(gl: Gl, setup: &CardSetup, width: i32, height: i32) -> Told<Self> {
        let programs = setup
            .programs
            .iter()
            .map(|told| program(&gl, told.name, &told.vertex, &told.fragment))
            .collect::<Told<_>>()?;
        let mut kept = Vec::new();
        for picture in &setup.kept {
            let texture = texture(&gl, true)?;
            gl.tex_storage_2d(Gl::TEXTURE_2D, 1, Gl::RGBA8, picture.width, picture.height);
            let frame = gl.create_framebuffer().ok_or_else(|| none("framebuffer"))?;
            gl.bind_framebuffer(Gl::FRAMEBUFFER, Some(&frame));
            gl.framebuffer_texture_2d(
                Gl::FRAMEBUFFER,
                Gl::COLOR_ATTACHMENT0,
                Gl::TEXTURE_2D,
                Some(&texture),
                0,
            );
            kept.push(Kept {
                texture,
                frame,
                width: picture.width,
                height: picture.height,
            });
        }
        let clear = texture(&gl, false)?;
        gl.tex_storage_2d(Gl::TEXTURE_2D, 1, Gl::RGBA8, 1, 1);
        let quads = gl.create_buffer().ok_or_else(|| none("buffer"))?;
        gl.bind_buffer(Gl::ARRAY_BUFFER, Some(&quads));
        for line in 0..QUAD_PARTS.len() as u32 {
            gl.enable_vertex_attrib_array(line);
            gl.vertex_attrib_divisor(line, 1);
        }
        gl.blend_func(Gl::ONE, Gl::ONE_MINUS_SRC_ALPHA);
        Ok(Self {
            noise: texture(&gl, true)?,
            copied: texture(&gl, false)?,
            gl,
            programs,
            kept,
            sheets: Vec::new(),
            clear,
            quads,
            width,
            height,
        })
    }

    pub fn add_sheet(&mut self, sheet: SheetId, picture: &ImageBitmap) -> Told<()> {
        let line = usize::from(sheet.0);
        if self.sheets.len() <= line {
            self.sheets.resize(line + 1, None);
        }
        let texture = texture(&self.gl, false)?;
        fill(&self.gl, picture)?;
        self.sheets[line] = Some(texture);
        Ok(())
    }

    pub fn add_noise(&mut self, picture: &ImageBitmap) -> Told<()> {
        self.gl.bind_texture(Gl::TEXTURE_2D, Some(&self.noise));
        fill(&self.gl, picture)
    }

    /// One picture.
    pub fn carry_out(&self, work: &CardWork) {
        let gl = &self.gl;
        gl.bind_framebuffer(Gl::FRAMEBUFFER, None);
        gl.clear_color(0.0, 0.0, 0.0, 1.0);
        gl.clear(Gl::COLOR_BUFFER_BIT);
        gl.bind_buffer(Gl::ARRAY_BUFFER, Some(&self.quads));
        gl.buffer_data_with_u8_array(Gl::ARRAY_BUFFER, &work.quads, Gl::STREAM_DRAW);
        for call in &work.calls {
            if call.reads.contains(&Some(CardTexture::Copied)) {
                gl.active_texture(Gl::TEXTURE0);
                gl.bind_texture(Gl::TEXTURE_2D, Some(&self.copied));
                gl.bind_framebuffer(Gl::FRAMEBUFFER, None);
                gl.copy_tex_image_2d(
                    Gl::TEXTURE_2D,
                    0,
                    Gl::RGB8,
                    0,
                    0,
                    self.width,
                    self.height,
                    0,
                );
            }
            self.draw(call, work);
        }
    }

    fn draw(&self, draw: &CardCall, work: &CardWork) {
        let gl = &self.gl;
        let (frame, width, height, foot) = match draw.on {
            CardTarget::Glass => (None, self.width, self.height, -1.0),
            CardTarget::Kept(line) => {
                let kept = &self.kept[line];
                (Some(&kept.frame), kept.width, kept.height, 1.0)
            }
        };
        gl.bind_framebuffer(Gl::FRAMEBUFFER, frame);
        gl.viewport(0, 0, width, height);
        if draw.is_laid_over {
            gl.enable(Gl::BLEND);
        } else {
            gl.disable(Gl::BLEND);
        }
        let program = &self.programs[draw.program];
        gl.use_program(Some(&program.program));
        gl.uniform2f(program.surface.as_ref(), width as f32, height as f32 * foot);
        let numbers = work.numbers[draw.numbers.clone()].as_flattened();
        if !numbers.is_empty() {
            gl.uniform4fv_with_f32_array(program.numbers.as_ref(), numbers);
        }
        for (unit, read) in (0..).zip(draw.reads) {
            let texture = match read {
                None => &self.clear,
                Some(CardTexture::Sheet(sheet)) => {
                    let loaded = self.sheets.get(usize::from(sheet.0));
                    loaded.and_then(Option::as_ref).unwrap_or(&self.clear)
                }
                Some(CardTexture::Kept(line)) => &self.kept[line].texture,
                Some(CardTexture::Noise) => &self.noise,
                Some(CardTexture::Copied) => &self.copied,
            };
            gl.active_texture(Gl::TEXTURE0 + unit);
            gl.bind_texture(Gl::TEXTURE_2D, Some(texture));
        }
        let from = draw.quads.start as i32 * QUAD_BYTES;
        for (line, part) in (0..).zip(QUAD_PARTS) {
            let at = from + part.from;
            if part.is_bytes {
                gl.vertex_attrib_i_pointer_with_i32(
                    line,
                    part.count,
                    Gl::UNSIGNED_BYTE,
                    QUAD_BYTES,
                    at,
                );
            } else {
                gl.vertex_attrib_pointer_with_i32(
                    line,
                    part.count,
                    Gl::FLOAT,
                    false,
                    QUAD_BYTES,
                    at,
                );
            }
        }
        gl.draw_arrays_instanced(Gl::TRIANGLE_STRIP, 0, 4, draw.quads.len() as i32);
    }
}

/// A smooth texture, bound for what is to be put into it.
fn texture(gl: &Gl, goes_round: bool) -> Told<WebGlTexture> {
    let texture = gl.create_texture().ok_or_else(|| none("texture"))?;
    gl.active_texture(Gl::TEXTURE0);
    gl.bind_texture(Gl::TEXTURE_2D, Some(&texture));
    let wrap = if goes_round {
        Gl::REPEAT
    } else {
        Gl::CLAMP_TO_EDGE
    };
    for (what, how) in [
        (Gl::TEXTURE_MIN_FILTER, Gl::LINEAR),
        (Gl::TEXTURE_MAG_FILTER, Gl::LINEAR),
        (Gl::TEXTURE_WRAP_S, wrap),
        (Gl::TEXTURE_WRAP_T, wrap),
    ] {
        gl.tex_parameteri(Gl::TEXTURE_2D, what, how as i32);
    }
    Ok(texture)
}

fn fill(gl: &Gl, picture: &ImageBitmap) -> Told<()> {
    gl.tex_image_2d_with_u32_and_u32_and_image_bitmap(
        Gl::TEXTURE_2D,
        0,
        Gl::RGBA8 as i32,
        Gl::RGBA,
        Gl::UNSIGNED_BYTE,
        picture,
    )
}

fn program(gl: &Gl, name: &str, vertex: &str, fragment: &str) -> Told<Program> {
    let program = gl.create_program().ok_or_else(|| none("program"))?;
    for (kind, text) in [(Gl::VERTEX_SHADER, vertex), (Gl::FRAGMENT_SHADER, fragment)] {
        let shader = gl.create_shader(kind).ok_or_else(|| none("shader"))?;
        gl.shader_source(&shader, text);
        gl.compile_shader(&shader);
        // A card may say something of a program it takes: only one it did not take is a fault.
        if gl.get_shader_parameter(&shader, Gl::COMPILE_STATUS) != JsValue::TRUE {
            let log = gl.get_shader_info_log(&shader).unwrap_or_default();
            return Err(JsValue::from_str(&format!("{name}: {log}")));
        }
        gl.attach_shader(&program, &shader);
    }
    gl.link_program(&program);
    if gl.get_program_parameter(&program, Gl::LINK_STATUS) != JsValue::TRUE {
        let log = gl.get_program_info_log(&program).unwrap_or_default();
        return Err(JsValue::from_str(&format!("{name}: {log}")));
    }
    gl.use_program(Some(&program));
    for unit in 0..READS {
        let read = gl.get_uniform_location(&program, &format!("read{unit}"));
        gl.uniform1i(read.as_ref(), unit as i32);
    }
    Ok(Program {
        surface: gl.get_uniform_location(&program, "surface"),
        numbers: gl.get_uniform_location(&program, "numbers"),
        program,
    })
}
