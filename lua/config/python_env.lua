local M = {}

function M.setup()
  local function sync(args)
    local buf = args.buf
    -- Run after venv-selector's buffer restoration and Pyright's on_attach.
    vim.schedule(function()
      if not vim.api.nvim_buf_is_valid(buf) or vim.api.nvim_get_current_buf() ~= buf then
        return
      end
      if vim.bo[buf].filetype ~= "python" then
        return
      end
      local selector = package.loaded["venv-selector"]
      local python = selector and selector.python()
      if not python or vim.fn.executable(python) ~= 1 then
        return
      end
      for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf, name = "pyright" })) do
        local settings = client.settings or client.config.settings or {}
        local current = settings.python and settings.python.pythonPath
        if client.initialized and current ~= python and vim.fn.exists(":LspPyrightSetPythonPath") == 2 then
          -- Cached activation can precede LSP attachment. Use the supported setter,
          -- rather than triggering concurrent venv-selector stop/start requests.
          vim.cmd.LspPyrightSetPythonPath({ args = { python } })
          break
        end
      end
    end)
  end

  local group = vim.api.nvim_create_augroup("PythonEnvironmentSync", { clear = true })
  vim.api.nvim_create_autocmd({ "LspAttach", "BufEnter" }, { group = group, callback = sync })
  sync({ buf = vim.api.nvim_get_current_buf() })
end

return M
