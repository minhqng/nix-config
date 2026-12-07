"""Deterministic, round-trip-verified TOML serialization using stdlib tomllib."""

from __future__ import annotations

import datetime
import math
import re
import tomllib
from typing import Any

_BARE_KEY_RE = re.compile(r"^[A-Za-z0-9_-]+$")


def _format_key(key: str) -> str:
    if key and _BARE_KEY_RE.match(key):
        return key
    return _format_string(key)


def _format_string(value: str) -> str:
    out = ['"']
    for ch in value:
        code = ord(ch)
        if ch == "\\":
            out.append("\\\\")
        elif ch == '"':
            out.append('\\"')
        elif ch == "\b":
            out.append("\\b")
        elif ch == "\t":
            out.append("\\t")
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\f":
            out.append("\\f")
        elif ch == "\r":
            out.append("\\r")
        elif code < 0x20 or code == 0x7F:
            out.append(f"\\u{code:04x}")
        else:
            out.append(ch)
    out.append('"')
    return "".join(out)


def _format_scalar(value: Any) -> str:
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        if math.isnan(value):
            return "nan"
        if math.isinf(value):
            return "inf" if value > 0 else "-inf"
        rendered = repr(value)
        if "." not in rendered and "e" not in rendered and "E" not in rendered:
            rendered += ".0"
        return rendered
    if isinstance(value, str):
        return _format_string(value)
    if isinstance(value, datetime.datetime):
        return value.isoformat()
    if isinstance(value, datetime.date):
        return value.isoformat()
    if isinstance(value, datetime.time):
        return value.isoformat()
    raise TypeError(f"Unsupported TOML scalar type: {type(value)!r}")


def _is_array_of_tables(value: Any) -> bool:
    return isinstance(value, list) and len(value) > 0 and all(isinstance(item, dict) for item in value)


def _format_inline(value: Any) -> str:
    if isinstance(value, list):
        inner = ", ".join(_format_inline(item) for item in value)
        return f"[{inner}]"
    if isinstance(value, dict):
        items = ", ".join(f"{_format_key(k)} = {_format_inline(v)}" for k, v in sorted(value.items()))
        return f"{{{items}}}"
    return _format_scalar(value)


def _emit_table(
    lines: list[str],
    table: dict[str, Any],
    prefix: tuple[str, ...],
) -> None:
    scalars: list[tuple[str, Any]] = []
    subtables: list[tuple[str, dict[str, Any]]] = []
    array_tables: list[tuple[str, list[dict[str, Any]]]] = []

    for key in sorted(table.keys()):
        val = table[key]
        if isinstance(val, dict):
            subtables.append((key, val))
        elif _is_array_of_tables(val):
            array_tables.append((key, val))
        else:
            scalars.append((key, val))

    if prefix and (scalars or (not subtables and not array_tables)):
        header = ".".join(_format_key(p) for p in prefix)
        lines.append(f"[{header}]")

    for key, val in scalars:
        lines.append(f"{_format_key(key)} = {_format_inline(val)}")

    for key, sub in subtables:
        if lines and lines[-1] != "":
            lines.append("")
        _emit_table(lines, sub, (*prefix, key))

    for key, items in array_tables:
        header = ".".join(_format_key(p) for p in (*prefix, key))
        for item in items:
            if lines and lines[-1] != "":
                lines.append("")
            lines.append(f"[[{header}]]")
            _emit_table(lines, item, ())


def dumps(data: dict[str, Any], header_comment: str | None = None) -> str:
    """Serialize a dict to canonical TOML and verify lossless tomllib round-trip."""
    if not isinstance(data, dict):
        raise TypeError("Top-level TOML document must be a dictionary")

    lines: list[str] = []
    if header_comment:
        for raw_line in header_comment.splitlines():
            lines.append(f"# {raw_line}" if raw_line else "#")
        lines.append("")

    _emit_table(lines, data, ())
    rendered = "\n".join(line for line in lines).rstrip() + "\n"
    if rendered == "\n":
        rendered = ""

    parsed = tomllib.loads(rendered)
    if parsed != data:
        raise ValueError("Serialized TOML failed strict tomllib round-trip verification")
    return rendered


def loads(text: str) -> dict[str, Any]:
    """Parse TOML string using stdlib tomllib."""
    return tomllib.loads(text)
