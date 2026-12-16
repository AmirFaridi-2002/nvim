-- Run with the synced live config: nvim --headless -i NONE '+luafile tests/theme.lua'
local function test()
  assert(vim.g.colors_name == "omh", "Expected OMH colorscheme, got " .. tostring(vim.g.colors_name))
  assert(vim.o.background == "dark" and vim.o.termguicolors, "Expected dark truecolor rendering")
  local function color(group, key)
    local value = vim.api.nvim_get_hl(0, { name = group, link = false })[key]
    return value and string.format("#%06X", value)
  end
  local function expect(group, key, value)
    assert(
      color(group, key) == value,
      group .. "." .. key .. " expected " .. value .. ", got " .. tostring(color(group, key))
    )
  end
  local function verify()
    expect("Normal", "bg", "#072E2C")
    expect("Normal", "fg", "#E4FAFF")
    expect("NormalFloat", "bg", "#0A2229")
    expect("FloatBorder", "fg", "#42817D")
    expect("Keyword", "fg", "#FF7AB6")
    expect("Statement", "fg", "#FF7AB6")
    expect("String", "fg", "#C3E88D")
    expect("Number", "fg", "#F78C6C")
    expect("Comment", "fg", "#94A3B0")
    expect("Function", "fg", "#7FDBFF")
    expect("DiagnosticError", "fg", "#EE6462")
    expect("DiagnosticWarn", "fg", "#FFA726")
    expect("DiagnosticInfo", "fg", "#58A6FF")
    expect("Visual", "bg", "#155E6B")
    expect("StatusLine", "bg", "#093F3B")
    expect("DiffAdd", "bg", "#204E3E")
    expect("DiffDelete", "bg", "#5D3236")
    assert(vim.g.terminal_color_6:upper() == "#00CED1", "Terminal cyan must match OMH")
  end
  verify()
  print("PASS: OMH Aurora surface, syntax, diagnostics, panels, diffs, and terminal palette")

  local function luminance(hex)
    local channels = {}
    for value in hex:gmatch("%x%x") do
      local c = tonumber(value, 16) / 255
      channels[#channels + 1] = c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
    end
    return 0.2126 * channels[1] + 0.7152 * channels[2] + 0.0722 * channels[3]
  end
  local background = luminance(color("Normal", "bg"))
  for _, group in ipairs({
    "Normal",
    "Keyword",
    "String",
    "Number",
    "Comment",
    "DiagnosticError",
    "DiagnosticWarn",
    "DiagnosticInfo",
  }) do
    local foreground = luminance(color(group, "fg"))
    local ratio = (math.max(foreground, background) + 0.05) / (math.min(foreground, background) + 0.05)
    assert(ratio >= 4.5, ("%s contrast %.2f:1 is below 4.5:1"):format(group, ratio))
  end
  print("PASS: body, syntax, and diagnostic contrast meets 4.5:1 on the editor surface")
  vim.cmd.colorscheme("tokyonight-moon")
  expect("Normal", "bg", "#222436")
  vim.cmd.colorscheme("omh")
  verify()
  print("PASS: original TokyoNight remains available; :colorscheme omh reapplies the OMH palette")
end

local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(tostring(err) .. "\n")
  vim.cmd("cquit 1")
else
  vim.cmd("qa!")
end
