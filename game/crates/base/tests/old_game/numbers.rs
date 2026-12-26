//! The questions of `game/recordings/base/numbers.gd`, put to `base` in the same order.

use crate::asking::{Answers, Asking, Inputs};
use base::floats::*;
use base::hash::{self, Hashed};
use base::{Cell, CellRect, Edge, Json, OrderedMap, Random, Rect, Vec2};
use base::{SideId, StreetId, angles, sort, whole, words};

pub fn ask_all(a: &mut Asking) {
    the_floats(a);
    the_angles(a);
    the_places(a);
    the_rects(a);
    the_draws(a);
    the_words(a);
}

fn the_floats(a: &mut Asking) {
    a.ask("two numbers", |i, o| {
        let (x, y) = (i.number(), i.number());
        for value in [maxf(x, y), minf(x, y), fmod(x, y), fposmod(x, y)] {
            o.number(value);
        }
        o.number(snappedf(x, y));
        o.number(angle_difference(x, y));
        o.yes(is_equal_approx(x, y));
    });
    a.ask("near numbers", |i, o| {
        let x = i.number();
        o.yes(is_equal_approx(x, x + i.between(-0.00003, 0.00003)));
        o.yes(is_equal_approx(x, x * (1.0 + i.between(-0.00003, 0.00003))));
    });
    a.ask("three numbers", |i, o| {
        let (x, y, z) = (i.number(), i.number(), i.number());
        for value in [clampf(x, y, z), lerpf(x, y, z), inverse_lerp(x, y, z)] {
            o.number(value);
        }
        for value in [move_toward(x, y, z), smoothstep(x, y, z), wrapf(x, y, z)] {
            o.number(value);
        }
    });
    a.ask("near ends", |i, o| {
        let x = i.finite();
        let y = x + i.between(-0.00003, 0.00003);
        let z = x + i.between(-0.00006, 0.00006);
        o.number(smoothstep(x, y, z));
        o.number(wrapf(z, x, y));
    });
    a.ask("one number", |i, o| {
        let x = i.number();
        for value in [signf(x), deg_to_rad(x), rad_to_deg(x)] {
            o.number(value);
        }
        o.yes(is_zero_approx(x));
        let y = i.finite();
        for value in [roundi(y), floori(y), ceili(y)] {
            o.whole(value);
        }
    });
    a.ask("whole numbers", |i, o| {
        let (x, y, z) = (i.whole(-5000, 5000), i.whole(-40, 40), i.whole(-40, 40));
        o.whole(whole::posmod(x, if y != 0 { y } else { 7 }));
        o.whole(whole::wrapi(x, y, z));
        o.whole(whole::wrapping_add(
            whole::wrapping_mul(
                whole::wrapping_mul(x, 6_364_136_223_846_793_005),
                whole::wrapping_mul(z, 1_442_695_040_888_963_407),
            ),
            whole::shift_left(x, 60),
        ));
    });
}

fn the_angles(a: &mut Asking) {
    a.ask_by_angles("angles", |i, o| {
        let (x, y) = (i.finite(), i.finite());
        o.number(angles::sin(x));
        o.number(angles::cos(x));
        o.number(angles::tan(x));
        o.number(angles::atan(x));
        o.number(angles::atan2(x, y));
        let z = i.between(0.0, 40.0);
        o.number(angles::exp(-z));
        o.number(angles::ln(z));
        o.number(angles::pow(z, i.between(-3.0, 3.0)));
    });
    a.ask_by_angles("angles of places", |i, o| {
        let (p, q, x) = (i.place(), i.place(), i.finite());
        o.number(p.angle());
        o.number(p.angle_to(q));
        o.place(p.rotated(x));
        o.place(Vec2::from_angle(x));
    });
    a.ask_by_angles("a body's turn", |i, o| {
        let x = i.between(-200.0, 200.0);
        let place = Vec2::new(x, i.between(-200.0, 200.0));
        o.place(place.rotated(i.between(-7.0, 7.0)));
    });
}

fn two_places(p: Vec2, q: Vec2, x: f64, o: &mut Answers) {
    o.number(p.length());
    o.number(p.length_squared());
    o.place(p.normalized());
    for value in [
        p.dot(q),
        p.cross(q),
        p.distance_to(q),
        p.distance_squared_to(q),
    ] {
        o.number(value);
    }
    for value in [
        p.direction_to(q),
        p.limit_length(x * 100.0),
        p.lerp(q, x),
        p.move_toward(q, x * 100.0),
        p.project(q),
        p.orthogonal(),
        p.abs(),
        p + q,
        p - q,
        p * q,
        p / q,
        p * x,
        p / x,
        -p,
        p.min(q),
        p.max(q),
        p.snapped(q),
    ] {
        o.place(value);
    }
    o.yes(p == q);
    o.yes(p.is_finite());
}

fn the_places(a: &mut Asking) {
    a.ask("any places", |i, o| {
        let (p, q, x) = (i.place(), i.place(), i.number());
        two_places(p, q, x, o);
    });
    a.ask("places on the ground", |i, o| {
        let (p, q, x) = (i.ground(), i.ground(), i.between(-1.0, 2.0));
        two_places(p, q, x, o);
    });
    a.ask("parts of places", |i, o| {
        let (p, least) = (i.place(), i.place());
        for value in [p.sign(), p.floor(), p.ceil(), p.round()] {
            o.place(value);
        }
        o.place(p.clamp(least, i.place()));
        o.place(p.snapped(Vec2::new(0.1, 8.0)));
        let x = i.between(-0.00003, 0.00003);
        let near = Vec2::new(x, i.between(-0.00003, 0.00003));
        o.yes(near.is_zero_approx());
        o.yes(p.is_equal_approx(p + near));
        o.yes(p.is_equal_approx(p * (1.0 + near.x())));
        o.place(p.move_toward(p + near, 0.0000001));
        o.cell((i.ground() - Vec2::new(4000.0, 4000.0)).to_cell());
    });
    a.ask("cells", |i, o| {
        let (p, q, r) = (i.cell(-300, 300), i.cell(-300, 300), i.cell(-300, 300));
        let by = i.whole(1, 9) as i32 * if i.yes() { 1 } else { -1 };
        for value in [p.clamp(q, r), p.min(q), p.max(q), p.sign(), p.abs()] {
            o.cell(value);
        }
        o.whole(p.length_squared());
        o.number(p.length());
        for value in [p * by, p / by, p * q] {
            o.cell(value);
        }
        o.yes(p < q);
        o.place(p.to_vec2());
    });
}

fn the_rects(a: &mut Asking) {
    a.ask("rects", |i, o| {
        let (r, mut s) = (i.rect(), i.rect());
        if i.yes() {
            let x = i.between(-300.0, 300.0);
            s.position = r.position + Vec2::new(x, 32.0 * i.whole(-9, 9) as f64);
        }
        if i.whole(0, 5) == 0 {
            s.position.x = r.end().x;
        }
        let p = if i.yes() {
            i.ground()
        } else {
            r.position + r.size * i.share()
        };
        o.place(r.end());
        o.place(r.center());
        o.number(r.area());
        o.yes(r.has_area());
        for place in [p, r.position, r.end()] {
            o.yes(r.has_point(place));
        }
        o.yes(r.intersects(s));
        o.yes(r.touches(s));
        o.yes(r.encloses(s));
        for value in [r.intersection(s), r.merge(s), r.expand(p)] {
            o.rect(value);
        }
        let by = i.between(-20.0, 60.0);
        o.rect(r.grow(by));
        o.rect(r.grow_individual(by, i.between(-9.0, 9.0), 0.1, by * 0.3));
        let side = i.one_of(&[Edge::Left, Edge::Top, Edge::Right, Edge::Bottom]);
        o.rect(r.grow_side(side, by));
        o.rect(Rect::at(p, -r.size).abs());
        o.yes(r.is_equal_approx(s));
        o.rect(s.with_end(p));
        o.cells(r.to_cells());
    });
    a.ask("rects of cells", |i, o| {
        let r = CellRect::at(i.cell(-20, 20), i.cell(0, 9));
        let mut s = CellRect::at(i.cell(-20, 20), i.cell(0, 9));
        if i.yes() {
            s.position = r.position + i.cell(-6, 6);
        }
        let p = r.position + i.cell(-3, 10);
        o.cell(r.end());
        o.cell(r.center());
        o.whole(r.area());
        o.yes(r.has_area());
        o.yes(r.has_cell(p));
        o.yes(r.intersects(s));
        o.yes(r.encloses(s));
        for value in [r.intersection(s), r.merge(s), r.expand(p)] {
            o.cells(value);
        }
        let by = i.whole(-2, 5) as i32;
        o.cells(r.grow(by));
        o.cells(r.grow_individual(by, 1, 2, -1));
        o.cells(s.with_end(p));
        o.rect(r.to_rect());
    });
}

fn the_draws(a: &mut Asking) {
    a.ask("draws", |i, o| {
        let seed = i.bits() * i.whole(-4, 4) * if i.yes() { 1 } else { 8191 };
        let mut random = Random::new(seed);
        o.whole(random.seed());
        o.whole(random.state());
        for _ in 0..6 {
            o.whole(random.randi());
            let x = i.whole(-9, 9);
            o.whole(random.randi_range(x, i.whole(-9, 9)));
            let x = i.whole(0, 1);
            o.whole(random.randi_range(-i.bits() * x, i.bits()));
            o.number(random.randf());
            let y = i.finite();
            o.number(random.randf_range(y, i.finite()));
            o.number(random.randf_range(0.1, 0.7));
        }
        o.whole(random.randi_range(i64::from(i32::MIN), i64::from(i32::MAX)));
        o.whole(random.randi_range(0, 3_000_000_000));
        o.whole(random.state());
    });
    a.ask("hashes", |i, o| {
        let text = a_text(i);
        let factor = i.whole(-5_000_000, 5_000_000);
        let whole = i.bits() * factor;
        let (number, cell, place) = (i.number(), i.cell(-300, 300), i.place());
        o.whole(hash::hash_text(&text));
        o.whole(hash::hash_whole(whole));
        o.whole(hash::hash_float(number));
        o.whole(hash::hash_cell(cell));
        o.whole(hash::hash_vec2(place));
        o.whole(hash::hash_list(&[]));
        o.whole(hash::hash_list(&[
            Hashed::Whole(whole),
            Hashed::Text(&text),
        ]));
        o.whole(hash::hash_list(&[
            Hashed::Float(number),
            Hashed::Cell(cell),
            Hashed::Vec2(place),
            Hashed::Whole(whole),
        ]));
    });
    a.ask("a sort with ties", |i, o| {
        let kinds = i.one_of(&[1, 2, 5, 40, 100_000]);
        let form = i.whole(0, 3);
        let most = i.one_of(&[20, 70, 900]);
        let size = i.whole(0, most);
        let mut items: Vec<(i64, i64)> = (0..size)
            .map(|at| {
                let drawn = i.bits() % kinds;
                let key = match form {
                    1 => -at / 3,
                    2 => (at * at) % kinds,
                    3 => (at - size / 2).abs(),
                    _ => drawn,
                };
                (key, at)
            })
            .collect();
        sort::sort_custom(&mut items, |p, q| p.0 < q.0);
        for (_, at) in items {
            o.short(at);
        }
    });
    a.ask("a sort against its grain", |i, o| {
        let size = i.whole(100, 600);
        let mut values = vec![size; size as usize];
        let mut items: Vec<usize> = (0..size as usize).collect();
        let (mut given, mut last, mut asked) = (0, 0, 0);
        sort::sort_custom(&mut items, |&p, &q| {
            asked += 1;
            if values[p] == size && values[q] == size {
                values[if p == last { p } else { q }] = given;
                given += 1;
            }
            if values[p] == size {
                last = p;
            } else if values[q] == size {
                last = q;
            }
            values[p] < values[q]
        });
        o.whole(asked);
        for item in items {
            o.short(item as i64);
        }
    });
}

fn a_text(i: &mut Inputs) -> String {
    let letters: Vec<char> = "abcxyz :,_019ABé☂🍼".chars().collect();
    (0..i.whole(0, 24)).map(|_| i.one_of(&letters)).collect()
}

fn the_words(a: &mut Asking) {
    a.ask("numbers written", |i, o| {
        let x = i.number();
        o.text(&words::float(x));
        for decimals in 0..4 {
            o.text(&words::fixed(x, decimals));
        }
        o.text(&words::vec2(i.place()));
        let ten = ten_to(i.whole(-6, 16));
        let least = 1.0 / (1_i64 << 53) as f64;
        let near = [
            1.0,
            1.0 - least,
            1.0 + 2.0 * least,
            9.99999999,
            10.0 - 16.0 * least,
        ];
        let y = ten * i.one_of(&near);
        o.text(&words::float(y));
        o.text(&words::vec2(Vec2::new(y, -y)));
        let odd = i.whole(-4000, 4000) * 2 + 1;
        let half = odd as f64 / f64::from(1 << i.whole(1, 6));
        for decimals in 0..3 {
            o.text(&words::fixed(half, decimals));
        }
        o.text(&words::float(half));
    });
    a.ask("cells written", |i, o| {
        let cell = i.cell(-300, 300);
        o.text(&words::cell(cell));
        o.text(&words::cell_rect(CellRect::at(cell, i.cell(0, 40))));
        let street = |runs_up| StreetId {
            junction: Cell::new(cell.x, cell.y),
            runs_up,
        };
        o.text(&words::street(street(true)));
        o.text(&words::side(SideId {
            street: street(false),
            curb_lane: 3,
        }));
    });
    a.ask("json written", |i, o| {
        let value = a_value(i, 0);
        o.text(&value.write("", true));
        o.text(&value.write("\t", true));
        o.text(&value.write("  ", false));
    });
    a.ask("json numbers written", |i, o| {
        let x = i.number();
        let ten = ten_to(i.whole(-30, 30));
        o.text(&Json::Number(x * ten).write("", true));
    });
    a.ask("json read", |i, o| {
        let value = a_value(i, 0);
        let text = value.write(if i.yes() { "\n" } else { "" }, true);
        read(&broken(&text, i), o);
    });
    a.ask("json numbers read", |i, o| {
        let mut text = String::from(if i.yes() { "-" } else { "" });
        for _ in 0..i.whole(0, 22) {
            text.push(i.one_of(&['0', '1', '2', '3', '4', '5', '6', '7', '8', '9', '.']));
        }
        if i.yes() {
            text += i.one_of(&["e", "E", "e-", "e+"]);
            for _ in 0..i.whole(0, 3) {
                text.push(i.one_of(&['0', '1', '2', '3', '4', '5', '6', '7', '8', '9']));
            }
        }
        read(&text, o);
    });
    a.ask("json oddities", |i, o| {
        let text: String = (0..i.whole(0, 9)).map(|_| i.one_of(&PIECES)).collect();
        read(&text, o);
    });
}

/// As the engine reads it out of a text, which is not always the nearest float.
fn ten_to(power: i64) -> f64 {
    let read = Json::parse(&format!("1e{power}"));
    read.expect("a number").as_f64().expect("a number")
}

const PIECES: [&str; 25] = [
    "{",
    "}",
    "[",
    "]",
    ":",
    ",",
    "\"a\"",
    "1",
    "-",
    "true",
    "nul",
    "\"\\u00e9\"",
    "\"\\ud83c\\udf7c\"",
    "\"\\ud83c\"",
    "\"\\udf7c\"",
    "\"\\u12",
    "\"\\x\"",
    "\n",
    " ",
    "é",
    "\"b\n\"",
    "\"\\/\\b\\f\\r\\t\\n\"",
    "1.5e",
    "\"",
    "\"\\u0000x\"",
];

fn read(text: &str, o: &mut Answers) {
    let read = Json::parse(text);
    o.yes(read.is_ok());
    match read {
        Ok(value) => {
            o.text(&value.write("", false));
            if let Json::Number(value) = value {
                o.number(value);
            }
        }
        Err(fault) => {
            o.whole(fault.line as i64);
            o.text(&fault.what);
        }
    }
}

fn broken(text: &str, i: &mut Inputs) -> String {
    let mut letters: Vec<char> = text.chars().collect();
    let at = i.whole(0, letters.len() as i64 - 1) as usize;
    match i.whole(0, 3) {
        0 => drop(letters.remove(at)),
        1 => letters.truncate(at),
        2 => letters.insert(at, letters[at]),
        _ => {}
    }
    letters.into_iter().collect()
}

fn a_value(i: &mut Inputs, depth: usize) -> Json {
    match i.whole(0, if depth < 3 { 9 } else { 5 }) {
        0 => Json::Null,
        1 => Json::Bool(i.yes()),
        2 => Json::Whole(i.whole(-5000, 5000)),
        3 => Json::Number(i.number()),
        4 => Json::Text(a_text(i) + "\\\"\n\t\r"),
        5 => Json::Text(a_text(i)),
        6 | 7 => Json::List((0..i.whole(0, 5)).map(|_| a_value(i, depth + 1)).collect()),
        _ => {
            let mut record = OrderedMap::new();
            for _ in 0..i.whole(0, 5) {
                let key = a_text(i);
                record.insert(key, a_value(i, depth + 1));
            }
            Json::Record(record)
        }
    }
}
