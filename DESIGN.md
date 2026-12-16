---
name: OMH Aurora Neovim
colors:
  primary: "#50D7C3"
  on-primary: "#072E2C"
  surface: "#072E2C"
  on-surface: "#E4FAFF"
  panel: "#0A2229"
  on-panel: "#E4FAFF"
  status: "#093F3B"
  on-status: "#CFF3F8"
  selection: "#155E6B"
  on-selection: "#E4FAFF"
  heading: "#7FDBFF"
  label: "#9FE8FF"
  brand: "#00CED1"
  border: "#42817D"
  muted: "#9198A1"
  hint: "#8A919B"
  string: "#C3E88D"
  number: "#F78C6C"
  keyword: "#FF7AB6"
  comment: "#94A3B0"
  violet: "#B696F7"
  success: "#4CAF50"
  warning: "#FFA726"
  error: "#EE6462"
  info: "#58A6FF"
  added: "#204E3E"
  on-added: "#6FE0B8"
  removed: "#5D3236"
  on-removed: "#FF8A96"
omitted:
  typography: Terminal font and cell metrics remain user-owned.
  spacing: Existing LazyVim layouts and spacing are unchanged.
  rounded: Existing Neovim window borders are unchanged.
  components: Existing editor/plugin components are themed rather than replaced.
---

## Overview

Match the user's existing OMH appearance, without changing OMH itself.
Direction: **modern product**, dark, restrained, readable. The active OMH skin
is `sky`; the saved launch look is `aurora`, with wallpaper enabled.

## Signature Element

Aurora's deep teal editor surface and mint focus accents carry through editor,
menus, statusline, and terminal ANSI colors. Sky's distinct syntax hues remain.

## Colors

Tokens above are the source of truth. They come from installed OMH's
`skins/omh.yaml` and `tui/theme.py`, evaluated through `build_theme` and
`with_launch_look(..., scene=True)` for Aurora's dark ground. The violet is
Aurora's launch-card brand. The panel and selection are Sky's menu/selection
colors. Syntax and diagnostic text target at least 4.5:1 against the editor
surface; secondary borders target 3:1. Colors occupy existing components,
not extra decoration. The palette is a portable snapshot, not a runtime Python
or OMH dependency and not automatic tracking of future `/theme` changes.

## Typography

Keep the user's terminal font, size, ligatures, and cell widths. Comments remain
italic; keywords are bold so their role does not depend on hue alone.

## Layout

Preserve LazyVim's editor, statusline, popup, and split layouts. Editor buffers
own scrolling. A smaller terminal gets the existing Neovim layout behavior;
this theme adds no chrome or minimum width.

## Elevation & Depth

Flat surfaces only. Panels use the darker panel token and existing borders.
No shadows, translucent surfaces, gradients, or new containers.

## Shapes

Keep existing border families and corner styles; color only.

## Components

Use the installed TokyoNight highlight engine for existing LazyVim plugins,
Tree-sitter/LSP semantics, terminal colors, and lualine's automatic theme.
Normal text uses surface/on-surface; menus use panel/on-panel; selection uses
selection/on-selection; status uses status/on-status. Diagnostics retain distinct
success, warning, error, and info hues. Diff add/remove use tinted bands.

## Motion & Interaction

No animation. Existing shortcuts, focus movement, and agent draft-only transport
stay unchanged. OMH's own living wallpaper is not copied into Neovim.

## Do's and Don'ts

Do keep editor and terminal backgrounds coherent. Do keep distinct syntax roles.
Do not change terminal application settings, OMH theme files, agent permissions,
fonts, plugin versions, or editor layout as part of this theme.

## Accessibility Constraints & Accepted Debt

Truecolor is the supported fidelity target; exact matching on 256-color terminals
is outside scope. Exact RGB matching requires a truecolor-capable terminal. Tiny muted
borders are not body text. The inherited terminal font's glyph coverage remains
user-owned. Contract lint is not claimed; actual highlights and contrast are
checked by `tests/theme.lua` and renders at 80x24 and 120x40.

## Research Log

Reference: `omh theme --json status`, `~/.omh/tui/theme.json`, installed
`omh/skins/omh.yaml`, and OMH's theme renderer. The latter is necessary because
the Sky skin alone omits the wallpaper ground and Aurora changes chrome colors.
Local `omh design data --kind palette --context dev-tool` was inspected; its
suggested palettes were rejected in favor of the user's existing appearance.
