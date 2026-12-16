-- Snapshot of OMH's Sky skin + saved Aurora launch look (dark wallpaper).
-- Source: installed omh/skins/omh.yaml and omh/tui/theme.py; see DESIGN.md.
local p = {
  bg = "#072E2C",
  panel = "#0A2229",
  text = "#E4FAFF",
  accent = "#50D7C3",
  heading = "#7FDBFF",
  label = "#9FE8FF",
  brand = "#00CED1",
  border = "#42817D",
  muted = "#9198A1",
  hint = "#8A919B",
  selection = "#155E6B",
  status = "#093F3B",
  status_text = "#CFF3F8",
  string = "#C3E88D",
  number = "#F78C6C",
  keyword = "#FF7AB6",
  comment = "#94A3B0",
  violet = "#B696F7",
  ok = "#4CAF50",
  warn = "#FFA726",
  error = "#EE6462",
  info = "#58A6FF",
  added = "#204E3E",
  added_text = "#6FE0B8",
  removed = "#5D3236",
  removed_text = "#FF8A96",
}

return {
  style = "moon",
  transparent = false,
  terminal_colors = true,
  cache = false,
  styles = {
    comments = { italic = true },
    keywords = { bold = true },
    sidebars = "dark",
    floats = "dark",
  },
  on_colors = function(c)
    local colors = {
      bg = p.bg,
      bg_dark = p.panel,
      bg_dark1 = p.panel,
      bg_highlight = p.status,
      bg_popup = p.panel,
      bg_statusline = p.status,
      bg_sidebar = p.panel,
      bg_float = p.panel,
      bg_visual = p.selection,
      bg_search = p.selection,
      fg = p.text,
      fg_dark = p.muted,
      fg_gutter = p.muted,
      fg_sidebar = p.status_text,
      fg_float = p.text,
      comment = p.comment,
      dark3 = p.border,
      dark5 = p.hint,
      black = p.panel,
      terminal_black = p.muted,
      border = p.border,
      border_highlight = p.accent,
      blue = p.accent,
      blue0 = p.selection,
      blue1 = p.heading,
      blue2 = p.info,
      blue5 = p.brand,
      blue6 = p.label,
      blue7 = p.border,
      cyan = p.brand,
      green = p.string,
      green1 = p.ok,
      green2 = p.added_text,
      magenta = p.keyword,
      magenta2 = p.keyword,
      orange = p.number,
      purple = p.violet,
      red = p.removed_text,
      red1 = p.error,
      teal = p.accent,
      yellow = p.warn,
      error = p.error,
      warning = p.warn,
      info = p.info,
      hint = p.heading,
      todo = p.accent,
      diff = { add = p.added, delete = p.removed, change = p.status, text = p.selection },
      git = { add = p.added_text, change = p.accent, delete = p.removed_text, ignore = p.muted },
      rainbow = { p.accent, p.heading, p.string, p.violet, p.warn, p.keyword, p.number },
      terminal = {
        black = p.panel,
        black_bright = p.muted,
        red = p.error,
        red_bright = p.removed_text,
        green = p.ok,
        green_bright = p.added_text,
        yellow = p.warn,
        yellow_bright = p.number,
        blue = p.info,
        blue_bright = p.heading,
        magenta = p.keyword,
        magenta_bright = p.violet,
        cyan = p.brand,
        cyan_bright = p.accent,
        white = p.status_text,
        white_bright = p.text,
      },
    }
    for key, value in pairs(colors) do
      c[key] = value
    end
  end,
  on_highlights = function(h)
    h.Keyword = { fg = p.keyword, bold = true }
    h.Statement = { fg = p.keyword, bold = true }
    h.Number = { fg = p.number }
    h.Float = { fg = p.number }
    h.Boolean = { fg = p.keyword }
    h.Function = { fg = p.heading }
    h.Identifier = { fg = p.text }
    h.FloatBorder = { fg = p.border, bg = p.panel }
    h.CursorLineNr = { fg = p.accent, bold = true }
    h.PmenuSel = { fg = p.text, bg = p.selection, bold = true }
    h.StatusLine = { fg = p.status_text, bg = p.status }
    h["@keyword"] = { fg = p.keyword, bold = true }
    h["@function"] = { fg = p.heading }
    h["@number"] = { fg = p.number }
    h["@boolean"] = { fg = p.keyword }
  end,
}
