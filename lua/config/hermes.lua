return require("config.agent_terminal")({
  name = "Hermes",
  command = { "omh", "--profile", "omh-tui", "--new" },
  root_key = "hermes_root",
  ready = function(screen)
    return screen:find(vim.g.hermes_prompt or "❯", 1, true)
  end,
})
