return {
  -- Coq/Rocq filetype detection + syntax highlighting, but we won't use its interactive engine.
  {
    "whonore/Coqtail",
    ft = { "coq" },
    init = function()
      -- coq-lsp.nvim README recommends disabling Coqtail runtime to avoid conflicts
      vim.g.loaded_coqtail = 1
      vim.g["coqtail#supported"] = 0
    end,
  },

  -- Neovim client for coq-lsp / rocq-lsp
  {
    "tomtomjhj/coq-lsp.nvim",
    ft = { "coq" },
    dependencies = { "neovim/nvim-lspconfig" },
    config = function()
      require("coq-lsp").setup({
        -- You can pass lsp init_options here; defaults are fine to start.
        lsp = {
          -- Example: show notices as diagnostics (from the plugin README example)
          init_options = {
            show_notices_as_diagnostics = true,
          },
        },
      })
    end,
  },
}
