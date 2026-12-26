"""Finds what each script of the old game asks of a class of another part: every function called, every field read or
written, every signal listened to or told.

The scripts are typed, so what a member is asked of is known from what is declared: a variable, a parameter, a
function's answer, through what a class extends and through chains. What a class is asked is:

- a **member** by its own name, under the class that declares it, or under the class it was asked of where only the
  engine declares it (`global_position`);
- `new`, for a class that is made;
- `is`, for what is asked whether it is one of the class, by `is` or by `as`;
- `Kind.VALUE`, for a value of an enum, and `Kind` for the enum handed on whole.

**Three calls cross a border that a reader does not see at the call itself**, and count too: one a script makes on
itself that a class it extends answers; one on its own part's class where another part's class overrides it
(`answered`); and a script reached by its path in a `preload`.

A function handed on as a value stands where it is handed on; the `call()` that runs it says nothing of whose it is.

A member whose class cannot be told is a `Doubt` with its line and never dropped. `ENGINE_TOO` is what keeps the
engine's members out of the doubts: names the engine has as well as a script.
"""

from __future__ import annotations

import re
from collections.abc import Iterator
from dataclasses import dataclass, field, replace
from pathlib import Path

import lib_gdscript as gd

# Two autoloads are named in the code by another word than their file; each stands for the one there is of it.
AUTOLOADS = {"tuning": "Tuning", "event_bus": "EventBus"}
SCRIPT_PATH = re.compile(r"res://(src/[\w/]+\.gd)")
LISTENS = ("connect", "disconnect", "is_connected")
# An array's functions that answer with one of what it holds, and those that answer with an array of the same.
ONE_OF = {"front", "back", "pop_back", "pop_front", "pop_at", "pick_random", "get", "min", "max"}
SAME_AGAIN = {"duplicate", "slice", "filter"}
COMPARES = {"==", "!=", "<", ">", "<=", ">=", "in", "not", "and", "or", "&&", "||"}


@dataclass(frozen=True)
class Value:
    """What is known of a value: of which type it is, and whether it is one of it, the class itself, or an enum."""

    name: str
    what: str = "one"
    of: tuple[Value, ...] = ()


# What the engine has or a plain value is, and what cannot be told.
ENGINE = Value("", "engine")
UNKNOWN = Value("", "unknown")


@dataclass(frozen=True)
class Use:
    """One place where a script asks a class of something."""

    script: str
    path: str
    line: int
    owner: str  # the class that is asked, `Outer.Inner` for one within another
    member: str
    how: str  # calls, reads, writes, listens, tells, makes, asks, answered
    answered_by: str = ""  # the class that overrides it, for one that is answered there


@dataclass(frozen=True)
class Doubt:
    """A member whose class cannot be told, or a name nothing gives."""

    script: str
    path: str
    line: int
    member: str


@dataclass
class Script:
    """One class of the old game, a file's or one within a file."""

    name: str
    path: str
    tree: gd.Class
    outer: Script | None
    inner: dict[str, Script] = field(default_factory=dict)

    @property
    def file(self) -> str:
        """The class of the whole file, which is what a part answers for."""
        return self.name.split(".")[0]


@dataclass(frozen=True)
class Found:
    """A member with the class that declares it."""

    script: Script
    kind: str  # function, variable, signal, enum, value, class


class OldGame:
    """Every script, and what it asks of the others."""

    def __init__(self, source: Path) -> None:
        self.scripts: dict[str, Script] = {}
        self._by_path: dict[str, Script] = {}
        for path in sorted(source.rglob("*.gd")):
            where = f"src/{path.relative_to(source).as_posix()}"
            try:
                tree = gd.read(path.read_text(encoding="utf-8"))
            except gd.Fault as fault:
                raise gd.Fault(f"{where}: {fault}") from fault
            name = tree.name or AUTOLOADS.get(path.stem, path.stem)
            self._by_path[where] = self._add(name, where, tree, None)
        self._types: dict[tuple[str, str], Value] = {}
        self._below: dict[str, list[Script]] = {}
        for script in self.scripts.values():
            for above in list(self.chain(script))[1:]:
                self._below.setdefault(above.name, []).append(script)
        self._global = {name for name, script in self.scripts.items() if script.tree.name == name}

    def _add(self, name: str, path: str, tree: gd.Class, outer: Script | None) -> Script:
        made = Script(name, path, tree, outer)
        self.scripts[name] = made
        for inner in tree.inner.values():
            made.inner[inner.name] = self._add(f"{name}.{inner.name}", path, inner, made)
        return made

    # -- what is declared

    def base(self, script: Script) -> Script | None:
        extends = script.tree.extends
        if by_path := SCRIPT_PATH.search(extends):
            return self._by_path.get(by_path.group(1))
        if script.outer and extends in script.outer.inner:
            return script.outer.inner[extends]
        return self.scripts.get(extends)

    def chain(self, script: Script | None) -> Iterator[Script]:
        """The class and all it extends, itself first."""
        while script:
            yield script
            script = self.base(script)

    def find(self, script: Script, name: str) -> Found | None:
        """The member of that name, from the class that declares it."""
        for above in self.chain(script):
            tree = above.tree
            for kind, those in (("function", tree.functions), ("variable", tree.variables), ("signal", tree.signals)):
                if name in those:
                    return Found(above, kind)
            if name in above.inner:
                return Found(above, "class")
            if name and name in tree.enums:
                return Found(above, "enum")
            if name in tree.enums.get("", ()):
                return Found(above, "value")
        return None

    def below(self, script: Script) -> list[Script]:
        return self._below.get(script.name, [])

    def type_of(self, written: gd.TypeName | None, script: Script) -> Value:
        """What a type as it is written in a script stands for."""
        if written is None or written.name == "Variant":
            return UNKNOWN
        if written.name in ("Array", "Dictionary"):
            return Value(written.name, of=tuple(self.type_of(of, script) for of in written.of))
        first, *rest = written.name.split(".")
        value = self._named(first, script)
        for name in rest:
            value = self._within(value, name)
        if value.what == "class":
            return replace(value, what="one")
        return ENGINE

    def _named(self, name: str, script: Script) -> Value:
        """A class by the name it has in a script."""
        scope: Script | None = script
        while scope:
            found = self.find(scope, name)
            if found:
                return self.value_of(found, name)
            scope = scope.outer
        return Value(name, "class") if name in self._global else ENGINE

    def _within(self, value: Value, name: str) -> Value:
        found = self.find(self.scripts[value.name], name) if value.what == "class" else None
        return self.value_of(found, name) if found else ENGINE

    def value_of(self, found: Found, name: str) -> Value:
        """What a member gives when it is read, or a function when it is called."""
        tree = found.script.tree
        if found.kind == "class":
            return Value(found.script.inner[name].name, "class")
        if found.kind == "enum":
            return Value(f"{found.script.name}.{name}", "enum")
        if found.kind == "signal":
            return Value(name, "signal")
        if found.kind == "value":
            return ENGINE
        if found.kind == "function":
            returns = tree.functions[name].returns
            return self.type_of(returns, found.script) if returns else ENGINE
        key = (found.script.name, name)
        if key not in self._types:
            # One that is worked out from itself stays unknown.
            self._types[key] = UNKNOWN
            variable = tree.variables[name]
            if variable.type:
                self._types[key] = self.type_of(variable.type, found.script)
            elif variable.value:
                self._types[key] = Reading(self, found.script, silent=True).value(variable.value, [{}])
        return self._types[key]

    def script_at(self, path: str) -> Script | None:
        found = SCRIPT_PATH.search(path)
        return self._by_path.get(found.group(1)) if found else None

    def autoload(self, name: str) -> Value | None:
        return Value(name) if name in AUTOLOADS.values() else None

    # -- what is asked

    def asked(self) -> tuple[list[Use], list[Doubt]]:
        """Everything any script asks of any other class, and every doubt."""
        uses: list[Use] = []
        doubts: list[Doubt] = []
        for script in self.scripts.values():
            reading = Reading(self, script)
            reading.whole()
            uses += reading.uses
            doubts += reading.doubts
        return uses, doubts


Scope = list[dict[str, Value]]


class Reading:
    """Reads one class from front to back and keeps what it asks."""

    def __init__(self, game: OldGame, script: Script, silent: bool = False) -> None:
        self._game = game
        self._script = script
        self._silent = silent
        self._function = ""
        self.uses: list[Use] = []
        self.doubts: list[Doubt] = []

    def whole(self) -> None:
        for variable in self._script.tree.variables.values():
            if variable.value:
                self.value(variable.value, [{}])
            for own in (variable.setter, variable.getter):
                if own:
                    self._run(own, [{}])
        for function in self._script.tree.functions.values():
            self._function = function.name
            self._run(function, [{}])

    # -- statements

    def _run(self, function: gd.Function, scope: Scope) -> None:
        here: dict[str, Value] = {}
        inside = [*scope, here]
        for parameter in function.parameters:
            default = self.value(parameter.default, inside) if parameter.default else UNKNOWN
            here[parameter.name] = self._typed(parameter.type) if parameter.type else default
        self._block(function.body, inside)

    def _typed(self, written: gd.TypeName) -> Value:
        return self._game.type_of(written, self._script)

    def _block(self, body: list[gd.Statement], scope: Scope) -> None:
        inside = [*scope, {}]
        for statement in body:
            self._statement(statement, inside)

    def _statement(self, statement: gd.Statement, scope: Scope) -> None:
        if made := statement.variable:
            value = self.value(made.value, scope) if made.value else UNKNOWN
            scope[-1][made.name] = self._typed(made.type) if made.type else value
        for expression in statement.writes:
            self.value(expression, scope, "writes")
            if statement.kind != "=":
                self.value(expression, scope)
        read = [self.value(expression, scope) for expression in statement.reads]
        inside = [*scope, {}]
        for name in statement.names:
            if name.type:
                inside[-1][name.name] = self._typed(name.type)
            else:
                inside[-1][name.name] = self._one_of(read[0]) if statement.kind == "for" else UNKNOWN
        self._block(statement.body, inside)

    @staticmethod
    def _one_of(value: Value) -> Value:
        """What a walk over a value gives."""
        if value.name in ("Array", "Dictionary") and value.what == "one":
            return value.of[0] if value.of else UNKNOWN
        return ENGINE if value is ENGINE else UNKNOWN

    # -- expressions

    def value(self, expression: gd.Expr, scope: Scope, how: str = "reads") -> Value:
        """What an expression gives. What it asks on the way is kept."""
        kind, parts = expression.kind, expression.parts
        if kind == "name":
            return self._name(expression, scope, how)
        if kind == "member":
            return self._member(expression, scope, how)
        if kind == "call":
            return self._call(expression, scope)
        if kind == "lambda" and expression.function:
            self._run(expression.function, scope)
            return ENGINE
        if kind == "await":
            return self.value(parts[0], scope, "listens")
        # What is written through an index or a part of a place is written in the member that holds it.
        read = [
            self.value(part, scope, how if kind == "index" and not at else "reads") for at, part in enumerate(parts)
        ]
        if kind in ("as", "is") and expression.type:
            asked = self._typed(expression.type)
            if asked.what == "one" and asked.name in self._game.scripts:
                self._keep(self._game.scripts[asked.name], "is", "asks", expression.line)
            return asked if kind == "as" else ENGINE
        if kind == "either":
            return read[0] if read[0].what not in ("engine", "unknown") else read[2]
        if kind == "both":
            return ENGINE if expression.text in COMPARES else read[0]
        if kind == "index":
            if read[0].name == "Dictionary":
                return read[0].of[1] if len(read[0].of) > 1 else UNKNOWN
            return self._one_of(read[0])
        if kind == "array":
            return Value("Array")
        if kind == "dictionary":
            return Value("Dictionary")
        return ENGINE

    def _name(self, expression: gd.Expr, scope: Scope, how: str, called: bool = False) -> Value:
        name = expression.text
        for names in reversed(scope):
            if name in names:
                return names[name]
        if name == "self":
            return Value(self._script.name)
        if name == "super":
            above = self._game.base(self._script)
            return Value(above.name, "above") if above else ENGINE
        around: Script | None = self._script
        while around:
            if found := self._game.find(around, name):
                self._meet(around, found, name, how, expression.line, called, True)
                return self._given(found, name, called)
            around = around.outer
        if autoload := self._game.autoload(name):
            return autoload
        script = self._game.scripts.get(name)
        return Value(name, "class") if script and script.tree.name == name else ENGINE

    def _given(self, found: Found, name: str, called: bool) -> Value:
        """What a member gives; a function's name alone is the function, which only `call` can ask."""
        return ENGINE if found.kind == "function" and not called else self._game.value_of(found, name)

    def _member(self, expression: gd.Expr, scope: Scope, how: str, called: bool = False) -> Value:
        name, line = expression.text, expression.line
        passed = "tells" if name == "emit" else "listens" if name in LISTENS else how if how == "writes" else "reads"
        # A write through something of a class of its own changes that, and only reads what leads there.
        uses, doubts = len(self.uses), len(self.doubts)
        value = self.value(expression.parts[0], scope, passed)
        if passed == "writes" and value.name in self._game.scripts:
            del self.uses[uses:], self.doubts[doubts:]
            value = self.value(expression.parts[0], scope)
        if value.what == "unknown":
            self._doubt(name, line)
            return UNKNOWN
        if value.what == "enum":
            owner, _, enum = value.name.rpartition(".")
            script = self._game.scripts[owner]
            if name in script.tree.enums[enum]:
                self._rename_last(owner, enum, f"{enum}.{name}")
            return ENGINE
        if value.name in ("Array", "Dictionary"):
            return self._of_a_list(value, name)
        if value.name not in self._game.scripts or value.what == "signal":
            return ENGINE
        script = self._game.scripts[value.name]
        if name == "new" and value.what == "class":
            self._keep(script, "new", "makes", line)
            return replace(value, what="one")
        found = self._game.find(script, name)
        if not found:
            self._keep(script, name, "calls" if called else how, line)
            if name not in ENGINE_TOO:
                self._doubt(name, line)
            return ENGINE
        self._meet(script, found, name, how, line, called, value.what == "one")
        return self._given(found, name, called)

    @staticmethod
    def _of_a_list(value: Value, name: str) -> Value:
        if name in SAME_AGAIN:
            return value
        if value.name == "Array":
            return value.of[0] if name in ONE_OF and value.of else UNKNOWN if name in ONE_OF else ENGINE
        if name in ("keys", "values"):
            return Value("Array", of=value.of[:1] if name == "keys" else value.of[1:])
        if name in ("get", "get_or_add"):
            return value.of[1] if len(value.of) > 1 else UNKNOWN
        return ENGINE

    def _call(self, expression: gd.Expr, scope: Scope) -> Value:
        asked, *arguments = expression.parts
        if asked.kind == "name" and asked.text in ("preload", "load") and arguments and arguments[0].kind == "text":
            script = self._game.script_at(arguments[0].text)
            return Value(script.name, "class") if script else ENGINE
        if asked.kind == "name" and asked.text == "super":
            # `super()` asks the function of the same name of the class above.
            asked = gd.Expr("member", asked.line, self._function, [asked])
            if self._function == "_init":
                asked = gd.Expr("text", asked.line)
        if asked.kind == "name":
            value = self._name(asked, scope, "calls", called=True)
        elif asked.kind == "member":
            value = self._member(asked, scope, "calls", called=True)
        else:
            value = self.value(asked, scope)
        for argument in arguments:
            self.value(argument, scope)
        return value

    # -- what is kept

    def _meet(self, asked: Script, found: Found, name: str, how: str, line: int, called: bool, virtual: bool) -> None:
        if found.kind == "function":
            how = "calls"
        elif found.kind != "signal" or called:
            how = "writes" if how == "writes" else "reads"
        self._keep(found.script, name, how, line)
        if found.kind == "function" and virtual:
            for below in self._game.below(asked):
                if name in below.tree.functions and below.name != found.script.name:
                    self._keep(below, name, "answered", line, found.script)

    def _keep(self, owner: Script, member: str, how: str, line: int, declared: Script | None = None) -> None:
        if not self._silent and owner.file != self._script.file:
            asked, answers = (declared, owner.name) if declared else (owner, "")
            self.uses.append(Use(self._script.file, self._script.path, line, asked.name, member, how, answers))

    def _rename_last(self, owner: str, member: str, now: str) -> None:
        """An enum was read on the way to its value: the value is what is asked."""
        if self.uses and (self.uses[-1].owner, self.uses[-1].member) == (owner, member):
            self.uses[-1] = replace(self.uses[-1], member=now)

    def _doubt(self, member: str, line: int) -> None:
        if not self._silent:
            self.doubts.append(Doubt(self._script.file, self._script.path, line, member))


# What a script's object answers because the engine made it, as far as src/ asks for it.
ENGINE_TOO = frozenset(
    {
        "add_child",
        "centered",
        "draw_set_transform",
        "draw_set_transform_matrix",
        "free",
        "get_children",
        "get_instance_id",
        "get_node",
        "get_node_or_null",
        "get_parent",
        "get_script",
        "get_slide_collision",
        "get_slide_collision_count",
        "get_texture",
        "get_theme_constant",
        "get_theme_font",
        "get_theme_font_size",
        "get_viewport_rect",
        "global_position",
        "hide",
        "is_in_group",
        "is_inside_tree",
        "is_queued_for_deletion",
        "layer",
        "modulate",
        "mouse_filter",
        "move_child",
        "name",
        "offset",
        "physics_interpolation_mode",
        "position",
        "process_mode",
        "process_physics_priority",
        "process_priority",
        "queue_free",
        "queue_redraw",
        "reparent",
        "reset_physics_interpolation",
        "scale",
        "size",
        "texture_filter",
        "to_global",
        "to_local",
        "velocity",
        "visible",
    }
)
