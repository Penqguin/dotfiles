-- Seamless nvim <-> tmux navigation (Q4/Q9): C-h/j/k/l, no prefix.
-- Matches tmux.conf is_vim bindings + christoomey/vim-tmux-navigator.
return {
  {
    "christoomey/vim-tmux-navigator",
    lazy = false,
    keys = {
      { "<C-h>", "<cmd>TmuxNavigateLeft<cr>", desc = "Tmux/Nvim left" },
      { "<C-j>", "<cmd>TmuxNavigateDown<cr>", desc = "Tmux/Nvim down" },
      { "<C-k>", "<cmd>TmuxNavigateUp<cr>", desc = "Tmux/Nvim up" },
      { "<C-l>", "<cmd>TmuxNavigateRight<cr>", desc = "Tmux/Nvim right" },
    },
  },
}
