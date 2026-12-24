# Shell design: "Downloads, centered" (option E)

Source of truth: the mockup board *Downloads, centered*. The *Bar options* board
is not part of this decision. Values below were read from the mockup's markup.

## Idea

One dark, slightly translucent glass **bar** floats at the top. Anything bigger
than a glance **grows out of the bar** as one continuous outline: the bar edge
flows into the stage through concave fillets, so bar and stage read as a single
object. The accent is a coral LED. Progress, history and groups are all drawn
with one motif: **fine vertical ticks, like a ruler**.

## Surfaces (two kinds, nothing else)

| Kind | Where | Shape | Used for |
|---|---|---|---|
| **Neck stage** | centered under the bar | merges into the bar with 28px fillets, 20px bottom corners, 560 wide | downloads, launcher, clipboard, music, updater, screenshot, wallpaper, power |
| **Drop tab** | under the bar item that opened it | small, 14px bottom corners, square top, no fillets | volume, network, bluetooth, battery, calendar, tray |

Two separate pieces, still to decide: notifications (proposed: drop tabs from
the right end of the bar) and the lock screen (a separate session-lock window).

## Tokens

Colours are not fixed: every role is derived from the wallpaper palette (matugen's
`~/.cache/matugen/MatugenColors.qml`) by `core/Matugen.qml`, the same roles the old `Colors.qml` used
(accent = Material's primary; the hue ramp color1..6 = red, green, yellow, blue, magenta, cyan). The values below
are what the mockup showed with its sample wallpaper.

| Token | Value |
|---|---|
| Bar | 44px high, 10px side inset, 8px top inset, radius 16 |
| Surface | rgba(16,18,20,.92) with 22px blur, saturate 150% |
| Outline | 1px rgba(255,255,255,.11); 1px top highlight (fades at both ends) on the bar |
| Fill (idle chip) | rgba(255,255,255,.05) |
| Text / dim | #e6e8ee / #a39a9d |
| Accent / accent fill | #ff5c63 / rgba(255,92,99,.14) |
| OK | #b3c05a |
| Type | Inter 400/500/600; body 13px; title 15px/600; captions 10px/500, uppercase, tracking .14em |
| Numbers | tabular figures |

## Components

- **Chip button**: 24px circle, 1px outline, fill, 20px icon with 1.3 stroke.
  *Active*: accent outline, accent fill, accent icon, and a 12x2 accent underline
  8px below the bar's centre line.
- **Clock pill**: 126x24, radius 12; time 600/12px and date as a caption.
- **Ruler strip**: 10px tall row of 1.5px ticks every 6px (3-6px high) above a
  group of chips, 55% accent for the active span and 30% light for the rest,
  with a 2x7 accent marker. Groups: clock, workspaces, media, tray, status.
- **Segmented meter**: 10px tall, 2px lines every 8px; fill is the same pattern
  in accent. Used for the selected transfer and volume.
- **Thin meter**: 2px line, accent when running, #a39a9d when paused.
- **Row**: 28px circular icon, name 500, right-aligned meta (12px, dim).
  *Selected*: accent outline and accent fill at .09. *Done*: OK green text and icon.
- **Search pill**: 30px high, radius 15, rgba(0,0,0,.28) fill.
- **Timeline**: 512x18 ticks every 8px forming a speed history; accent for the
  past, light .2 for the future, 18px marker for now.

## Motion

- Stage grows with a small (about 2.6%) overshoot and settles; closes faster.
- Ticks pop in left to right (scaleY 0 -> 1.4 -> .94 -> 1) with a warm colour
  sweep before settling to accent or light. Rows slide in staggered by .08s.
- Reduced motion: `QS_REDUCE_MOTION=1` in the shell's environment gives instant states. New durations are
  `Tokens` values or go through `Tokens.ms()`; an endless loop also checks `!Tokens.reduceMotion`.

## Mapping to the code

1. One window per screen holds the bar and the open surface (`NeckShape`).
2. A **Surface** is a component that declares a width, a height and its
   content; the host animates and clips it. Replaces the 18 separate windows.
3. `Tokens` is the only place these values exist.
4. Clicks pass through everywhere except the bar, the open surface and the fillets.

## Interaction rules

One rule for the whole shell. Nothing is an exception.

**Bar chips**

- Left click opens the chip's panel (and closes it again).
- Right click is the chip's quick action: volume mutes, Wi-Fi turns the radio on or off,
  Bluetooth turns the adapter on or off, the bell toggles do-not-disturb, the media chip
  plays or pauses.
- Middle click is a second panel where a chip has one (Wi-Fi: Downloads; the battery opens Quick settings on left or middle click).
- Scroll adjusts a value where the chip has one (volume, music).
- A chip with no panel or no quick action simply has no such click.

**Panel keys** (`core/Nav.qml` reads them; panels never test arrow keys themselves)

| Key | Meaning |
|---|---|
| Up / Down, K / J | move through a list |
| Left / Right, H / L | change a value (volume), or move across a grid |
| Tab / Shift+Tab | next / previous (down / up a list, right / left a grid) |
| Return or keypad Enter | accept |
| ? | show or hide the shortcut sheet |
| Esc | close (a search field clears first) |

- Ctrl, Alt and Meta chords are never navigation. There is no Ctrl+N / Ctrl+P.
- While the shortcut sheet is up, no key but `?` and Esc does anything.
- A panel with a search field (launcher, wallpaper, downloads) passes `typing = true`:
  letters are text there, so it navigates with the arrows, Tab and Enter only.
  The launcher also reads `?` as "show or hide the sheet" while its field is empty (a lone `?` is
  no search), and as text once there is something typed.
- Panel-specific letters (S scan, D disconnect, P power, M mute, C clear ...) are checked
  after the shared keys and only without a modifier.
