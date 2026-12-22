-- Run from this checkout after syncing the live config:
-- nvim -n --headless -i NONE '+luafile tests/git_review.lua'
local function test()
  vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
  vim.v.errmsg = ""
  local function panes(view, left, right)
    assert(
      vim.wait(10000, function()
        local seen = {}
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(view.tabpage)) do
          if vim.wo[win].diff then
            local text = table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false), "\n")
            seen[text] = true
          end
        end
        return seen[left] and seen[right]
      end, 50),
      "The actual side-by-side diff buffers did not finish loading"
    )
  end
  local root = vim.fn.tempname() .. " git review"
  vim.fn.mkdir(root, "p")
  local function git(args)
    local cmd = { "git", "-C", root }
    vim.list_extend(cmd, args)
    local result = vim.system(cmd, { text = true }):wait()
    assert(result.code == 0, result.stderr)
    return vim.trim(result.stdout)
  end
  git({ "init", "-b", "main" })
  local file = root .. "/sample file.txt"
  vim.fn.writefile({ "original" }, file)
  git({ "add", "." })
  git({
    "-c",
    "core.hooksPath=/dev/null",
    "-c",
    "user.name=Review Test",
    "-c",
    "user.email=test@example.invalid",
    "commit",
    "-m",
    "initial",
  })
  vim.fn.writefile({ "working tree change" }, file)
  vim.cmd.cd(root)
  vim.cmd.edit(file)
  vim.api.nvim_feedkeys(" gd", "xt", false)
  assert(
    vim.wait(2000, function()
      local lib = package.loaded["diffview.lib"]
      return lib and lib.get_current_view() ~= nil
    end, 50),
    "Space g d must open a full Diffview review, not just a hunk picker"
  )
  local view = require("diffview.lib").get_current_view()
  assert(
    vim.wait(10000, function()
      return #view.files.working > 0
    end, 50),
    "Working tree changes were not loaded"
  )
  assert(view.files.working[1].path == "sample file.txt", "Changed file is missing from review")
  panes(view, "original", "working tree change")
  vim.cmd.DiffviewClose()
  print("PASS: Space g d opens a real working-tree review, including paths with spaces")
  local initial = git({ "rev-parse", "HEAD" })
  git({ "branch", "feature/review" })
  vim.fn.writefile({ "base branch only" }, root .. "/base-only.txt")
  git({ "add", "base-only.txt" })
  local commit = {
    "-c",
    "core.hooksPath=/dev/null",
    "-c",
    "user.name=Review Test",
    "-c",
    "user.email=test@example.invalid",
    "commit",
    "-m",
  }
  git(vim.list_extend(vim.deepcopy(commit), { "base advance" }))
  git({ "switch", "feature/review" })
  git({ "add", "sample file.txt" })
  git(vim.list_extend(vim.deepcopy(commit), { "feature change" }))
  local feature = git({ "rev-parse", "HEAD" })
  assert(vim.fn.maparg(" gD", "n") ~= "", "Space g D must offer branch review without requiring origin")
  vim.api.nvim_feedkeys(" gD", "xt", false)
  local picker
  assert(
    vim.wait(5000, function()
      picker = Snacks.picker.get()[1]
      return picker and #picker:items() >= 2
    end, 50),
    "Branch review picker did not list local branches"
  )
  local base
  for _, item in ipairs(picker:items()) do
    if item.branch == "main" then
      base = item
    end
  end
  assert(base, "Base branch missing from picker")
  picker.opts.confirm(picker, base)
  view = assert(require("diffview.lib").get_current_view(), "Branch confirmation did not open a review")
  assert(
    vim.wait(10000, function()
      return #view.files.working > 0
    end, 50),
    "Branch changes not loaded"
  )
  assert(view.left.commit == initial and view.right.commit == feature, "Branch review must compare merge-base to HEAD")
  assert(
    #view.files.working == 1 and view.files.working[1].path == "sample file.txt",
    "Base-only changes must not pollute branch review"
  )
  assert(git({ "branch", "--show-current" }) == "feature/review", "Review checked out a branch")
  panes(view, "original", "working tree change")
  vim.cmd.DiffviewClose()
  print("PASS: branch selection reviews merge-base...HEAD without origin or checkout")
  vim.fn.writefile({ "uncommitted: must not appear in historical review" }, file)
  local status = git({ "status", "--porcelain" })
  assert(vim.fn.maparg(" gC", "n") ~= "", "Space g C must offer safe commit review")
  for _, target in ipairs({
    { hash = initial, left = "", right = "original" },
    { hash = feature, left = "original", right = "working tree change" },
  }) do
    vim.api.nvim_feedkeys(" gC", "xt", false)
    assert(
      vim.wait(5000, function()
        picker = Snacks.picker.get()[1]
        return picker and #picker:items() >= 2
      end, 50),
      "Commit picker did not load"
    )
    local selected
    for _, item in ipairs(picker:items()) do
      if target.hash:sub(1, #item.commit) == item.commit then
        selected = item
      end
    end
    assert(selected, "Commit is missing from review picker")
    picker.opts.confirm(picker, selected)
    view = assert(require("diffview.lib").get_current_view(), "Commit confirmation did not open a review")
    panes(view, target.left, target.right)
    assert(view.right.commit == target.hash, "Commit review includes the working tree instead of a snapshot")
    vim.api.nvim_feedkeys(" gQ", "xt", false)
    assert(not require("diffview.lib").get_current_view(), "Space g Q did not close the review")
  end
  assert(git({ "status", "--porcelain" }) == status, "Historical review modified the index or working tree")
  assert(git({ "rev-parse", "HEAD" }) == feature, "Historical review checked out a commit")
  print("PASS: commit picker reviews root and normal commits; dirty files, index, and HEAD preserved")
  for _, key in ipairs({ "gH", "gF" }) do
    assert(vim.fn.maparg(" " .. key, "n") ~= "", key .. " must open Diffview history")
    vim.api.nvim_feedkeys(" " .. key, "xt", false)
    view = assert(require("diffview.lib").get_current_view(), "History review did not open")
    panes(view, "original", "working tree change")
    vim.cmd.DiffviewClose()
  end
  print("PASS: repository and current-file history load real side-by-side commit diffs")
  git({ "update-ref", "refs/remotes/upstream/main", "main" })
  picker = require("config.git_review").branches()
  assert(
    vim.wait(5000, function()
      return #picker:items() >= 3
    end, 50),
    "Remote-tracking branch not listed"
  )
  local remote
  for _, item in ipairs(picker:items()) do
    if item.branch == "remotes/upstream/main" then
      remote = item
    end
  end
  assert(remote, "Remote-tracking base is missing")
  picker.opts.confirm(picker, remote)
  view = assert(require("diffview.lib").get_current_view())
  panes(view, "original", "working tree change")
  vim.cmd.DiffviewClose()
  git({ "add", "sample file.txt" })
  vim.fn.writefile({ "new untracked file" }, root .. "/untracked.txt")
  status = git({ "status", "--porcelain" })
  local outside = vim.fn.tempname()
  vim.fn.mkdir(outside, "p")
  vim.cmd.cd(outside)
  vim.api.nvim_feedkeys(" gd", "xt", false)
  view = assert(require("diffview.lib").get_current_view())
  assert(
    vim.wait(10000, function()
      return #view.files.working > 0 and #view.files.staged > 0
    end, 50),
    "Review must list staged and untracked files"
  )
  assert(view.files.staged[1].path == "sample file.txt", "Staged change missing")
  assert(view.files.working[1].path == "untracked.txt", "Untracked file missing")
  panes(view, "working tree change", "uncommitted: must not appear in historical review")
  view:set_file(view.files.working[1])
  panes(view, "", "new untracked file")
  vim.api.nvim_feedkeys("q", "xt", false)
  assert(not require("diffview.lib").get_current_view(), "q must close the review")
  assert(vim.fn.getcwd() == outside, "Review changed the original working directory")
  assert(git({ "status", "--porcelain" }) == status, "Opening review changed staged files")
  for _, key in ipairs({ "gg", "gs", "gl", "ghp", "ah", "ac", "ag" }) do
    assert(vim.fn.maparg(" " .. key, "n") ~= "", "Existing shortcut was lost: " .. key)
  end
  print(
    "PASS: remote bases, staged/untracked files, buffer-local repository detection, close/restore, and existing shortcuts"
  )
  vim.cmd.enew()
  assert(require("config.git_review").worktree() == nil, "Non-Git buffers should be handled gracefully")
  assert(not require("diffview.lib").get_current_view(), "Non-Git directory opened an unrelated repository")
  assert(vim.v.errmsg == "", vim.v.errmsg)
end
local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(tostring(err) .. "\n")
end
vim.cmd(ok and "qa!" or "cquit 1")
