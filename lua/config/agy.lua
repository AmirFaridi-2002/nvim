return require("config.agent_terminal")({
  name = "Antigravity",
  command = { "agy" },
  root_key = "agy_root",
  ready = function(screen)
    -- Match the framed composer, not the separate project-trust choice menu.
    local prompt = vim.pesc(vim.g.agy_prompt or ">")
    return screen:find("Antigravity CLI", 1, true)
      and screen:find("────", 1, true)
      and screen:match("\n%s*" .. prompt .. "[^\n]*\n")
      and not screen:find("Do you trust the contents of this project?", 1, true)
  end,
})
