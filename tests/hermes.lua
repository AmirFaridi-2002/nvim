-- Run from the repository with its synced live Neovim config:
-- nvim --headless -i NONE '+set columns=200 lines=60' '+luafile tests/hermes.lua'
-- Opens real OMH processes and pastes drafts, but never submits a model request.
local jobs = {}
local chansend = vim.fn.chansend
local function screen(term)
  return table.concat(vim.api.nvim_buf_get_lines(term.buf, 0, -1, false), "\n")
end

local function test()
  local hermes = require("config.hermes")
  local repo = vim.env.NVIM_CONFIG_UNDER_TEST or vim.fn.getcwd()
  dofile(repo .. "/lua/config/keymaps.lua")
  assert(vim.fn.maparg("<leader>ah", "n") ~= "", "Toggle mapping missing")
  assert(vim.fn.maparg("<leader>af", "n") ~= "", "File mapping missing")
  assert(vim.fn.maparg("<leader>as", "x") ~= "", "Selection mapping missing")
  assert(vim.fn.exists(":Hermes") == 2, "Hermes command missing")
  vim.cmd.edit(repo .. "/README.md")
  local source = vim.api.nvim_get_current_buf()

  -- A context shortcut must also work before the terminal has started.
  local sent = {}
  vim.fn.chansend = function(channel, text)
    sent[#sent + 1] = text
    return chansend(channel, text)
  end
  hermes.send_file()
  local term
  for _, candidate in ipairs(Snacks.terminal.list()) do
    if vim.b[candidate.buf].hermes_root == repo then
      term = candidate
    end
  end
  assert(term and term:win_valid(), "First context shortcut must open the pane")
  local job = vim.b[term.buf].terminal_job_id
  jobs[#jobs + 1] = job
  assert(vim.b[term.buf].hermes_root == repo, "Wrong project root")
  assert(vim.deep_equal(term.cmd, { "omh", "--profile", "omh-tui", "--new" }), "Wrong launcher")
  assert(
    vim.wait(60000, function()
      return #sent > 0 and screen(term):find("File context:", 1, true) ~= nil
    end, 100),
    "Startup context was lost"
  )
  assert(screen(term):find("OH-MY-HERMES", 1, true), "OMH TUI did not start")
  assert(sent[1]:find(repo .. "/README.md", 1, true), "File path missing")
  print("PASS: OMH starts in project root using omh-tui; startup context reaches the composer")

  hermes.toggle()
  assert(not term:win_valid(), "Toggle did not hide the pane")
  assert(vim.fn.jobwait({ job }, 0)[1] == -1, "Hiding killed the session")
  local same = hermes.toggle()
  assert(same.buf == term.buf and vim.b[same.buf].terminal_job_id == job, "Toggle started a second session")
  print("PASS: hiding and reopening reuses the same process")

  term:hide()
  vim.api.nvim_set_current_buf(source)
  vim.cmd("normal! ggVj")
  hermes.send_selection()
  assert(
    vim.wait(10000, function()
      return screen(term):find("[Pasted text", 1, true) ~= nil
    end, 100),
    "Multiline draft was not received"
  )
  assert(sent[#sent]:find("lines 1-2", 1, true), "Selection location missing")
  assert(sent[#sent]:find("# 💤 LazyVim", 1, true), "Wrong selection text")
  print("PASS: visual selection includes actual buffer text and line numbers")

  -- Characterwise selections must not include the rest of the line.
  term:hide()
  vim.api.nvim_set_current_buf(source)
  vim.cmd("normal! gg0v")
  hermes.send_selection()
  assert(sent[#sent]:find("\n#\n", 1, true), "Characterwise selection expanded to a whole line")
  for _, text in ipairs(sent) do
    assert(text:sub(1, 6) == "\27[200~" and text:sub(-6) == "\27[201~", "Must use bracketed paste")
    assert(not text:find("\r", 1, true), "Must not send a submit keystroke")
  end
  print("PASS: characterwise selection is exact; all context is pasted without submitting")
  assert(vim.fn.jobwait({ job }, 0)[1] == -1, "Hermes exited unexpectedly")
  term:hide()
end

local ok, err = xpcall(test, debug.traceback)
vim.fn.chansend = chansend
-- Suppress expected forced-exit notifications only in this disposable test editor.
vim.api.nvim_clear_autocmds({ event = "TermClose" })
for _, job in ipairs(jobs) do
  pcall(vim.fn.jobstop, job)
end
for _, term in ipairs(Snacks.terminal.list()) do
  term:close()
end
if not ok then
  io.stderr:write(tostring(err) .. "\n")
  vim.cmd("cquit 1")
else
  print("PASS: Hermes integration smoke checks")
  vim.cmd("qa!")
end
