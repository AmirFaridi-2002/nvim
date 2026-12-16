-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

vim.keymap.set("n", "<leader>ah", function()
  require("config.hermes").toggle()
end, { desc = "Hermes/OMH Terminal" })

vim.keymap.set("n", "<leader>af", function()
  require("config.hermes").send_file()
end, { desc = "Hermes: Paste File Path" })

vim.keymap.set("x", "<leader>as", function()
  require("config.hermes").send_selection()
end, { desc = "Hermes: Paste Selection" })

vim.api.nvim_create_user_command("Hermes", function()
  require("config.hermes").toggle()
end, { desc = "Toggle the project Hermes/OMH terminal", force = true })

vim.keymap.set("n", "<leader>ac", function()
  require("config.codex").toggle()
end, { desc = "Codex CLI Terminal" })

vim.keymap.set("n", "<leader>aF", function()
  require("config.codex").send_file()
end, { desc = "Codex: Paste File Path" })

vim.keymap.set("x", "<leader>aS", function()
  require("config.codex").send_selection()
end, { desc = "Codex: Paste Selection" })

vim.api.nvim_create_user_command("Codex", function()
  require("config.codex").toggle()
end, { desc = "Toggle the project Codex CLI terminal", force = true })

vim.keymap.set("n", "<leader>ag", function()
  require("config.agy").toggle()
end, { desc = "Antigravity CLI Terminal" })

vim.keymap.set("n", "<leader>ap", function()
  require("config.agy").send_file()
end, { desc = "Antigravity: Paste File Path" })

vim.keymap.set("x", "<leader>av", function()
  require("config.agy").send_selection()
end, { desc = "Antigravity: Paste Selection" })

vim.api.nvim_create_user_command("Agy", function()
  require("config.agy").toggle()
end, { desc = "Toggle the project Antigravity CLI terminal", force = true })
