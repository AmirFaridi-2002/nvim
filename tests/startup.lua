-- nvim -n --headless -i NONE '+luafile tests/startup.lua'
local function test()
  vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
  local plugins = require("lazy.core.config").plugins
  assert(not plugins.Coqtail and not plugins["coq-lsp.nvim"], "Unused Coq integrations are still enabled")
  assert(not vim.g.loaded_coqtail, "Removed Coq setup still ran")
  local parsers = LazyVim.opts("nvim-treesitter").ensure_installed
  assert(not vim.tbl_contains(parsers, "coq"), "Unsupported Coq parser is still requested")
  assert(vim.tbl_contains(parsers, "nasm"), "Assembly syntax support was lost")
  for _, name in ipairs({
    "lean.nvim",
    "diffview.nvim",
    "render-markdown.nvim",
    "markdown-preview.nvim",
    "gitsigns.nvim",
    "neotest-python",
    "venv-selector.nvim",
    "nvim-dap-python",
  }) do
    assert(plugins[name], "Active workflow was removed: " .. name)
  end
  local lsp = LazyVim.opts("nvim-lspconfig").servers
  for _, name in ipairs({ "pyright", "ruff", "clangd", "gopls", "asm_lsp" }) do
    assert(lsp[name] and lsp[name].enabled ~= false, "Language server was lost: " .. name)
  end
  for _, name in ipairs({ "hermes", "codex", "agy" }) do
    local integration = require("config." .. name)
    assert(type(integration.toggle) == "function" and type(integration.send_selection) == "function")
  end
  assert(package.loaded["lazyvim.config.options"], "LazyVim default options did not load")
  assert(package.loaded["lazyvim.config.autocmds"], "LazyVim default autocmds did not load")
  assert(vim.g.colors_name == "omh", "Default theme changed")
  assert(vim.o.clipboard == "unnamedplus", "Clipboard integration changed")
  assert(vim.v.errmsg == "", vim.v.errmsg)
  io.stdout:write(
    "PASS: clean startup, no Coq/parser request; active language, theme, Git, Markdown and agent configurations preserved\n"
  )
end
local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(tostring(err) .. "\n")
end
vim.cmd(ok and "qa!" or "cquit 1")
