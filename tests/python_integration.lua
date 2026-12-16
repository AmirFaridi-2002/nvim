-- Requires NVIM_PYTHON_TEST_ROOT pointing to the documented scratch fixture.
local function report(message)
  -- Noice can consume Neovim messages after VeryLazy; preserve CLI test output.
  io.stdout:write(message .. "\n")
  io.stdout:flush()
end

local function test()
  local root = assert(vim.env.NVIM_PYTHON_TEST_ROOT, "Set NVIM_PYTHON_TEST_ROOT to the Python smoke project")
  local python = root .. "/.venv/bin/python"
  assert(vim.fn.executable(python) == 1, "Fixture virtualenv is missing")
  vim.cmd.cd(root)
  vim.cmd.edit(root .. "/app.py")
  local buf = vim.api.nvim_get_current_buf()
  local function clients_ready()
    for _, name in ipairs({ "pyright", "ruff" }) do
      local clients = vim.lsp.get_clients({ bufnr = buf, name = name })
      if #clients ~= 1 or not clients[1].initialized then
        return false
      end
    end
    return true
  end
  assert(vim.wait(40000, clients_ready, 100), "Pyright and Ruff did not attach exactly once")
  local selector = require("venv-selector")
  selector.activate_from_path(python, "venv")
  assert(
    vim.wait(40000, function()
      if not clients_ready() then
        return false
      end
      local client = vim.lsp.get_clients({ bufnr = buf, name = "pyright" })[1]
      return selector.python() == python and client.config.settings.python.pythonPath == python
    end, 100),
    "Selected virtualenv was not applied to Pyright"
  )
  assert(vim.env.VIRTUAL_ENV == root .. "/.venv", "Selected virtualenv was not exported")
  assert(require("dap-python").resolve_python() == python, "Debugger does not use selected virtualenv")
  assert(
    LazyVim.opts("neotest").adapters["neotest-python"].python(root) == python,
    "Tests do not use selected virtualenv"
  )
  report("PASS: selected virtualenv is shared by Pyright, pytest, and debugger")

  local pyright = vim.lsp.get_clients({ bufnr = buf, name = "pyright" })[1]
  local ruff = vim.lsp.get_clients({ bufnr = buf, name = "ruff" })[1]
  assert(not ruff.server_capabilities.hoverProvider, "Duplicate Ruff hover provider")
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "import os", "count: int = 'wrong'", "result = missing_name" })
  assert(
    vim.wait(30000, function()
      local sources = {}
      for _, diagnostic in ipairs(vim.diagnostic.get(buf)) do
        sources[(diagnostic.source or ""):lower()] = true
      end
      return sources.pyright and sources.ruff
    end, 100),
    "Expected both type and lint diagnostics"
  )
  report("PASS: Pyright type diagnostics and Ruff lint diagnostics are active")

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "import pathlib", "pathlib.Pa" })
  vim.wait(500, function()
    return false
  end, 100)
  local response, err = pyright:request_sync("textDocument/completion", {
    textDocument = { uri = vim.uri_from_bufnr(buf) },
    position = { line = 1, character = 10 },
    context = { triggerKind = 1 },
  }, 20000, buf)
  assert(response and not response.err, vim.inspect(response or err))
  local found = false
  for _, item in ipairs(response.result.items or response.result) do
    if item.label == "Path" then
      found = true
    end
  end
  assert(found, "Python completion did not include pathlib.Path")
  report("PASS: Python LSP completion resolves pathlib.Path")

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "import sys", "import os", "", "result= { 'b':2,'a':1 }" })
  require("conform").format({ bufnr = buf, async = false, timeout_ms = 15000, lsp_format = "never" })
  local formatted = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
  assert(formatted:find("import os\nimport sys", 1, true), "Imports were not sorted")
  assert(formatted:find('result = {"b": 2, "a": 1}', 1, true), "Ruff formatting was not applied: " .. formatted)
  report("PASS: Conform runs Ruff import sorting and formatting")

  vim.cmd("edit! " .. vim.fn.fnameescape(root .. "/format_target.py"))
  vim.api.nvim_buf_set_lines(0, 0, -1, false, { "import sys", "import os", "", "value= {'answer':42}" })
  vim.cmd.write()
  local saved = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
  assert(saved:find("import os\nimport sys", 1, true), "Imports were not sorted on save")
  assert(saved:find('value = {"answer": 42}', 1, true), "Format-on-save did not run")
  report("PASS: saving a Python buffer sorts imports and formats it")

  vim.cmd("edit! " .. vim.fn.fnameescape(root .. "/test_app.py"))
  local neotest = require("neotest")
  neotest.run.run(root .. "/test_app.py")
  local counts
  assert(
    vim.wait(60000, function()
      for _, adapter in ipairs(neotest.state.adapter_ids()) do
        if adapter:find("neotest-python", 1, true) then
          counts = neotest.state.status_counts(adapter)
          if counts and counts.passed == 2 and counts.failed == 0 then
            return true
          end
        end
      end
      return false
    end, 100),
    "Neotest pytest run did not pass: " .. vim.inspect(counts)
  )
  report(("PASS: Neotest executed pytest: %d passed, %d failed"):format(counts.passed, counts.failed))

  vim.cmd("edit! " .. vim.fn.fnameescape(root .. "/debug_target.py"))
  local dap = require("dap")
  vim.api.nvim_win_set_cursor(0, { 2, 0 })
  dap.set_breakpoint()
  local config = vim.deepcopy(dap.configurations.python[1])
  config.program = root .. "/debug_target.py"
  config.cwd = root
  config.console = "internalConsole"
  dap.run(config)
  assert(
    vim.wait(30000, function()
      local session = dap.session()
      return session and session.stopped_thread_id and session.current_frame
    end, 100),
    "Debugpy did not stop at the breakpoint"
  )
  local session = dap.session()
  local frame = session.current_frame.id
  local function evaluate(expression)
    local done, result, failure = false, nil, nil
    session:request("evaluate", { expression = expression, frameId = frame, context = "repl" }, function(e, r)
      failure, result, done = e, r, true
    end)
    assert(vim.wait(10000, function()
      return done
    end, 100) and not failure, vim.inspect(failure))
    return result.result
  end
  assert(evaluate("value") == "41", "Debugger did not expose the expected local value")
  assert(evaluate("__import__('sys').executable"):find(python, 1, true), "Debuggee uses the wrong Python")
  dap.continue()
  assert(
    vim.wait(20000, function()
      return dap.session() == nil
    end, 100),
    "Debug session did not finish"
  )
  report("PASS: debugpy hit a breakpoint, evaluated a local and the selected interpreter, then completed")
end

local function run()
  local ok, err = xpcall(test, debug.traceback)
  if not ok then
    local dap = package.loaded.dap
    if dap and dap.session() then
      dap.terminate()
    end
    io.stderr:write(tostring(err) .. "\n")
    vim.cmd("cquit 1")
  else
    vim.cmd("qa!")
  end
end

-- Headless Neovim has no UIEnter, so lazy.nvim never emits VeryLazy itself.
-- Initialize the real deferred handlers before testing their save hooks.
if vim.g.did_very_lazy then
  run()
elseif #vim.api.nvim_list_uis() == 0 then
  vim.g.did_very_lazy = true
  vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy", modeline = false })
  vim.schedule(run)
else
  vim.api.nvim_create_autocmd("User", {
    pattern = "VeryLazy",
    once = true,
    callback = function()
      vim.schedule(run)
    end,
  })
end
