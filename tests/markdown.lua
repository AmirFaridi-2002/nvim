-- nvim -n --headless -i NONE '+luafile tests/markdown.lua'
local function test()
  vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
  local plugins = require("lazy.core.config").plugins
  assert(plugins["render-markdown.nvim"], "Inline Markdown renderer is not configured")
  local file = vim.fn.tempname() .. ".md"
  local source = {
    "# Markdown preview",
    "",
    "- One item",
    "- [ ] A task",
    "",
    "```python",
    "print('hello')",
    "```",
    "",
    "| Name | Value |",
    "| ---- | ----- |",
    "| Demo | Ready |",
    "",
    "Cursor here.",
  }
  vim.fn.writefile(source, file)
  vim.cmd.edit(file)
  vim.api.nvim_win_set_cursor(0, { #source, 0 })
  local buf = vim.api.nvim_get_current_buf()
  local renderer = require("render-markdown")
  local function marks()
    local ns = vim.api.nvim_get_namespaces()["render-markdown.nvim"]
    return ns and vim.api.nvim_buf_get_extmarks(buf, ns, 0, -1, { details = true }) or {}
  end
  assert(
    vim.wait(10000, function()
      return #marks() > 0
    end, 50),
    "The real Markdown buffer did not receive rendering decorations"
  )
  local rendered = vim.inspect(marks())
  for _, group in ipairs({ "RenderMarkdownH1", "RenderMarkdownCode", "RenderMarkdownTable" }) do
    assert(rendered:find(group, 1, true), "Missing rendered component: " .. group)
  end
  assert(vim.deep_equal(vim.api.nvim_buf_get_lines(buf, 0, -1, false), source), "Rendering changed the Markdown source")
  assert(vim.fn.maparg(" um", "n") ~= "", "Inline rendering toggle is missing")
  vim.api.nvim_feedkeys(" um", "xt", false)
  assert(not renderer.get(), "Space u m did not disable rendering")
  assert(
    vim.wait(5000, function()
      return #marks() == 0
    end, 50),
    "Rendering decorations were not cleared"
  )
  vim.api.nvim_feedkeys(" um", "xt", false)
  assert(renderer.get(), "Space u m did not re-enable rendering")
  assert(
    vim.wait(5000, function()
      return #marks() > 0
    end, 50),
    "Rendering decorations were not restored"
  )
  print("PASS: real headings, code and tables render; toggle works without changing source")
end
local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(tostring(err) .. "\n")
end
vim.cmd(ok and "qa!" or "cquit 1")
