return {
  {
    "Julian/lean.nvim",
    event = { "BufReadPre *.lean", "BufNewFile *.lean" },
    init = function()
      -- lean.nvim manages the Lean LSP, infoview, and Unicode abbreviations.
      vim.g.lean_config = { mappings = true }
    end,
  },
}
