-- Shared lifecycle and draft-context transport for interactive agent CLIs.
return function(config)
  local M = {}

  local function terminal()
    if vim.fn.executable(config.command[1]) ~= 1 then
      vim.notify(config.command[1] .. " is not on Neovim's PATH", vim.log.levels.ERROR)
      return
    end
    local root = vim.b.agent_root or vim.b[config.root_key] or LazyVim.root()
    local opts = {
      cwd = root,
      count = 1,
      -- Do not inherit the identity of an agent that launched Neovim.
      env = { HERMES_SESSION_ID = "" },
      win = { position = "right", width = 0.45 },
    }
    local term = Snacks.terminal.get(config.command, vim.tbl_extend("force", opts, { create = false }))
    if term then
      local job = vim.b[term.buf].terminal_job_id
      if not job or vim.fn.jobwait({ job }, 0)[1] ~= -1 then
        term:close()
        term = nil
      end
    end
    if not term then
      term = Snacks.terminal.get(config.command, opts)
      vim.b[term.buf].agent_root = root
      vim.b[term.buf][config.root_key] = root
      return term, true
    end
    return term, false
  end

  function M.toggle()
    local term, created = terminal()
    if term then
      if not created and term:win_valid() then
        term:hide()
      else
        term:show():focus()
        vim.cmd.startinsert()
      end
    end
    return term
  end

  local function send(text)
    local term = terminal()
    if not term then
      return
    end
    term:show():focus()
    vim.cmd.startinsert()
    -- Strip terminal control characters, including embedded bracketed-paste escapes.
    text = text:gsub("\r\n", "\n"):gsub("[%z\1-\8\11-\31\127]", "")
    local deadline = vim.uv.hrtime() + 60 * 1e9
    local function paste_when_ready()
      if not term:buf_valid() then
        return
      end
      local job = vim.b[term.buf].terminal_job_id
      if not job or vim.fn.jobwait({ job }, 0)[1] ~= -1 then
        vim.notify(config.name .. " exited before context could be pasted", vim.log.levels.WARN)
        return
      end
      local screen = table.concat(vim.api.nvim_buf_get_lines(term.buf, 0, -1, false), "\n")
      if config.ready(screen) then
        -- Paste only: never append Enter or submit on the user's behalf.
        -- Some CLIs trim trailing pasted newlines; separate from any existing draft.
        vim.fn.chansend(job, "\27[200~\n" .. text .. "\27[201~")
      elseif vim.uv.hrtime() < deadline then
        vim.defer_fn(paste_when_ready, 200)
      else
        vim.notify(config.name .. " input was not ready after 60s; retry the context shortcut", vim.log.levels.WARN)
      end
    end
    paste_when_ready()
  end

  local function source()
    if vim.bo.buftype ~= "" then
      vim.notify("Select a source-file buffer first", vim.log.levels.WARN)
      return
    end
    local path = vim.api.nvim_buf_get_name(0)
    if path == "" then
      vim.notify("Save this buffer to give " .. config.name .. " a file path", vim.log.levels.WARN)
      return
    end
    return path
  end

  function M.send_file()
    local path = source()
    if path then
      local note = vim.bo.modified and "\nThis buffer has unsaved changes; the disk copy may differ." or ""
      send("File context: " .. path .. note .. "\n")
    end
  end

  function M.send_selection()
    local path = source()
    if not path then
      return
    end
    local mode = vim.fn.mode()
    if mode ~= "v" and mode ~= "V" and mode ~= "\22" then
      vim.notify("Select code in Visual mode first", vim.log.levels.WARN)
      return
    end
    local first, last = vim.fn.getpos("v"), vim.fn.getpos(".")
    local lines = vim.fn.getregion(first, last, { type = mode, exclusive = vim.o.selection == "exclusive" })
    local text = table.concat(lines, "\n")
    local fence = "```"
    for ticks in text:gmatch("`+") do
      if #ticks >= #fence then
        fence = string.rep("`", #ticks + 1)
      end
    end
    local context = ("Selection from %s (lines %d-%d; current buffer):\n%s%s\n%s\n%s\n"):format(
      path,
      math.min(first[2], last[2]),
      math.max(first[2], last[2]),
      fence,
      vim.bo.filetype,
      text,
      fence
    )
    vim.cmd.normal({ args = { "\27" }, bang = true })
    send(context)
  end

  return M
end
