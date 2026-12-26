#!/usr/bin/env python3
"""Counts what of Godot the game's code names: base classes, engine classes, global functions.

  python3 count_engine.py <repo>

Engine class = a capitalized word in code (comments and strings stripped) that is no class_name of src/ and no
ALL_CAPS constant and no inner class or enum of the file. Printed with the number of scripts and of uses.
"""
import re, sys, os, collections
repo = sys.argv[1]
STR = re.compile(r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\'')
files = sorted(os.path.join(d, f) for d, _, fs in os.walk(os.path.join(repo, "src")) for f in fs if f.endswith(".gd"))
code = {}
for p in files:
    out = []
    for line in open(p, encoding="utf-8"):
        s = line.strip()
        if not s or s.startswith("#"): continue
        line = STR.sub('""', line); i = line.find("#")
        out.append(line[:i] if i >= 0 else line)
    code[p] = "".join(out)
own = set()
for p in files:
    own |= set(re.findall(r'^class_name\s+(\w+)', code[p], re.M))
ext = collections.Counter()
for p in files:
    m = re.search(r'^extends\s+([\w."/:]+)', code[p], re.M)
    ext[(m.group(1) if m else "(none: RefCounted)") if not m or m.group(1) not in own else "a class of src/"] += 1
print("extends:"); [print(f"  {n:4} {k}") for k, n in ext.most_common()]
uses, scripts = collections.Counter(), collections.Counter()
for p in files:
    local = set(re.findall(r'^\s*(?:class|enum)\s+(\w+)', code[p], re.M)) | set(re.findall(r'^\s*const\s+(\w+)', code[p], re.M))
    ws = [w for w in re.findall(r'(?<![\w.])([A-Z][a-z]\w*)\b', code[p]) if w not in own and w not in local]
    for w in ws: uses[w] += 1
    for w in set(ws): scripts[w] += 1
print("engine classes and singletons (scripts, uses):")
for w, n in scripts.most_common():
    if n >= 1: print(f"  {n:4} {uses[w]:6} {w}")
fn = collections.Counter(); fs = collections.Counter()
G = "randf randi randf_range randi_range randomize hash rand_from_seed seed sqrt sin cos tan atan2 atan asin acos pow exp log fmod fposmod posmod lerp lerpf inverse_lerp remap smoothstep clamp clampf clampi snapped snappedf floor ceil round floori ceili roundi absf absi abs signf signi sign minf maxf mini maxi min max move_toward is_equal_approx is_zero_approx wrapf wrapi ease lerp_angle angle_difference deg_to_rad rad_to_deg str var_to_str str_to_var var_to_bytes bytes_to_var print printerr push_error push_warning load preload is_instance_valid weakref instance_from_id typeof range len".split()
for p in files:
    for g in G:
        n = len(re.findall(r'(?<![\w.])' + g + r'\(', code[p]))
        if n: fn[g] += n; fs[g] += 1
print("global functions (scripts, uses):")
for g, n in fn.most_common(): print(f"  {fs[g]:4} {n:6} {g}")
M = "move_and_slide move_and_collide get_slide_collision test_move create_tween create_timer queue_redraw queue_free add_child remove_child get_tree get_node get_viewport get_global_mouse_position draw_texture_rect_region draw_texture_rect draw_texture draw_rect draw_line draw_polyline draw_polygon draw_colored_polygon draw_circle draw_arc draw_string draw_multiline_string draw_set_transform draw_mesh draw_multimesh draw_style_box emit connect call_deferred set_process set_physics_process set_shader_parameter get_string_size get_meta set_meta is_in_group add_to_group duplicate".split()
mc = collections.Counter(); ms = collections.Counter()
for p in files:
    for m in M:
        n = len(re.findall(r'\b' + m + r'\(', code[p]))
        if n: mc[m] += n; ms[m] += 1
print("engine methods (scripts, uses):")
for m, n in mc.most_common(): print(f"  {ms[m]:4} {n:6} {m}")
V = "_ready _process _physics_process _draw _input _unhandled_input _gui_input _notification _enter_tree _exit_tree _init".split()
print("engine callbacks (scripts):")
for v in V: print(f"  {sum(1 for p in files if re.search(r'^func ' + v + r'\(', code[p], re.M)):4} {v}")
print("signals declared:", sum(len(re.findall(r'^signal\s', code[p], re.M)) for p in files), "await:", sum(len(re.findall(r'\bawait\b', code[p])) for p in files),
      "@export:", sum(len(re.findall(r'@export', code[p])) for p in files), "@onready:", sum(len(re.findall(r'@onready', code[p])) for p in files),
      "static var:", sum(len(re.findall(r'^\s*static var', code[p], re.M)) for p in files), "static func:", sum(len(re.findall(r'^\s*static func', code[p], re.M)) for p in files),
      "Dictionary-typed:", sum(len(re.findall(r'\bDictionary\b', code[p])) for p in files), "Variant:", sum(len(re.findall(r'\bVariant\b', code[p])) for p in files),
      "lambdas:", sum(len(re.findall(r'\bfunc\s*\(', code[p])) for p in files), "Callable:", sum(len(re.findall(r'\bCallable\b', code[p])) for p in files))
