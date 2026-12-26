//! The drawing surface: WebGL 2, and what the painter wrote (`paint::card`) carried out on it.
//!
//! **It decides nothing.** What it makes at the start is what [`CardSetup`] names, and a picture is the calls of a
//! [`CardWork`] in their order. **Nothing is worked out or made anew for a picture**: the quads and numbers go to the card as
//! they lie in the program's memory, and a unit that already holds what a call reads is left as it is.
//!
//! **The browser may take the surface away at any moment**, and all that was made on it is gone then. [`Card::lose`] lets go
//! of the names of it and [`Card::make_again`] makes what the setup says once more; the sheets and the noise are fetched
//! again by who holds them.
//!
//! The painter's test page (`tools/painter-page/`) draws with it too, so there is one such module.

use super::storage::said;
use crate::Surface;
use paint::SheetId;
use paint::card::{
    CardCall, CardProgram, CardSetup, CardTarget, CardTexture, CardWork, QUAD_BYTES, QUAD_PARTS,
    READS,
};
use std::collections::BTreeMap;
use web_sys::{
    ImageBitmap, WebGl2RenderingContext as Gl, WebGlBuffer, WebGlFramebuffer, WebGlProgram,
    WebGlShader, WebGlTexture, WebGlUniformLocation,
};

/// The browser's offer to compile beside the page and to say how far it is, and the question it adds to
/// `getProgramParameter`: the Khronos registry's KHR_parallel_shader_compile.
const COMPILES_BESIDE: &str = "KHR_parallel_shader_compile";
const IS_COMPLETE: u32 = 0x91B1;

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

/// The programs of a surface. A browser compiles and links them beside the page's own work, which on a Windows card takes
/// about a second, so they are asked for first and asked about last.
enum Programs {
    Coming(Vec<(WebGlProgram, [WebGlShader; 2])>),
    Here(Vec<Program>),
}

/// What is made once for a surface.
struct Made {
    programs: Programs,
    kept: Vec<Kept>,
    /// Read where a call reads nothing, or a picture that is not there: clear.
    clear: WebGlTexture,
    quads: WebGlBuffer,
    /// The longest side the card takes a picture of.
    most_side: u32,
}

/// The size of a picture that is on the card now, or why it is not.
pub type Taken = Result<(u32, u32), String>;

/// A sheet on its way to the card, a strip of rows at a time: a large one handed over whole holds the page's own thread for
/// longer than a picture may take.
struct Handing {
    sheet: SheetId,
    picture: ImageBitmap,
    /// Made with the first strip.
    texture: Option<WebGlTexture>,
    rows: u32,
}

/// The pictures that come and go beside what is made once.
#[derive(Default)]
struct Loaded {
    sheets: BTreeMap<SheetId, WebGlTexture>,
    noise: Option<WebGlTexture>,
    /// The canvas as a call that reads it found it, as large as the canvas was then.
    copied: Option<(WebGlTexture, (i32, i32))>,
}

/// What each unit of the card holds while one picture is drawn: unknown at first, then clear or a picture.
type Held = [Option<Option<CardTexture>>; READS];

/// The card of one canvas.
pub struct Card {
    gl: Gl,
    setup: CardSetup,
    /// `None` while the browser has the surface.
    made: Option<Made>,
    loaded: Loaded,
    /// In the order they came.
    handing: Vec<Handing>,
}

impl Card {
    /// Has the browser begin with what `setup` names on `gl`: [`Card::is_ready`] says when all of it is there. An error says
    /// what the browser would not make.
    pub fn new(gl: Gl, setup: CardSetup) -> Result<Self, String> {
        let mut card = Self {
            gl,
            setup,
            made: None,
            loaded: Loaded::default(),
            handing: Vec::new(),
        };
        card.begin()?;
        Ok(card)
    }

    fn begin(&mut self) -> Result<(), String> {
        self.lose();
        // Asking for it is what switches it on; a browser without it has none to give.
        let _ = self.gl.get_extension(COMPILES_BESIDE);
        self.made = Some(make(&self.gl, &self.setup)?);
        Ok(())
    }

    /// Whether the programs are there. Asked once a picture it waits for nothing where the browser can say how far it is, and
    /// else the first question waits for them. An error is what a program was refused for.
    pub fn is_ready(&mut self) -> Result<bool, String> {
        let gl = &self.gl;
        let Some(Made {
            programs: Programs::Coming(coming),
            ..
        }) = &self.made
        else {
            return Ok(self.made.is_some());
        };
        let says_how_far = gl.get_extension(COMPILES_BESIDE);
        if says_how_far.is_ok_and(|found| found.is_some()) {
            let is_done = |program| gl.get_program_parameter(program, IS_COMPLETE).as_bool();
            // Only a plain no is one: whatever else it answers, asking for the program itself settles it.
            if coming
                .iter()
                .any(|(program, _)| is_done(program) == Some(false))
            {
                return Ok(false);
            }
        }
        self.wait_for_the_programs()?;
        Ok(true)
    }

    /// Stands still until the programs are there.
    pub fn wait_for_the_programs(&mut self) -> Result<(), String> {
        let Some(made) = &mut self.made else {
            return Ok(());
        };
        if let Programs::Coming(coming) = &mut made.programs {
            let coming = std::mem::take(coming);
            let programs = programs(&self.gl, coming, &self.setup.programs)?;
            draw_each_once(&self.gl, &programs, made);
            made.programs = Programs::Here(programs);
        }
        Ok(())
    }

    pub fn is_lost(&self) -> bool {
        self.made.is_none()
    }

    /// The browser took the surface away. What was on it is gone and is not freed.
    pub fn lose(&mut self) {
        self.made = None;
        self.loaded = Loaded::default();
        // The decoded pictures are the page's and still here: they are handed over from their first row again.
        for handing in &mut self.handing {
            (handing.texture, handing.rows) = (None, 0);
        }
    }

    /// Makes what the setup names, at the start and when the browser gave the surface back. The kept pictures come clear.
    /// The programs are waited for: whoever drew before goes on drawing. Where it fails the card stays without a surface.
    pub fn make_again(&mut self) -> Result<(), String> {
        let again = self.begin().and_then(|()| self.wait_for_the_programs());
        if again.is_err() {
            self.lose();
        }
        again
    }

    /// Takes a decoded sheet, which [`Card::hand_over`] puts on the card.
    pub fn take(&mut self, sheet: SheetId, picture: ImageBitmap) {
        self.let_go(sheet);
        self.handing.push(Handing {
            sheet,
            picture,
            texture: None,
            rows: 0,
        });
    }

    /// Puts what was taken on the card, in all no more than `most_px` where that is said, but always a row. The answer is each
    /// sheet that is there with its size, or why it is not; its decoded picture, a second one of the same size, is closed.
    pub fn hand_over(&mut self, most_px: Option<u32>) -> Vec<(SheetId, Taken)> {
        let mut told = Vec::new();
        let mut left = most_px.unwrap_or(u32::MAX);
        while left > 0 && !self.is_lost() && !self.handing.is_empty() {
            let mut handing = self.handing.remove(0);
            let (width, height) = (handing.picture.width(), handing.picture.height());
            let rows = (left / width.max(1)).clamp(1, height.max(1));
            let done = self.hand_a_strip(&mut handing, rows);
            left = left.saturating_sub(rows.saturating_mul(width));
            match done {
                Ok(()) if handing.rows < height => {
                    self.handing.insert(0, handing);
                    continue;
                }
                Ok(()) => {
                    if let Some(texture) = handing.texture {
                        self.loaded.sheets.insert(handing.sheet, texture);
                    }
                    told.push((handing.sheet, Ok((width, height))));
                }
                Err(why) => {
                    self.gl.delete_texture(handing.texture.as_ref());
                    told.push((handing.sheet, Err(why)));
                }
            }
            handing.picture.close();
        }
        told
    }

    fn hand_a_strip(&self, handing: &mut Handing, rows: u32) -> Result<(), String> {
        let (gl, picture) = (&self.gl, &handing.picture);
        let (width, height) = (picture.width() as i32, picture.height() as i32);
        if let Some(texture) = &handing.texture {
            gl.active_texture(Gl::TEXTURE0);
            gl.bind_texture(Gl::TEXTURE_2D, Some(texture));
        } else {
            self.see_that_it_fits(picture)?;
            handing.texture = Some(texture(gl, false)?);
            gl.tex_storage_2d(Gl::TEXTURE_2D, 1, Gl::RGBA8, width, height);
        }
        let from = handing.rows as i32;
        let rows = rows.min(picture.height() - handing.rows);
        gl.pixel_storei(Gl::UNPACK_SKIP_ROWS, from);
        let put = gl.tex_sub_image_2d_with_i32_and_i32_and_u32_and_type_and_image_bitmap(
            Gl::TEXTURE_2D,
            0,
            0,
            from,
            width,
            rows as i32,
            Gl::RGBA,
            Gl::UNSIGNED_BYTE,
            picture,
        );
        gl.pixel_storei(Gl::UNPACK_SKIP_ROWS, 0);
        handing.rows += rows;
        put.map_err(|why| said(&why))
    }

    fn see_that_it_fits(&self, picture: &ImageBitmap) -> Result<(), String> {
        let made = self.made.as_ref();
        let most = made.ok_or("the drawing surface is gone")?.most_side;
        if picture.width() > most || picture.height() > most {
            return Err(format!("it is larger than the {most} px this card takes"));
        }
        Ok(())
    }

    /// Takes the picture [`CardTexture::Noise`] is, which goes round to all sides, whole.
    pub fn take_noise(&mut self, picture: &ImageBitmap) -> Taken {
        if let Some(old) = self.loaded.noise.take() {
            self.gl.delete_texture(Some(&old));
        }
        let size = (picture.width(), picture.height());
        let texture = self.put_whole(picture);
        picture.close();
        self.loaded.noise = Some(texture?);
        Ok(size)
    }

    fn put_whole(&self, picture: &ImageBitmap) -> Result<WebGlTexture, String> {
        self.see_that_it_fits(picture)?;
        let gl = &self.gl;
        let texture = texture(gl, true)?;
        let put = gl.tex_image_2d_with_u32_and_u32_and_image_bitmap(
            Gl::TEXTURE_2D,
            0,
            Gl::RGBA8 as i32,
            Gl::RGBA,
            Gl::UNSIGNED_BYTE,
            picture,
        );
        put.map_err(|why| said(&why))?;
        Ok(texture)
    }

    pub fn let_go(&mut self, sheet: SheetId) {
        self.handing.retain(|handing| {
            let stays = handing.sheet != sheet;
            if !stays {
                handing.picture.close();
                self.gl.delete_texture(handing.texture.as_ref());
            }
            stays
        });
        if let Some(texture) = self.loaded.sheets.remove(&sheet) {
            self.gl.delete_texture(Some(&texture));
        }
    }
}

impl Surface for Card {
    fn carry_out(&mut self, work: &CardWork) {
        let Self {
            gl, made, loaded, ..
        } = self;
        let Some(made) = made else {
            return;
        };
        // Asked each time, so that a window that changed its size is followed with nothing to tell.
        let canvas = (gl.drawing_buffer_width(), gl.drawing_buffer_height());
        gl.bind_buffer(Gl::ARRAY_BUFFER, Some(&made.quads));
        gl.buffer_data_with_u8_array(Gl::ARRAY_BUFFER, &work.quads, Gl::STREAM_DRAW);
        // Sheets came and went since the last picture, so what a unit holds is not known.
        let mut held: Held = [None; READS];
        // The kept pictures come before anything on the canvas, and it is cleared after them: the card of a phone draws a
        // picture in tiles, and one that is cleared and left for another is written out to the memory and read in again.
        let mut is_clear = false;
        for call in &work.calls {
            let is_copied = call.reads.contains(&Some(CardTexture::Copied));
            if !is_clear && (is_copied || call.on == CardTarget::Glass) {
                clear_the_canvas(gl);
                is_clear = true;
            }
            if is_copied {
                copy_the_canvas(gl, &mut loaded.copied, canvas);
                // Both ways of the copy leave the copied picture on the first unit.
                held[0] = Some(Some(CardTexture::Copied));
            }
            draw(gl, made, loaded, call, work, canvas, &mut held);
        }
        gl.disable(Gl::SCISSOR_TEST);
        if !is_clear {
            clear_the_canvas(gl);
        }
    }

    fn is_ready(&mut self) -> bool {
        // A program that was refused is no surface to come: the page says that the game did not load.
        Card::is_ready(self).unwrap_or_else(|why| panic!("the card could not be made: {why}"))
    }
}

/// The whole of it, what lies beside the game's part too.
fn clear_the_canvas(gl: &Gl) {
    gl.disable(Gl::SCISSOR_TEST);
    gl.bind_framebuffer(Gl::FRAMEBUFFER, None);
    gl.clear_color(0.0, 0.0, 0.0, 1.0);
    gl.clear(Gl::COLOR_BUFFER_BIT);
}

fn copy_the_canvas(gl: &Gl, copied: &mut Option<(WebGlTexture, (i32, i32))>, canvas: (i32, i32)) {
    gl.bind_framebuffer(Gl::FRAMEBUFFER, None);
    gl.active_texture(Gl::TEXTURE0);
    if copied.as_ref().is_none_or(|(_, size)| *size != canvas) {
        if let Some((old, _)) = copied.take() {
            gl.delete_texture(Some(&old));
        }
        let Ok(texture) = texture(gl, false) else {
            return;
        };
        gl.tex_storage_2d(Gl::TEXTURE_2D, 1, Gl::RGB8, canvas.0, canvas.1);
        *copied = Some((texture, canvas));
    }
    if let Some((texture, _)) = copied {
        gl.bind_texture(Gl::TEXTURE_2D, Some(texture));
        gl.copy_tex_sub_image_2d(Gl::TEXTURE_2D, 0, 0, 0, 0, 0, canvas.0, canvas.1);
    }
}

fn draw(
    gl: &Gl,
    made: &Made,
    loaded: &Loaded,
    call: &CardCall,
    work: &CardWork,
    canvas: (i32, i32),
    held: &mut Held,
) {
    let Programs::Here(programs) = &made.programs else {
        return;
    };
    // The canvas counts its rows from the foot, a kept picture from its head.
    let (frame, (width, height), foot) = match call.on {
        CardTarget::Glass => (None, canvas, -1.0),
        CardTarget::Kept(line) => {
            let kept = &made.kept[line];
            (Some(&kept.frame), (kept.width, kept.height), 1.0)
        }
    };
    gl.bind_framebuffer(Gl::FRAMEBUFFER, frame);
    gl.viewport(0, 0, width, height);
    if call.on == CardTarget::Glass {
        let [left, top, wide, high] = work.area;
        gl.enable(Gl::SCISSOR_TEST);
        gl.scissor(left, canvas.1 - top - high, wide, high);
    } else {
        gl.disable(Gl::SCISSOR_TEST);
    }
    if call.is_laid_over {
        gl.enable(Gl::BLEND);
    } else {
        gl.disable(Gl::BLEND);
    }
    let program = &programs[call.program];
    gl.use_program(Some(&program.program));
    gl.uniform2f(program.surface.as_ref(), width as f32, height as f32 * foot);
    let numbers = work.numbers[call.numbers.clone()].as_flattened();
    if !numbers.is_empty() {
        gl.uniform4fv_with_f32_array(program.numbers.as_ref(), numbers);
    }
    // Every unit is given what the call reads, or clear: one that still held what is drawn on would be a loop.
    for ((unit, read), held) in (0..).zip(call.reads).zip(held) {
        if *held == Some(read) {
            continue;
        }
        *held = Some(read);
        let texture = match read {
            None => None,
            Some(CardTexture::Sheet(sheet)) => loaded.sheets.get(&sheet),
            Some(CardTexture::Kept(line)) => Some(&made.kept[line].texture),
            Some(CardTexture::Noise) => loaded.noise.as_ref(),
            Some(CardTexture::Copied) => loaded.copied.as_ref().map(|(texture, _)| texture),
        };
        gl.active_texture(Gl::TEXTURE0 + unit);
        gl.bind_texture(Gl::TEXTURE_2D, Some(texture.unwrap_or(&made.clear)));
    }
    point_at_the_quads(gl, call.quads.start as i32 * QUAD_BYTES);
    gl.draw_arrays_instanced(Gl::TRIANGLE_STRIP, 0, 4, call.quads.len() as i32);
}

/// Draws one quad of no size with every program, laid over the canvas and put on a kept picture: many a driver finishes a
/// program only at its first draw, for what it is drawn on. Left to the game that is the moment she first comes to the
/// harbor or the park, and the picture stands still for half a second and more.
fn draw_each_once(gl: &Gl, programs: &[Program], made: &Made) {
    gl.bind_buffer(Gl::ARRAY_BUFFER, Some(&made.quads));
    gl.buffer_data_with_u8_array(Gl::ARRAY_BUFFER, &[0; QUAD_BYTES as usize], Gl::STREAM_DRAW);
    point_at_the_quads(gl, 0);
    for unit in 0..READS as u32 {
        gl.active_texture(Gl::TEXTURE0 + unit);
        gl.bind_texture(Gl::TEXTURE_2D, Some(&made.clear));
    }
    for program in programs {
        gl.use_program(Some(&program.program));
        gl.enable(Gl::BLEND);
        gl.bind_framebuffer(Gl::FRAMEBUFFER, None);
        gl.draw_arrays_instanced(Gl::TRIANGLE_STRIP, 0, 4, 1);
        if let Some(kept) = made.kept.first() {
            gl.disable(Gl::BLEND);
            gl.bind_framebuffer(Gl::FRAMEBUFFER, Some(&kept.frame));
            gl.draw_arrays_instanced(Gl::TRIANGLE_STRIP, 0, 4, 1);
        }
    }
    gl.bind_framebuffer(Gl::FRAMEBUFFER, None);
}

/// Where in the buffer each part of a quad is, the first quad at `from` bytes.
fn point_at_the_quads(gl: &Gl, from: i32) {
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
            gl.vertex_attrib_pointer_with_i32(line, part.count, Gl::FLOAT, false, QUAD_BYTES, at);
        }
    }
}

fn make(gl: &Gl, setup: &CardSetup) -> Result<Made, String> {
    // Asked before the programs are begun: an answer waits for all that was asked for before it.
    let most_side = gl.get_parameter(Gl::MAX_TEXTURE_SIZE);
    let most_side = most_side.ok().and_then(|side| side.as_f64());
    let programs = Programs::Coming(ask_for_programs(gl, &setup.programs)?);
    let mut kept = Vec::with_capacity(setup.kept.len());
    for picture in &setup.kept {
        let texture = texture(gl, true)?;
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
    let clear = texture(gl, false)?;
    gl.tex_storage_2d(Gl::TEXTURE_2D, 1, Gl::RGBA8, 1, 1);
    let quads = gl.create_buffer().ok_or_else(|| none("buffer"))?;
    gl.bind_buffer(Gl::ARRAY_BUFFER, Some(&quads));
    for line in 0..QUAD_PARTS.len() as u32 {
        gl.enable_vertex_attrib_array(line);
        gl.vertex_attrib_divisor(line, 1);
    }
    gl.blend_func(Gl::ONE, Gl::ONE_MINUS_SRC_ALPHA);
    Ok(Made {
        programs,
        kept,
        clear,
        quads,
        most_side: most_side.ok_or_else(|| none("size of texture"))? as u32,
    })
}

/// Has every program compiled and linked, and asks about none: a question waits for the one it is about.
fn ask_for_programs(
    gl: &Gl,
    told: &[CardProgram],
) -> Result<Vec<(WebGlProgram, [WebGlShader; 2])>, String> {
    let mut begun = Vec::with_capacity(told.len());
    for told in told {
        let program = gl.create_program().ok_or_else(|| none("program"))?;
        let shader = |kind, text: &str| -> Result<WebGlShader, String> {
            let shader = gl.create_shader(kind).ok_or_else(|| none("shader"))?;
            gl.shader_source(&shader, text);
            gl.compile_shader(&shader);
            gl.attach_shader(&program, &shader);
            Ok(shader)
        };
        let shaders = [
            shader(Gl::VERTEX_SHADER, &told.vertex)?,
            shader(Gl::FRAGMENT_SHADER, &told.fragment)?,
        ];
        gl.link_program(&program);
        begun.push((program, shaders));
    }
    Ok(begun)
}

/// The programs that were asked for, each with where its numbers go.
fn programs(
    gl: &Gl,
    begun: Vec<(WebGlProgram, [WebGlShader; 2])>,
    told: &[CardProgram],
) -> Result<Vec<Program>, String> {
    let mut programs = Vec::with_capacity(told.len());
    for ((program, shaders), told) in begun.into_iter().zip(told) {
        let linked = gl.get_program_parameter(&program, Gl::LINK_STATUS);
        if linked.as_bool() != Some(true) {
            let mut log = gl.get_program_info_log(&program).unwrap_or_default();
            for shader in &shaders {
                log.push_str(&gl.get_shader_info_log(shader).unwrap_or_default());
            }
            return Err(format!("the program {}: {log}", told.name));
        }
        for shader in &shaders {
            gl.delete_shader(Some(shader));
        }
        gl.use_program(Some(&program));
        for unit in 0..READS {
            let read = gl.get_uniform_location(&program, &format!("read{unit}"));
            gl.uniform1i(read.as_ref(), unit as i32);
        }
        programs.push(Program {
            surface: gl.get_uniform_location(&program, "surface"),
            numbers: gl.get_uniform_location(&program, "numbers"),
            program,
        });
    }
    Ok(programs)
}

fn none(what: &str) -> String {
    format!("the browser gives no {what}")
}

/// A smooth texture, bound on the first unit for what is to be put into it.
fn texture(gl: &Gl, goes_round: bool) -> Result<WebGlTexture, String> {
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
