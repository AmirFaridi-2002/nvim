return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        asm_lsp = {
          -- Important: many NASM files are detected as "nasm" or "asm"
          filetypes = { "asm", "nasm" },
        },
      },
    },
  },
}
