-- nvim -n --headless -i NONE '+luafile tests/markdown_preview.lua'
-- Set NVIM_MARKDOWN_PREVIEW_RECEIPT to a scratch JSON path to keep the
-- real server running for an external browser check; stop it with :qa!.
local function test()
  local plugins = require("lazy.core.config").plugins
  assert(plugins["markdown-preview.nvim"], "Browser Markdown preview is not configured")
  local file = vim.fn.tempname() .. ".md"
  vim.fn.writefile({
    "# Markdown browser check",
    "",
    "**Live preview** with a table:",
    "",
    "| Name | State |",
    "| ---- | ----- |",
    "| Browser | Ready |",
    "",
    "```python",
    "print('preview works')",
    "```",
    "",
    "Inline math: $x^2 + y^2 = z^2$.",
  }, file)
  vim.cmd.edit(file)
  vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
  assert(vim.fn.maparg(" cp", "n") ~= "", "Browser preview shortcut is missing")
  -- Capture only the opener callback; server and page are the real plugin.
  vim.cmd([[
    function! NvimMarkdownPreviewTestUrl(url) abort
      let g:nvim_markdown_test_url = a:url
    endfunction
  ]])
  vim.g.mkdp_browserfunc = "NvimMarkdownPreviewTestUrl"
  vim.api.nvim_feedkeys(" cp", "xt", false)
  assert(
    vim.wait(20000, function()
      return type(vim.g.nvim_markdown_test_url) == "string"
    end, 50),
    "The browser preview server did not produce a URL"
  )
  local url = vim.g.nvim_markdown_test_url
  assert(url:match("^http://127%.0%.0%.1:%d+/page/%d+$"), "Preview must stay on loopback")
  assert(vim.g.mkdp_open_to_the_world == 0, "Preview server must not be shared on the LAN")
  -- The HTTP route reads Vim variables over RPC: keep Neovim's main loop
  -- responsive rather than blocking it in vim.system():wait().
  local response
  vim.system(
    { "curl", "--fail", "--silent", "--show-error", "--max-time", "10", url },
    { text = true },
    function(result)
      response = result
    end
  )
  assert(
    vim.wait(15000, function()
      return response ~= nil
    end, 50),
    "HTTP request did not complete"
  )
  assert(
    response.code == 0 and response.stdout:find("<html", 1, true),
    "Preview did not serve its real HTML page: " .. vim.inspect(response)
  )
  local receipt = vim.env.NVIM_MARKDOWN_PREVIEW_RECEIPT
  if receipt and receipt ~= "" then
    vim.fn.writefile({ vim.json.encode({ url = url, file = file, bufnr = vim.api.nvim_get_current_buf() }) }, receipt)
    print("READY: " .. url)
    return
  end
  vim.api.nvim_feedkeys(" cp", "xt", false)
  assert(vim.fn["mkdp#rpc#get_server_status"]() == -1, "Toggle did not stop the preview server")
  print("PASS: browser shortcut starts real loopback preview, serves HTML, and stops cleanly")
  vim.cmd("qa!")
end
local ok, err = xpcall(test, debug.traceback)
if not ok then
  io.stderr:write(tostring(err) .. "\n")
  if vim.fn.exists(":MarkdownPreviewStop") == 2 then
    vim.cmd.MarkdownPreviewStop()
  end
  vim.cmd("cquit 1")
end
