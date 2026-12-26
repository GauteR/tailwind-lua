---
title: Supported classes
nav_order: 3
---

# Supported classes

Names follow [Tailwind CSS](https://tailwindcss.com/docs). Unknown classes are collected in `result.unknown` and never raise errors. Spacing uses Tailwind's scale: 1 unit = 4px (`4` = 16px, `0.5` = 2px, `px` = 1px).

| Group | Classes |
| --- | --- |
| [Padding](https://tailwindcss.com/docs/padding) | `p-N`, `px-N`, `py-N`, `pt-N`, `pr-N`, `pb-N`, `pl-N` |
| [Margin](https://tailwindcss.com/docs/margin) | `m-N`, `mx-N`, `my-N`, `mt-N`, `mr-N`, `mb-N`, `ml-N`, negative (`-mt-2`), arbitrary (`m-[13px]`) and `auto` (`ml-auto`, `mx-auto`) |
| [Space between](https://tailwindcss.com/docs/space) | `space-x-N`, `space-y-N`, negative (`-space-x-2`) and arbitrary (`space-x-[6px]`) |
| [Width](https://tailwindcss.com/docs/width), [height](https://tailwindcss.com/docs/height), [size](https://tailwindcss.com/docs/size) | `w-N`, `h-N`, `size-N` |
| [Background colour](https://tailwindcss.com/docs/background-color) | `bg-<colour>`, `bg-<colour>/<opacity>` |
| [Border width](https://tailwindcss.com/docs/border-width), [colour](https://tailwindcss.com/docs/border-color) | `border` (1px), `border-0/2/4/8`, `border-<colour>` |
| [Border radius](https://tailwindcss.com/docs/border-radius) | `rounded`, `rounded-none/sm/md/lg/xl/2xl/full` |
| [Text colour](https://tailwindcss.com/docs/text-color), [font size](https://tailwindcss.com/docs/font-size) | `text-<colour>`, `text-xs/sm/base/lg/xl/2xl/3xl` |
| [Flexbox](https://tailwindcss.com/docs/flex-direction), [gap](https://tailwindcss.com/docs/gap), [justify](https://tailwindcss.com/docs/justify-content), [items](https://tailwindcss.com/docs/align-items) | `flex`, `flex-row`, `flex-col`, `gap-N`, `justify-start/center/end/between`, `items-start/center/end/stretch` |
| [Flex grow, shrink and basis](https://tailwindcss.com/docs/flex), [wrap](https://tailwindcss.com/docs/flex-wrap), [gap](https://tailwindcss.com/docs/gap) per axis | `flex-1`, `flex-auto`, `flex-initial`, `flex-none`, `grow`, `grow-N`, `shrink`, `shrink-N`, `flex-wrap`, `flex-nowrap`, `gap-x-N`, `gap-y-N` |
| [Hover, focus and other states](https://tailwindcss.com/docs/hover-focus-and-other-states) | `hover:`, `disabled:`, `active:` (one prefix per class) |

Colours: `white`, `black`, `transparent`, and the full Tailwind v3 default palette: `slate`, `gray`, `zinc`, `neutral`, `stone`, `red`, `orange`, `amber`, `yellow`, `lime`, `green`, `emerald`, `teal`, `cyan`, `sky`, `blue`, `indigo`, `violet`, `purple`, `fuchsia`, `pink`, `rose`, each in 50-950.

## Position and layers

Like Tailwind, positioning needs `absolute`; the region is then placed relative to its parent frame (or `UIParent` when it has none).

```lua
-- fills the parent
BZ.Box(parent, "absolute inset-0 bg-black/50")
-- 8px from the top left corner
BZ.Box(parent, "absolute top-2 left-2 w-16 h-16 bg-slate-800")
-- centred in the parent
BZ.Box(parent, "absolute inset-0 m-auto w-32 h-8 bg-slate-800")
-- stretches across the top, 26px down
BZ.Box(parent, "absolute inset-x-0 top-[26px] h-6 bg-slate-700")
```

- `top-N`, `right-N`, `bottom-N`, `left-N`, `inset-N`, `inset-x-N`, `inset-y-N`, with a negative form (`-top-2`) and arbitrary values (`top-[3px]`).
- An edge you leave out defaults to 0 on that axis. Two opposite edges stretch the element (and `w-*`/`h-*` are then not needed).
- Margins (`ml-2`, `-mt-1`, `m-2`) are added to the inset of the edge in use: `left-4 ml-2` sits 24px from the left, `inset-0 m-2` pulls a stretched element in 8px from every edge. A margin on an edge that is not used is ignored (`right-1 ml-2` keeps the right edge). Without any inset, the margin shifts the default top-left position.
- Centring follows CSS: `m-auto`, `mx-auto` or `my-auto` only centre when both opposite edges are set, usually `inset-0`. With different insets the centre shifts by half the difference. A fixed margin on one side replaces auto there (`m-auto ml-2` no longer centres horizontally).
- `relative` and `static` are accepted and do nothing: only `absolute` positions. Removing `absolute` later does not undo the anchors; use `SetClasses` with the new position instead.
- `absolute` children of a flex container are not part of its flow.
- `z-N` sets the frame level to the parent's level + 1 + N (`z-0` is the default stacking, `z-10` above its siblings at `z-0`). `-z-N` goes below, never under level 0. `z-auto` does nothing.
- `z-[background|low|medium|high|dialog|fullscreen|fullscreen_dialog|tooltip]` sets the frame strata. This is a WoW extension: Tailwind's z-index is only a number.
- Not supported yet: fractions and `full` (`left-1/2`, `inset-full`), `translate-*`.

## Visibility and behaviour

| Class | Effect |
| --- | --- |
| `hidden` | hides the frame or text (`Hide`); showing it again when the class goes away. `block` and `flex` count as showing, so `hidden hover:flex` works |
| `invisible` | opacity 0, keeps its place |
| `opacity-N` | `N` is 0-100 (`opacity-50`), or `opacity-[0.3]` |
| `pointer-events-none` / `pointer-events-auto` | turns mouse input off or on (`EnableMouse`) |
| `overflow-hidden` / `overflow-visible` | clips or does not clip children (`SetClipsChildren`) |

- Like the text classes, each of these returns to the client object's own value when the class goes away.
- `hidden` only hides and shows what it hid itself: a frame you hid with `Hide()` yourself is not shown by an unrelated repaint, and a `hidden` frame you `Show()` yourself is hidden again at the next repaint (the class wins).
- A `hidden` child of a flex container takes no space. Call `parent:Relayout()` after changing a child's classes.
- Methods the client lacks (for example `SetClipsChildren`) are skipped without an error.
- Dragging has no Tailwind utility, so there is no class for it. The `Window` preset is draggable; for your own frames use `RegisterForDrag` and `StartMoving`.

## Arbitrary values

Like Tailwind, a value in square brackets replaces a token: `w-[13px]`, `h-[2rem]`, `p-[6px]`, `px-[0.5rem]`, `gap-[6px]`, `size-[10px]`, `border-[3px]`, `rounded-[5px]`, `text-[18px]`, `leading-[1.4]` (a multiplier) or `leading-[20px]`, `line-clamp-[4]`.

- Lengths are `px` or `rem` (1rem = 16px). A bare `0` is allowed. Not supported: `em`, percentages, `calc()`, negative values.
- Colours work for every colour class (`bg-`, `border-`, `text-`, `text-shadow-`): `#rgb`, `#rgba`, `#rrggbb`, `#rrggbbaa`, `rgb(30,41,59)`, `rgba(255,0,0,0.5)` (commas, no spaces). `bg-[#1e293b]/50` sets the alpha. `text-[length:18px]` and `text-[color:#fff]` pick the type when needed, as in Tailwind.
- `font-[Fonts/ARIALN.TTF]` sets the font file, from a file the client already has (nothing is bundled). It must end in `.ttf` or `.otf`. Forward slashes are turned into backslashes. Unlike Tailwind, underscores are not turned into spaces, so `FRIZQT__.TTF` works. A path the client rejects leaves the font unchanged.
- An invalid arbitrary value is reported as an unknown class.

## Text

`BZ.Text(parent, classes, text)` takes the text classes plus `w-*`/`h-*`; alignment needs a width (and `align-*` a height) to have an effect. `text:SetClasses(classes)` restyles it. A class that goes away (for example a `hover:` colour) returns the text to the client font object's own value.

- `leading-*` is converted to WoW's extra line spacing (line height minus font size, never negative), so it is approximate.
- `truncate` and `whitespace-nowrap` turn word wrap off; `line-clamp-N` limits the number of lines. Whether the client draws an ellipsis is unverified.
- Case transforms cover ASCII and Latin-1 letters (Nordic, German, French, Spanish and similar) and never touch colour codes, textures or links. Other scripts are left unchanged. Text set through `SetText` on a `BZ.Text` or a `BZ.Button` is transformed; the original text is kept and returns when the class is removed.
- Valid Tailwind that WoW cannot do (`font-bold` and the other weights, `italic`, `tracking-*`, `font-mono`) is reported in `result.unsupported` with a reason (`BZ.Parser.UnsupportedReason(class)`), and in chat when `Config.STRICT` is on. `font-normal` and `not-italic` are accepted as no-ops.

Details on what the client supports: [the text API research notes](https://github.com/GauteR/blazon/blob/main/docs/research/text-api.md).

## What is rendered

`width`, `height`, `bg`, `border`/`border-<colour>` and `text-*` are applied to frames. `rounded` is parsed into the style table but not rendered yet (the flat WHITE8X8 backdrop has no rounded corners). `p-*` only has an effect inside a flex container (see below). Without `BackdropTemplate` only the background is drawn, not the border.

## Flex layout

A box with `flex` positions the children you give it with `box:Add(child)` (they must already be children of that box). Children are anchored `TOPLEFT` inside the box.

```lua
local row = BZ.Box(parent, "flex gap-2 p-2 justify-between items-center w-64")
row:Add(BZ.Button(row, "w-16 h-6 bg-slate-700", { text = "A" }))
row:Add(BZ.Button(row, "w-16 h-6 bg-slate-700", { text = "B" }))
```

- A box without `w-*`/`h-*` fits its content plus padding, and re-fits when the layout runs again.
- `justify-*` spaces children along the main axis: `start` (default), `center`, `end`, `between`. With overflow, `center` goes negative like CSS and `between` falls back to `gap`.
- `items-*` aligns on the cross axis: `start` (default), `center`, `end`, `stretch` (resizes the children to fill it).
- The layout runs again on `Add`, `SetClasses`, state changes (so `hover:gap-4` works) and `box:Relayout()`. Call `Relayout()` yourself after a child changes size or text.
- Margins (`m-*`, `mx-*`, `mt-*` and so on, also negative) count towards a child's outer size: they grow an auto-sized box, take part in `justify-*` and `items-*`, and a negative margin pulls a child back over its neighbour. Margins do not collapse.
- Auto margins (`ml-auto`, `mr-auto`, `mt-auto`, `mb-auto`, `mx-auto`, `my-auto`) take the free space and win over `justify-*` and `items-*`: `ml-auto` pushes a child to the end, `mx-auto` centres it. With no free space they are 0.
- `space-x-*` and `space-y-*` add space before every child except the first, as in Tailwind (a left or top margin on all but the first). They add to `gap` and to margins, apply on their own axis whatever the flex direction (`space-x` in a column offsets each child but the first to the right), and skip hidden and absolute children. `space-x-reverse` and `space-y-reverse` are not supported.
- Margins have no effect on a child of a box that is not `flex`.
- `flex-1` (grow 1, shrink 1, basis 0), `flex-auto` (1, 1, auto), `flex-initial` (0, 1, auto), `flex-none` (0, 0, auto), `grow`, `grow-N`, `shrink` and `shrink-N` go on the **children**. Free space is shared by grow factor after margins, `gap`, `space-*` and padding are taken out; overflow is taken from the children that shrink, in proportion to their size.
- Grow and shrink need an explicit size on the container (`w-*` for a row, `h-*` for a column). A box without one fits its content, so there is nothing to share. Free space used by a growing child leaves nothing for `justify-*` or auto margins.
- Unlike CSS, children do **not** shrink by default (`shrink` is 0): overflowing children keep their size unless they have `shrink`, `flex-1`, `flex-auto` or `flex-initial`.
- A child that has no size class on the main axis (text, or a box that fits its content) is never squeezed below its content size, like `min-width: auto` in CSS. A child with a `w-*` / `h-*` class can shrink below it.
- `flex-wrap` breaks the children into lines when the box has an explicit main size (`w-*` for a row, `h-*` for a column). Each line is laid out on its own (grow, shrink, `justify-*`, `items-*`), and the lines are stacked from the start of the cross axis. A box without an explicit size does not wrap: it fits its content on one line. A child counts with its basis (not less than its content size) when deciding where a line ends, and a child wider than the box gets a line of its own.
- `gap-x-*` is the space between items in a row (between columns in a column), `gap-y-*` the space between lines (between items in a column). Both fall back to `gap-*`, and `space-x/y` still add on top. In a box that does not wrap, only the gap on the main axis has an effect.
- Wrapped lines are not stretched to fill a fixed box height, and `space-x-*` / `space-y-*` are also added at the start of a new line (as with Tailwind's own `space-*` and `flex-wrap`); use `gap-*` for wrapping boxes.
- Not supported: `flex-wrap-reverse`, `content-*`, `basis-*`, percentage sizes, removing a child.

## Presets

- `BZ.Panel(parent, classes)`: a flat dark box (`bg-slate-900 border border-slate-600`); extra classes override the defaults.
- `BZ.Window({ name, title, width, height, classes })`: a hidden, movable window with a title bar, a close button and Escape-to-close (needs `name`). Put content in `window.content` (everything below the title bar). `window:SetWindowTitle(text)` changes the title. `classes` replaces the default panel look.

## State variants

`hover:` applies while the mouse is over the widget, `active:` while it is pressed or locked with `LockHighlight()`, `disabled:` after `Disable()`. Priority: `disabled:` over `active:` over `hover:`; a variant only overrides the fields it sets.

Not supported yet: arbitrary values (`w-[13px]`), percentage or `full` sizes, stacked variants, responsive prefixes.

## Contrast check

With `Config.STRICT = true`, widgets whose resolved style has an opaque `text-*` colour and an opaque `bg-*` colour are checked against WCAG AA (4.5:1; 3:1 for text of 24px and up). A failing pair is reported once in chat with its ratio and class string. Hover/active/disabled states are checked when they are reached. Translucent colours give no verdict.
