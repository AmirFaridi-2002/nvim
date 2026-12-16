return {
  -- Pyright owns type analysis/navigation; Ruff owns linting and import actions.
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        pyright = {
          settings = {
            pyright = { disableOrganizeImports = true },
            python = {
              analysis = {
                autoSearchPaths = true,
                useLibraryCodeForTypes = true,
                diagnosticMode = "openFilesOnly",
                typeCheckingMode = "basic",
                -- Dynamic/extension-backed APIs (e.g. pandas and h3) are often
                -- incompletely described by their types. Keep other checks.
                diagnosticSeverityOverrides = { reportAttributeAccessIssue = "none" },
              },
            },
          },
        },
      },
    },
  },

  -- One formatter toolchain, honoring each project's Ruff configuration.
  {
    "stevearc/conform.nvim",
    opts = function(_, opts)
      opts.formatters_by_ft.python = { "ruff_organize_imports", "ruff_format" }
    end,
  },
  {
    "mfussenegger/nvim-lint",
    opts = function(_, opts)
      opts.linters_by_ft.python = nil
    end,
  },
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, { "pyright", "ruff", "debugpy" })
    end,
  },
  {
    "linux-cultist/venv-selector.nvim",
    opts = {
      options = { picker = "snacks" },
    },
    config = function(_, opts)
      require("venv-selector").setup(opts)
      require("config.python_env").setup()
    end,
  },
  {
    "nvim-neotest/neotest",
    opts = {
      adapters = {
        ["neotest-python"] = {
          runner = "pytest",
          -- Resolve on every run so changing environments is not hidden by a cache.
          python = function(root)
            return require("venv-selector").python() or require("neotest-python.base").get_python_command(root)
          end,
        },
      },
    },
  },
  {
    "mfussenegger/nvim-dap-python",
    config = function()
      local dap_python = require("dap-python")
      -- Adapter Python is isolated; venv-selector chooses the debuggee Python.
      dap_python.setup("debugpy-adapter")
      dap_python.test_runner = "pytest"
    end,
  },
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      table.insert(opts.sections.lualine_x, 1, {
        function()
          local selector = package.loaded["venv-selector"]
          local venv = selector and selector.venv()
          return venv and ("py:" .. vim.fn.fnamemodify(venv, ":t")) or ""
        end,
        cond = function()
          return vim.bo.filetype == "python"
        end,
      })
    end,
  },
}
