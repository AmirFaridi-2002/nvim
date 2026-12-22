local M = {}

local function root()
  local lib = package.loaded["diffview.lib"]
  local view = lib and lib.get_current_view()
  local dir = view and view.adapter.ctx.toplevel or Snacks.git.get_root(LazyVim.root.git())
  if not dir then
    vim.notify("Open a file in a Git repository first.", vim.log.levels.WARN, { title = "Git Review" })
  end
  return dir
end

local function open(dir, revision)
  local args = { "-C" .. dir }
  if revision then
    args[#args + 1] = revision
  end
  require("diffview").open(args)
end

function M.worktree()
  local dir = root()
  if dir then
    open(dir)
  end
end

function M.branches()
  local dir = root()
  if not dir then
    return
  end
  return Snacks.picker.git_branches({
    cwd = dir,
    title = "Review Current Branch Against Base (no checkout)",
    all = true,
    win = { input = { keys = { ["<c-a>"] = false, ["<c-x>"] = false } } },
    confirm = function(picker, item)
      picker:close()
      if item and item.branch then
        open(dir, item.branch .. "...HEAD")
      end
    end,
  })
end

function M.commits()
  local dir = root()
  if not dir then
    return
  end
  return Snacks.picker.git_log({
    cwd = dir,
    title = "Review Commit (no checkout)",
    confirm = function(picker, item)
      picker:close()
      if item and item.commit then
        open(dir, item.commit .. "^!")
      end
    end,
  })
end

function M.history(current_file)
  local dir = root()
  if not dir then
    return
  end
  local args = { "-C" .. dir }
  if current_file then
    local file = vim.api.nvim_buf_get_name(0)
    if vim.bo.buftype ~= "" or file == "" then
      vim.notify("Open a source file to review its history.", vim.log.levels.WARN, { title = "Git Review" })
      return
    end
    args[#args + 1] = "--"
    args[#args + 1] = file
  end
  require("diffview").file_history(nil, args)
end

return M
