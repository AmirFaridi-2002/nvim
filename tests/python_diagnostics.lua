-- nvim -n --headless -i NONE '+luafile tests/python_diagnostics.lua'
local function test()
  local root = (vim.env.TMPDIR or vim.fn.stdpath("cache")) .. "/nvim-python-diagnostics-" .. vim.fn.getpid()
  vim.fn.mkdir(root, "p")
  vim.fn.writefile({ "[project]", 'name = "nvim-diagnostics-probe"', 'version = "0.0.0"' }, root .. "/pyproject.toml")
  local lines = {
    "class DynamicFrame:",
    "    pass",
    "",
    'setattr(DynamicFrame, "between", lambda self, lower, upper: True)',
    "frame = DynamicFrame()",
    "frame.between(1, 2)",
  }
  local file = root .. "/case.py"
  vim.fn.writefile(lines, file)
  -- The dynamic attribute really works at runtime; it is not an invented API response.
  local result = vim.fn.system({ "/usr/bin/python3", file })
  assert(vim.v.shell_error == 0, "Dynamic attribute fixture failed: " .. result)
  vim.cmd.cd(root)
  vim.cmd.edit(file)
  local buf = vim.api.nvim_get_current_buf()
  assert(
    vim.wait(30000, function()
      return #vim.lsp.get_clients({ bufnr = buf, name = "pyright" }) == 1
        and #vim.lsp.get_clients({ bufnr = buf, name = "ruff" }) == 1
    end, 100),
    "Python language servers did not attach"
  )
  vim.api.nvim_buf_set_lines(buf, -1, -1, false, { 'count: int = "wrong"', "result = missing_name" })
  local codes = {}
  assert(
    vim.wait(30000, function()
      codes = {}
      for _, diagnostic in ipairs(vim.diagnostic.get(buf)) do
        codes[tostring(diagnostic.code)] = true
      end
      return codes.reportAssignmentType and codes.F821
    end, 100),
    "Useful type/undefined-name diagnostics disappeared: " .. vim.inspect(codes)
  )
  assert(not codes.reportAttributeAccessIssue, "Noisy dynamic-attribute diagnostic is still enabled")
  assert(codes.reportUndefinedVariable, "Pyright undefined-name checks must remain enabled")
  print("PASS: dynamic attribute noise suppressed; Pyright type/name errors and Ruff F821 retained")
end

local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(tostring(err) .. "\n")
  vim.cmd("cquit 1")
else
  vim.cmd("qa!")
end
