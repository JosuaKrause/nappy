"""Reads a GDScript file into a tree: its classes, their members, and every expression of their functions.

It reads what `src/` is written in, no more, and stops with a `Fault` that names the line at anything else, so that no
line is left out in silence. `tools/lib_old_game_calls.py` gives each expression its type.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field, replace


class Fault(Exception):
    """A line this reader does not understand."""


@dataclass(frozen=True)
class Token:
    kind: str  # name, number, text, node, sign, end
    text: str
    line: int
    indent: int
    first: bool  # it begins a line that no backslash joins to the one before


@dataclass(frozen=True)
class TypeName:
    """A type as it is written: `Array[Plan]` has one of `of`, `StreetNetwork.Segment` a point in its name."""

    name: str
    of: tuple[TypeName, ...] = ()


@dataclass
class Expr:
    """One expression. `kind` says how `text`, `parts`, `type` and `function` are to be read."""

    kind: str
    line: int
    text: str = ""
    parts: list[Expr] = field(default_factory=list)
    type: TypeName | None = None
    function: Function | None = None


@dataclass
class Parameter:
    name: str
    type: TypeName | None
    default: Expr | None


@dataclass
class Function:
    name: str
    line: int
    parameters: list[Parameter]
    returns: TypeName | None
    static: bool
    body: list[Statement] = field(default_factory=list)


@dataclass
class Variable:
    name: str
    line: int
    type: TypeName | None
    value: Expr | None
    constant: bool
    setter: Function | None = None
    getter: Function | None = None


@dataclass
class Statement:
    """One statement: the expressions it reads, those it writes, what it names, and what stands under it."""

    kind: str
    line: int
    reads: list[Expr] = field(default_factory=list)
    writes: list[Expr] = field(default_factory=list)
    variable: Variable | None = None
    names: list[Parameter] = field(default_factory=list)
    body: list[Statement] = field(default_factory=list)


@dataclass
class Class:
    name: str
    extends: str
    line: int
    functions: dict[str, Function] = field(default_factory=dict)
    variables: dict[str, Variable] = field(default_factory=dict)
    signals: dict[str, int] = field(default_factory=dict)
    enums: dict[str, tuple[str, ...]] = field(default_factory=dict)
    inner: dict[str, Class] = field(default_factory=dict)


TOKEN = re.compile(
    r"""
    (?P<space>[ \t\r]+|\\\r?\n)
  | (?P<comment>\#[^\n]*)
  | (?P<newline>\n)
  | (?P<text>[&^r]?(?:\"\"\"(?:\\.|[^\\])*?\"\"\"|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'))
  | (?P<number>0x[\da-fA-F_]+|0b[01_]+|(?:\d[\d_]*\.?[\d_]*|\.\d[\d_]*)(?:[eE][+-]?\d+)?)
  | (?P<node>\$(?:"[^"]*"|[\w/]+))
  | (?P<name>[A-Za-z_]\w*)
  | (?P<sign>\*\*=|<<=|>>=|->|:=|==|!=|<=|>=|&&|\|\||\*\*|<<|>>
      |\+=|-=|\*=|/=|%=|&=|\|=|\^=|\.\.|[-+*/%&|^~!<>=()\[\]{},:;.@])
    """,
    re.VERBOSE | re.DOTALL,
)
ASSIGNS = {"=", "+=", "-=", "*=", "/=", "%=", "**=", "&=", "|=", "^=", "<<=", ">>="}
# How tightly each sign between two values binds.
BINDS = {
    "as": 1,
    "if": 2,
    "or": 3,
    "||": 3,
    "and": 4,
    "&&": 4,
    "in": 6,
    "not": 6,
    **dict.fromkeys(("==", "!=", "<", ">", "<=", ">="), 7),
    "|": 8,
    "^": 9,
    "&": 10,
    "<<": 11,
    ">>": 11,
    "+": 12,
    "-": 12,
    "*": 13,
    "/": 13,
    "%": 13,
    "**": 16,
    "is": 17,
}
NOT_BINDS, SIGN_BINDS, AWAIT_BINDS = 5, 14, 18
TAB = 4


def tokens(text: str) -> list[Token]:
    found: list[Token] = []
    at, line, indent, first, start = 0, 1, 0, True, 0
    while at < len(text):
        match = TOKEN.match(text, at)
        if not match:
            raise Fault(f"line {line}: cannot read {text[at : at + 20]!r}")
        kind, piece = str(match.lastgroup), match.group()
        if kind == "newline":
            first, start = True, match.end()
        elif kind not in ("space", "comment"):
            if first:
                indent = len(text[start:at].expandtabs(TAB))
            found.append(Token(kind, piece, line, indent, first))
            first = False
        line += piece.count("\n")
        at = match.end()
    found.append(Token("end", "", line, -1, True))
    return found


class Reader:
    """Reads one file's tokens from front to back."""

    def __init__(self, text: str) -> None:
        self._tokens = tokens(text)
        self._at = 0
        # Inside brackets a line's end ends nothing.
        self._depth = 0

    # -- tokens

    def _now(self) -> Token:
        return self._tokens[self._at]

    def _next(self) -> Token:
        token = self._now()
        self._at += 1
        return token

    def _goes_on(self) -> bool:
        """Whether the next token still belongs to this line."""
        token = self._now()
        return token.kind != "end" and (self._depth > 0 or not token.first)

    def _is(self, text: str) -> bool:
        return self._goes_on() and self._now().text == text and self._now().kind != "text"

    def _take(self, text: str) -> bool:
        if self._is(text):
            self._at += 1
            return True
        return False

    def _need(self, text: str) -> Token:
        if not self._is(text):
            raise self._fault(f"{text!r} has to stand here")
        return self._next()

    def _name(self) -> str:
        if not self._goes_on() or self._now().kind != "name":
            raise self._fault("a name has to stand here")
        return self._next().text

    def _fault(self, why: str) -> Fault:
        return Fault(f"line {self._now().line}: {why}, not {self._now().text!r}")

    # -- classes

    def file(self) -> Class:
        whole = Class("", "RefCounted", 1)
        self._members(whole, 0)
        if self._now().kind != "end":
            raise self._fault("the file has to end here")
        return whole

    def _members(self, into: Class, indent: int) -> None:
        while self._now().kind != "end" and self._now().indent == indent:
            self._member(into)

    def _member(self, into: Class) -> None:
        begins = self._next()
        static = begins.text == "static"
        word = self._next().text if static else begins.text
        if word == "@":
            self._annotation()
        elif word == "class_name":
            into.name = self._name()
            if self._take("extends"):
                into.extends = self._class_named()
        elif word == "extends":
            into.extends = self._class_named()
        elif word in ("var", "const"):
            made = self._variable(word == "const", begins.line)
            self._property(made)
            into.variables[made.name] = made
        elif word == "func":
            function = self._function(static, begins.indent)
            into.functions[function.name] = function
        elif word == "signal":
            into.signals[self._name()] = begins.line
            if self._is("("):
                self._parameters()
        elif word == "enum":
            named = self._name() if self._now().kind == "name" else ""
            into.enums[named] = self._enum()
        elif word == "class":
            inner = Class(self._name(), "RefCounted", begins.line)
            if self._take("extends"):
                inner.extends = self._class_named()
            self._need(":")
            self._members(inner, self._now().indent)
            into.inner[inner.name] = inner
        elif word != "pass":
            self._at -= 1
            raise self._fault("a member has to stand here")

    def _annotation(self) -> None:
        self._name()
        if self._is("("):
            self._arguments()

    def _class_named(self) -> str:
        if self._now().kind == "text":
            return self._next().text
        return self._type().name

    def _enum(self) -> tuple[str, ...]:
        self._need("{")
        self._depth += 1
        values = []
        while not self._is("}"):
            values.append(self._name())
            if self._take("="):
                self._expression()
            if not self._take(","):
                break
        self._need("}")
        self._depth -= 1
        return tuple(values)

    def _variable(self, constant: bool, line: int) -> Variable:
        made = Variable(self._name(), line, None, None, constant)
        if self._take(":="):
            made.value = self._expression()
            return made
        if self._is(":") and not self._begins_a_property():
            self._need(":")
            made.type = self._type()
        if self._take("="):
            made.value = self._expression()
        return made

    def _begins_a_property(self) -> bool:
        after = self._tokens[self._at + 1]
        return after.first or after.text in ("set", "get")

    def _property(self, made: Variable) -> None:
        """What stands under a variable that answers with a function of its own."""
        if not self._take(":"):
            return
        indent = self._now().indent
        while self._now().kind != "end" and self._now().text in ("set", "get") and self._now().indent == indent:
            begins = self._next()
            function = Function(begins.text, begins.line, [], None, False)
            if self._take("="):
                self._name()
            else:
                if self._is("("):
                    function.parameters = self._parameters()
                    for parameter in function.parameters:
                        parameter.type = parameter.type or made.type
                        parameter.default = parameter.default or (None if made.type else made.value)
                function.body = self._block(begins.indent)
                if begins.text == "set":
                    made.setter = function
                else:
                    made.getter = function
            self._take(",")

    # -- functions

    def _function(self, static: bool, above: int) -> Function:
        line = self._now().line
        named = self._name() if self._now().kind == "name" else ""
        made = Function(named, line, self._parameters(), None, static)
        if self._take("->"):
            made.returns = self._type()
        made.body = self._block(above)
        return made

    def _parameters(self) -> list[Parameter]:
        self._need("(")
        self._depth += 1
        found = []
        while not self._is(")"):
            made = Parameter(self._name(), None, None)
            if self._take(":="):
                made.default = self._expression()
            else:
                if self._take(":"):
                    made.type = self._type()
                if self._take("="):
                    made.default = self._expression()
            found.append(made)
            if not self._take(","):
                break
        self._need(")")
        self._depth -= 1
        return found

    def _type(self) -> TypeName:
        name = self._name()
        while self._take("."):
            name += "." + self._name()
        of = []
        if self._take("["):
            of.append(self._type())
            while self._take(","):
                of.append(self._type())
            self._need("]")
        return TypeName(name, tuple(of))

    # -- statements

    def _block(self, above: int) -> list[Statement]:
        """What stands under a colon: the rest of the line, or the lines further in than `above`."""
        self._need(":")
        depth, self._depth = self._depth, 0
        found = []
        if self._now().first:
            indent = self._now().indent
            if indent <= above:
                raise self._fault("a line further in has to stand here")
            while self._now().first and self._now().indent == indent:
                found += self._line()
        else:
            found = self._line()
        self._depth = depth
        return found

    def _line(self) -> list[Statement]:
        found = [self._statement()]
        while self._take(";"):
            if self._goes_on():
                found.append(self._statement())
        return found

    def _statement(self) -> Statement:
        begins = self._now()
        line, indent, word = begins.line, begins.indent, begins.text if begins.kind != "text" else ""
        made = Statement(word, line)
        if word == "@":
            self._next()
            self._annotation()
        elif word in ("var", "const"):
            self._next()
            made.variable = self._variable(word == "const", line)
        elif word in ("pass", "break", "continue", "breakpoint"):
            self._next()
        elif word == "return":
            self._next()
            if self._goes_on() and self._now().text not in (";", ")", ",", "]", "}"):
                made.reads.append(self._expression())
        elif word in ("if", "elif", "while"):
            self._next()
            made.reads.append(self._expression())
            made.body = self._block(indent)
        elif word == "else":
            self._next()
            made.body = self._block(indent)
        elif word == "for":
            self._next()
            named = Parameter(self._name(), None, None)
            if self._take(":"):
                named.type = self._type()
            made.names.append(named)
            self._need("in")
            made.reads.append(self._expression())
            made.body = self._block(indent)
        elif word == "match":
            self._next()
            made.reads.append(self._expression())
            self._need(":")
            inner = self._now().indent
            while self._now().first and self._now().indent == inner and inner > indent:
                made.body.append(self._branch())
        else:
            made.kind = "does"
            value = self._expression()
            if self._goes_on() and self._now().text in ASSIGNS:
                made.kind = self._next().text
                made.writes.append(value)
                made.reads.append(self._expression())
            else:
                made.reads.append(value)
        return made

    def _branch(self) -> Statement:
        made = Statement("branch", self._now().line)
        indent = self._now().indent
        # A branch begins a line of its own, whatever stands before it.
        self._tokens[self._at] = replace(self._now(), first=False)
        while True:
            made.reads.append(self._pattern(made))
            if not self._take(","):
                break
        if self._take("when"):
            made.reads.append(self._expression())
        made.body = self._block(indent)
        return made

    def _pattern(self, into: Statement) -> Expr:
        if self._take("var"):
            into.names.append(Parameter(self._name(), None, None))
            return Expr("text", self._now().line)
        return self._expression()

    # -- expressions

    def _expression(self, tightness: int = 0) -> Expr:
        left = self._front()
        while self._goes_on() and self._now().kind in ("name", "sign"):
            sign = self._now()
            binds = BINDS.get(sign.text, -1)
            if binds < 0 or binds <= tightness:
                break
            self._next()
            if sign.text == "as":
                left = Expr("as", sign.line, parts=[left], type=self._type())
            elif sign.text == "is":
                self._take("not")
                left = Expr("is", sign.line, parts=[left], type=self._type())
            elif sign.text == "if":
                asked = self._expression(binds)
                self._need("else")
                left = Expr("either", sign.line, parts=[left, asked, self._expression(binds - 1)])
            else:
                if sign.text == "not":
                    self._need("in")
                left = Expr("both", sign.line, sign.text, [left, self._expression(binds)])
        return left

    def _front(self) -> Expr:
        token = self._next()
        line, text = token.line, token.text
        if token.kind == "text":
            made = Expr("text", line, text)
        elif token.kind in ("number", "node"):
            made = Expr(token.kind, line, text)
        elif text in ("not", "!"):
            return Expr("one", line, text, [self._expression(NOT_BINDS)])
        elif text in ("-", "+", "~"):
            return Expr("one", line, text, [self._expression(SIGN_BINDS)])
        elif text == "await":
            return Expr("await", line, parts=[self._expression(AWAIT_BINDS)])
        elif text == "func":
            return Expr("lambda", line, function=self._function(False, token.indent))
        elif text == "%":
            made = Expr("node", line, "%" + self._name())
        elif text == "(":
            self._depth += 1
            made = self._expression()
            self._need(")")
            self._depth -= 1
        elif text == "[":
            made = Expr("array", line, parts=self._until("]"))
        elif text == "{":
            made = self._dictionary(line)
        elif token.kind == "name":
            made = Expr("name", line, text)
        else:
            self._at -= 1
            raise self._fault("a value has to stand here")
        return self._behind(made)

    def _behind(self, made: Expr) -> Expr:
        """What hangs on a value: a member, a call, an index."""
        while self._goes_on():
            token = self._now()
            if token.kind != "sign" or token.text not in (".", "(", "["):
                break
            if token.text == ".":
                self._next()
                made = Expr("member", token.line, self._name(), [made])
            elif token.text == "(":
                made = Expr("call", made.line, parts=[made, *self._arguments()])
            else:
                self._next()
                made = Expr("index", token.line, parts=[made, *self._until("]")])
        return made

    def _arguments(self) -> list[Expr]:
        self._need("(")
        return self._until(")")

    def _until(self, closes: str) -> list[Expr]:
        self._depth += 1
        found = []
        while not self._is(closes):
            found.append(self._expression())
            if not self._take(","):
                break
        self._need(closes)
        self._depth -= 1
        return found

    def _dictionary(self, line: int) -> Expr:
        self._depth += 1
        parts = []
        while not self._is("}"):
            key = self._expression()
            if self._take("="):
                key = Expr("text", key.line, key.text)
            else:
                self._need(":")
            parts += [key, self._expression()]
            if not self._take(","):
                break
        self._need("}")
        self._depth -= 1
        return Expr("dictionary", line, parts=parts)


def read(text: str) -> Class:
    """The class a file is."""
    return Reader(text).file()
