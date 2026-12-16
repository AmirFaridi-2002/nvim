-- Run with the synced config: nvim -n --headless -i NONE '+luafile tests/python.lua'
local function test()
  assert(LazyVim.has("neotest"), "Python test runner is not enabled")
  assert(LazyVim.has("venv-selector.nvim"), "Python environment picker is not enabled")
  assert(LazyVim.has("nvim-dap-ui"), "Debugger UI is not enabled")
  local lsp = LazyVim.opts("nvim-lspconfig")
  assert(
    lsp.servers.pyright.enabled ~= false and lsp.servers.ruff.enabled ~= false,
    "Pyright and Ruff must both be enabled"
  )
  assert(
    lsp.servers.pyright.settings.python.analysis.diagnosticMode == "openFilesOnly",
    "Python diagnostics should focus on open files instead of the whole workspace"
  )
  local conform = LazyVim.opts("conform.nvim")
  assert(
    vim.deep_equal(conform.formatters_by_ft.python, { "ruff_organize_imports", "ruff_format" }),
    "Python formatting must use Ruff only"
  )
  local lint = LazyVim.opts("nvim-lint")
  assert(not lint.linters_by_ft.python, "Ruff LSP must not be duplicated by nvim-lint")
  print("PASS: Python environment picker, Pyright/Ruff, test runner, formatting, and debugger UI configured")
end
local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(tostring(err) .. "\n")
  vim.cmd("cquit 1")
else
  vim.cmd("qa!")
end
