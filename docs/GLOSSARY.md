# Glossary - Blazon

Forever (`Interface: 16001`) only.

---

## Concepts

| Term | Meaning |
| --- | --- |
| Class string | A space-separated list of utility classes, e.g. `"p-4 bg-slate-800 rounded"` |
| Utility class | One class that sets one style property, e.g. `p-4`, named as in Tailwind CSS |
| Variant | A prefix that makes a utility conditional, e.g. `hover:`. Supported: `hover`, `disabled`, `active` |
| Style table | The parsed result for a set of classes: plain Lua fields such as `padding`, `bg`, `radius` |
| Token | A named design value (colour, spacing step, radius, font size) |

## Modules

The global is `Blazon`; `BZ` below is the short alias (`local BZ = Blazon`).

| Term | Meaning |
| --- | --- |
| `BZ.Tokens` | Design token lookups. Pure Lua |
| `BZ.Position` | Absolute positioning maths: style in, anchors out. Pure Lua |
| `BZ.Values` | Parsing of arbitrary values (`[13px]`, `[#1e293b]`): lengths and colours. Pure Lua |
| `BZ.Parser` | Class string to style table, cached per string. Pure Lua |
| `BZ.Style` | Merges a parsed result with interaction state (hover, active, disabled). Pure Lua |
| `BZ.Layout` | Flex layout maths: child sizes in, positions out. Pure Lua |
| `BZ.Apply` | WoW adapter: applies a style table to frames and font strings, defers protected frames in combat |
| `BZ.Presets` | `Panel` and `Window`, built on the widgets. |
| `BZ.Widgets` | `Box`, `Text`, `Button`. |

## Config flags

| Flag | Meaning |
| --- | --- |
| `STRICT` | `true` = report unknown classes in chat (development aid) |
