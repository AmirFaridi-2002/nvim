-- Run with the synced live config; starts Codex but never submits a request:
-- nvim --headless -i NONE '+set columns=200 lines=60' '+luafile tests/codex.lua'
local jobs = {}
local chansend = vim.fn.chansend
local function screen(term)
  return table.concat(vim.api.nvim_buf_get_lines(term.buf, 0, -1, false), "\n")
end

local function test()
  local ok, codex = pcall(require, "config.codex")
  assert(ok, "Codex integration is missing: " .. tostring(codex))
  local repo = vim.env.NVIM_CONFIG_UNDER_TEST or vim.fn.getcwd()
  dofile(repo .. "/lua/config/keymaps.lua")
  assert(vim.fn.maparg("<leader>ac", "n") ~= "", "Codex toggle mapping missing")
  assert(vim.fn.maparg("<leader>aF", "n") ~= "", "Codex file mapping missing")
  assert(vim.fn.maparg("<leader>aS", "x") ~= "", "Codex selection mapping missing")
  assert(vim.fn.exists(":Codex") == 2, "Codex command missing")
  assert(vim.fn.maparg("<leader>ah", "n") ~= "", "Existing Hermes mapping was lost")
  vim.cmd.edit(repo .. "/README.md")
  local source = vim.api.nvim_get_current_buf()
  local sent = {}
  vim.fn.chansend = function(channel, text)
    sent[#sent + 1] = text
    return chansend(channel, text)
  end

  codex.send_file()
  local term
  for _, candidate in ipairs(Snacks.terminal.list()) do
    if vim.b[candidate.buf].codex_root == repo then
      term = candidate
    end
  end
  assert(term and term:win_valid(), "First context shortcut must open the Codex pane")
  local job = vim.b[term.buf].terminal_job_id
  jobs[#jobs + 1] = job
  assert(vim.deep_equal(term.cmd, { "codex", "--no-alt-screen" }), "Wrong Codex launcher")
  assert(
    vim.wait(60000, function()
      return #sent > 0 and screen(term):find("File context:", 1, true) ~= nil
    end, 100),
    "Codex did not receive startup context (finish any login/trust prompt manually)"
  )
  assert(screen(term):find("OpenAI Codex", 1, true), "Real Codex TUI not running")
  assert(sent[1]:find(repo .. "/README.md", 1, true), "Wrong file path")
  print("PASS: actual Codex starts in the project root and receives startup file context")

  codex.toggle()
  assert(not term:win_valid(), "Toggle did not hide Codex")
  assert(vim.fn.jobwait({ job }, 0)[1] == -1, "Hiding killed Codex")
  local same = codex.toggle()
  assert(same.buf == term.buf and vim.b[same.buf].terminal_job_id == job, "Toggle started a second Codex")
  print("PASS: hide/show preserves the Codex process")

  term:hide()
  vim.api.nvim_set_current_buf(source)
  vim.cmd("normal! ggVj")
  codex.send_selection()
  assert(
    vim.wait(10000, function()
      return #sent >= 2
    end, 100),
    "Selection was not sent:\n" .. screen(term)
  )
  assert(sent[2]:find("lines 1-2", 1, true) and sent[2]:find("# 💤 LazyVim", 1, true), "Wrong selected context")
  assert(
    vim.wait(10000, function()
      local text = screen(term):lower()
      return text:find("selection from", 1, true) ~= nil or text:find("pasted", 1, true) ~= nil
    end, 100),
    "Selected context did not reach the Codex composer"
  )
  print("PASS: visual selection reaches the Codex draft with file and line numbers")

  term:hide()
  vim.api.nvim_set_current_buf(source)
  vim.cmd("normal! gg0v")
  codex.send_selection()
  assert(
    vim.wait(10000, function()
      return #sent >= 3
    end, 100),
    "Characterwise selection was not sent"
  )
  assert(sent[3]:find("\n#\n", 1, true), "Characterwise selection expanded to the whole line")
  for _, text in ipairs(sent) do
    assert(text:sub(1, 6) == "\27[200~" and text:sub(-6) == "\27[201~", "Context must use bracketed paste")
    assert(not text:find("\r", 1, true), "Context must not include a submit keystroke")
  end
  assert(vim.fn.jobwait({ job }, 0)[1] == -1, "Codex exited unexpectedly")
  print("PASS: exact selections and bracketed paste, without automatic submission")
  term:hide()
end

local ok, err = xpcall(test, debug.traceback)
vim.fn.chansend = chansend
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
  print("PASS: Codex integration smoke checks")
  vim.cmd("qa!")
end
