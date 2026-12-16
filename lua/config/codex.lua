return require("config.agent_terminal")({
  name = "Codex",
  command = { "codex", "--no-alt-screen" },
  root_key = "codex_root",
  ready = function(screen)
    -- Do not paste into startup, login, or workspace-trust dialogs.
    -- The initialized model/directory status remains visible when the draft is nonempty;
    -- the shortcuts hint disappears. A prompt alone can appear before folder trust.
    return screen:find(vim.g.codex_prompt or "›", 1, true)
      and screen:find(" · ", 1, true)
      and not screen:find("Trust this folder?", 1, true)
      and not screen:find("\n     loading", 1, true)
  end,
})
