return {
  {
    "folke/snacks.nvim",
    -- One owner per key: don't let the stock hunk pickers shadow Diffview.
    keys = { { "<leader>gd", false }, { "<leader>gD", false } },
  },
  {
    "sindrets/diffview.nvim",
    lazy = true,
    cmd = {
      "DiffviewOpen",
      "DiffviewClose",
      "DiffviewFileHistory",
      "DiffviewToggleFiles",
      "DiffviewFocusFiles",
      "DiffviewRefresh",
    },
    keys = {
      {
        "<leader>gd",
        function()
          require("config.git_review").worktree()
        end,
        desc = "Review Working Tree (Diffview)",
      },
      {
        "<leader>gD",
        function()
          require("config.git_review").branches()
        end,
        desc = "Review Branch Against Base",
      },
      {
        "<leader>gC",
        function()
          require("config.git_review").commits()
        end,
        desc = "Review Commit (no checkout)",
      },
      {
        "<leader>gH",
        function()
          require("config.git_review").history()
        end,
        desc = "Review Repository History",
      },
      {
        "<leader>gF",
        function()
          require("config.git_review").history(true)
        end,
        desc = "Review Current File History",
      },
      { "<leader>gQ", "<cmd>DiffviewClose<cr>", desc = "Close Git Review" },
    },
    opts = {
      use_icons = false,
      view = {
        default = { layout = "diff2_horizontal", winbar_info = true, disable_diagnostics = true },
        file_history = { layout = "diff2_horizontal", winbar_info = true, disable_diagnostics = true },
      },
      file_panel = { win_config = { width = 35 } },
      keymaps = {
        view = { { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Git Review" } } },
        file_panel = { { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Git Review" } } },
        file_history_panel = { { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Git Review" } } },
      },
    },
  },
}
