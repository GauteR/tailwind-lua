---
title: Tailwind coverage
nav_order: 4
---

# Tailwind coverage

Blazon follows [Tailwind CSS](https://tailwindcss.com/) v3 naming and defaults. This page lists what is covered, how WoW differs from the web, and what is planned. Planned items are intentions, not promises.

## How it maps

| Tailwind | Blazon |
| --- | --- |
| Utility classes in a `class` attribute | A class string passed to `Box`, `Text`, `Button`, `Panel` or `Window`, or to `Parser.Parse` |
| `rem`-based spacing scale (1 unit = 0.25rem) | 1 unit = 4px, so `p-4` = 16px, `w-64` = 256px |
| Default colour palette (`slate-800`, `amber-400`) | The same names and hex values, all 22 families in 50-950 |
| `bg-black/50` colour opacity | `bg-black/50` (opacity percentage 0-100) |
| `hover:`, `disabled:`, `active:` | Same names. Driven by frame events (`OnEnter`/`OnLeave`, `OnMouseDown`/`OnMouseUp`, `Enable`/`Disable`); priority `disabled:` over `active:` over `hover:` |
| Flexbox (`flex`, `flex-col`, `gap-*`, `justify-*`, `items-*`) | A layout pass over the children you give a box with `box:Add(child)`; see [`CLASSES.md`](CLASSES.md) |
| Components via `@apply` | The `Panel` and `Window` presets; your own helper functions that build a class string |

## Differences from the web

- There is no cascade, no inheritance and no stylesheet. A class string is resolved into a plain style table, per widget.
- Frames are not laid out automatically. Flex layout runs on the children added with `Add`, and runs again on `Add`, `SetClasses`, state changes and `Relayout()`.
- Rounded corners are parsed but not drawn yet: WoW's flat backdrop texture has no rounded corners.
- Fonts come from WoW font objects. Text classes set size and colour only.
- Protected frames are not restyled in combat; the latest style is applied when combat ends.

## Covered today

Visibility and behaviour (`hidden`, `opacity-*`, `pointer-events-*`, `overflow-hidden`), see [`CLASSES.md`](CLASSES.md).

Absolute positioning (`absolute`, `top-*`/`inset-*`, `m-auto` centring, `z-*`), see [`CLASSES.md`](CLASSES.md).

Arbitrary values in `[..]` (px and rem lengths, hex and rgb colours, `font-[file]`), see [`CLASSES.md`](CLASSES.md).

Sizes and insets as a share of the parent (`w-full`, `w-1/2`, `w-[50%]`, `left-1/2`, `inset-full`), `translate-x-*`/`translate-y-*` and `min-w-*`/`max-w-*`/`min-h-*`/`max-h-*`, redrawn when the parent resizes, see [`CLASSES.md`](CLASSES.md).

Margin (`m-*`, negative, arbitrary and auto margins in flex), `space-x-*`/`space-y-*`, padding, width, height, size, background colour with opacity, border width and colour, border radius (parsed), text colour and size, flex direction, gap, justify, items, and the `hover:`, `disabled:` and `active:` variants. Exact class lists: [`CLASSES.md`](CLASSES.md).

## Planned (Tailwind features not covered yet)

Blazon ships no external assets: no fonts, no images, no textures. Everything is drawn with the client's own fonts and plain colour textures.


- `flex-1`/`grow`/`shrink`, `flex-wrap`.
- Stacked variants (`hover:disabled:`), `focus:`, `first:`/`last:`, `group-hover:`.
- Customising the theme (adding colours and spacing steps), like `tailwind.config.js`.
- Rendering `rounded-*`.

### Typography and accessibility

Which of these can work depends on what the WoW client exposes for text; the findings are collected in [the research notes](https://github.com/GauteR/blazon/blob/main/docs/research/text-api.md).

- Done: `text-left/center/right`, `align-top/middle/bottom`, `leading-*`, `truncate`, `whitespace-nowrap`, `line-clamp-N`, `text-shadow-*`, `uppercase`/`lowercase`/`capitalize`, and the "valid Tailwind, not supported on WoW" reporting.
- Not planned: a text outline class (Tailwind has no text-stroke utility).
- Planned with a workaround: `underline`/`line-through` (a line drawn with a plain colour texture, no image assets), `font-sans/serif/mono` (a theme map to fonts the client already provides).
- Expected not to be possible: `font-bold`/`italic` (WoW has no synthetic styles; they would need bold and italic font files, and Blazon does not bundle fonts), `tracking-*` (letter spacing), vertical writing modes, screen-reader support. These will be reported as "valid Tailwind, not supported on WoW" instead of "unknown class".
- Done: a contrast checker (WCAG ratio, warning in `Config.STRICT`).
- Planned accessibility helpers: a global font scale for all `text-*` sizes, a high-contrast palette switch (`contrast-more:`), `focus:` styles so state is never shown by colour alone.
