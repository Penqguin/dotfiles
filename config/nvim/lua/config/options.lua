-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- penguin stack (Q8): unified clipboard Ghostty <-> tmux <-> nvim
-- macOS uses pbcopy, Linux uses wl-copy/xclip via tmux-yank + OSC52
vim.opt.clipboard = "unnamedplus"
vim.opt.termguicolors = true
