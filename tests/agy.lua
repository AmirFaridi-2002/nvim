-- Run with the synced config; opens real agy, never submits a model request:
-- nvim --headless -i NONE '+set columns=200 lines=60' '+luafile tests/agy.lua'
local jobs = {}
local chansend = vim.fn.chansend
local function screen(term)
  return table.concat(vim.api.nvim_buf_get_lines(term.buf, 0, -1, false), "\n")
end

local function test()
  local ok, agy = pcall(require, "config.agy")
  assert(ok, "Antigravity integration is missing: " .. tostring(agy))
  local repo = vim.env.NVIM_CONFIG_UNDER_TEST or vim.fn.getcwd()
  dofile(repo .. "/lua/config/keymaps.lua")
  assert(vim.fn.maparg("<leader>ag", "n") ~= "", "Agy toggle mapping missing")
  assert(vim.fn.maparg("<leader>ap", "n") ~= "", "Agy file mapping missing")
  assert(vim.fn.maparg("<leader>av", "x") ~= "", "Agy selection mapping missing")
  assert(vim.fn.exists(":Agy") == 2, "Agy command missing")
  assert(
    vim.fn.maparg("<leader>ah", "n") ~= "" and vim.fn.maparg("<leader>ac", "n") ~= "",
    "Existing agent mappings lost"
  )
  vim.cmd.edit(repo .. "/README.md")
  local source = vim.api.nvim_get_current_buf()
  local sent = {}
  vim.fn.chansend = function(channel, text)
    sent[#sent + 1] = text
    return chansend(channel, text)
  end

  agy.send_file()
  local term
  for _, candidate in ipairs(Snacks.terminal.list()) do
    if vim.b[candidate.buf].agy_root == repo then
      term = candidate
    end
  end
  assert(term and term:win_valid(), "First context shortcut must show the agy pane")
  local job = vim.b[term.buf].terminal_job_id
  jobs[#jobs + 1] = job
  assert(vim.deep_equal(term.cmd, { "agy" }), "Unexpected launch flags")
  assert(
    vim.wait(60000, function()
      return #sent > 0 and screen(term):find("File context:", 1, true) ~= nil
    end, 100),
    "Startup file context was not received; complete any login/trust prompt manually"
  )
  assert(screen(term):find("Antigravity CLI", 1, true), "Real agy UI not running")
  assert(
    not screen(term):find("Do you trust the contents of this project?", 1, true),
    "Project trust was not persisted"
  )
  assert(sent[1]:find(repo .. "/README.md", 1, true), "Wrong file path")
  print("PASS: actual agy opens in the project root and receives startup file context")
  if screen(term):find("Eligibility check failed", 1, true) then
    print("NOTICE: agy reports an eligibility failure; model requests are not verified")
  end

  agy.toggle()
  assert(not term:win_valid(), "Toggle did not hide agy")
  assert(vim.fn.jobwait({ job }, 0)[1] == -1, "Hiding killed the session")
  local same = agy.toggle()
  assert(same.buf == term.buf and vim.b[same.buf].terminal_job_id == job, "Toggle started a second agy")
  print("PASS: hide/show preserves the agy process")

  term:hide()
  vim.api.nvim_set_current_buf(source)
  vim.cmd("normal! ggVj")
  agy.send_selection()
  assert(
    vim.wait(10000, function()
      return #sent >= 2
    end, 100),
    "Selection was not sent"
  )
  assert(
    sent[2]:find("lines 1-2", 1, true) and sent[2]:find("# 💤 LazyVim", 1, true),
    "Wrong selection text or location"
  )
  assert(
    vim.wait(10000, function()
      local text = screen(term):lower():gsub("%s+", " ")
      return text:find("lines 1-2", 1, true) ~= nil or text:find("pasted", 1, true) ~= nil
    end, 100),
    "Selection did not reach agy's composer:\n" .. screen(term)
  )
  assert(screen(term):match("\n%s*Selection"), "Successive context blocks must start on separate lines")
  print("PASS: multiline visual context reaches the actual agy draft")

  term:hide()
  vim.api.nvim_set_current_buf(source)
  vim.cmd("normal! gg0v")
  agy.send_selection()
  assert(
    vim.wait(10000, function()
      return #sent >= 3
    end, 100),
    "Characterwise selection was not sent"
  )
  assert(sent[3]:find("\n#\n", 1, true), "Characterwise selection expanded to a whole line")
  for _, text in ipairs(sent) do
    assert(text:sub(1, 6) == "\27[200~" and text:sub(-6) == "\27[201~", "Must use bracketed paste")
    assert(not text:find("\r", 1, true), "Must not send a submit keystroke")
  end
  assert(vim.fn.jobwait({ job }, 0)[1] == -1, "agy exited unexpectedly")
  print("PASS: exact selections and draft-only transport; no automatic submission")
  term:hide()
end

local ok, err = xpcall(test, debug.traceback)
vim.fn.chansend = chansend
-- All cleanup is confined to this disposable editor and its own terminal jobs.
for _, term in ipairs(Snacks.terminal.list()) do
  term:hide()
end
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
  print("PASS: Antigravity editor integration smoke checks (not backend eligibility)")
  vim.cmd("qa!")
end
