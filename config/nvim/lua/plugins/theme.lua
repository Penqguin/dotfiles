return {
  {
    "tjdevries/colorbuddy.nvim",
    lazy = false,
    priority = 1000, -- Load this before everything else
    config = function()
      local cb = require("colorbuddy")
      local Color = cb.Color
      local Group = cb.Group
      local c = cb.colors
      local s = cb.styles -- ADDED: We need to pull from styles, not groups

      -- 1. Define your exact palette variables
      Color.new("bg", "#1a1b26")
      Color.new("fg", "#e2e2e3")
      Color.new("cursor", "#ff9e64")
      Color.new("selection_bg", "#41a6b5")
      Color.new("selection_fg", "#1a1b26")

      -- ANSI Slots
      Color.new("black", "#15161e")
      Color.new("red", "#f7768e")
      Color.new("green", "#9ece6a")
      Color.new("yellow", "#e0af68")
      Color.new("blue", "#7aa2f7")
      Color.new("magenta", "#9d7cd8")
      Color.new("cyan", "#73daca")
      Color.new("white", "#e2e2e3")
      Color.new("br_black", "#565f89")
      Color.new("br_yellow", "#ff9e64")
      Color.new("br_magenta", "#bb9af7")
      Color.new("br_cyan", "#89ddff")
      Color.new("pure_white", "#ffffff")

      -- 2. Map colors to standard Neovim UI elements
      Group.new("Normal", c.fg, c.none)
      Group.new("Visual", c.selection_fg, c.selection_bg)
      Group.new("Cursor", c.bg, c.cursor)
      Group.new("LineNr", c.blue, c.none)
      Group.new("CursorLineNr", c.br_yellow, c.none)
      Group.new("LineNrAbove", c.blue, c.none)
      Group.new("LineNrBelow", c.blue, c.none)
      Group.new("SignColumn", c.fg, c.none)

      -- FIXED: Passed c.none for the background, and used 's.italic'
      Group.new("Comment", c.br_black, c.none, s.italic)

      -- 3. Standard Syntax Highlighting
      Group.new("Constant", c.br_yellow)
      Group.new("String", c.green)
      Group.new("Character", c.green)
      Group.new("Number", c.br_yellow)
      Group.new("Boolean", c.br_yellow)
      Group.new("Float", c.br_yellow)

      Group.new("Identifier", c.fg)
      Group.new("Function", c.blue)

      Group.new("Statement", c.magenta)
      Group.new("Conditional", c.magenta)
      Group.new("Repeat", c.magenta)
      Group.new("Label", c.magenta)
      Group.new("Operator", c.br_cyan)
      Group.new("Keyword", c.magenta)
      Group.new("Exception", c.red)

      Group.new("PreProc", c.cyan)
      Group.new("Type", c.br_magenta)
      Group.new("Structure", c.br_magenta)
      Group.new("Special", c.br_cyan)

      -- FIXED: Passed c.bg, c.br_yellow, and used 's.bold'
      Group.new("Todo", c.bg, c.br_yellow, s.bold)

      -- 4. Tree-sitter modern scopes & Markdown Overrides
      Group.new("@keyword", c.magenta)
      Group.new("@function", c.blue)
      Group.new("@function.builtin", c.cyan)
      Group.new("@variable", c.fg)
      Group.new("@variable.builtin", c.red)
      Group.new("@type", c.br_magenta)
      Group.new("@type.builtin", c.blue)
      Group.new("@constant", c.br_yellow)
      Group.new("@property", c.br_cyan)
      Group.new("@punctuation", c.br_cyan)
      Group.new("@string", c.green)

      -- Translucent configurations for markdown syntax elements
      -- Note: #1a1b26 with 30% alpha opacity is roughly #1a1b264d
      vim.api.nvim_set_hl(0, "@markup.raw", { bg = "#1a1b26", blend = 70 })
      vim.api.nvim_set_hl(0, "@markup.raw.markdown_inline", { bg = "#1a1b26", blend = 70 })
      vim.api.nvim_set_hl(0, "RenderMarkdownCode", { bg = "#1a1b26", blend = 70 })

      -- 5. Set terminal variables
      vim.g.terminal_color_0 = "#15161e"
      vim.g.terminal_color_1 = "#f7768e"
      vim.g.terminal_color_2 = "#9ece6a"
      vim.g.terminal_color_3 = "#e0af68"
      vim.g.terminal_color_4 = "#7aa2f7"
      vim.g.terminal_color_5 = "#9d7cd8"
      vim.g.terminal_color_6 = "#73daca"
      vim.g.terminal_color_7 = "#e2e2e3"
      vim.g.terminal_color_8 = "#565f89"
      vim.g.terminal_color_9 = "#f7768e"
      vim.g.terminal_color_10 = "#9ece6a"
      vim.g.terminal_color_11 = "#ff9e64"
      vim.g.terminal_color_12 = "#7aa2f7"
      vim.g.terminal_color_13 = "#bb9af7"
      vim.g.terminal_color_14 = "#89ddff"
      vim.g.terminal_color_15 = "#ffffff"

      -- 6. Ultimate fallback loop to strip background colors from all components
      local transparent_groups = {
        "Normal",
        "NormalFloat",
        "NormalNC",
        -- "LineNr",
        "CursorLine",
        -- "CursorLineNr",
        "SignColumn",
        "StatusLine",
        "StatusLineNC",
        "Folded",
        "FoldedSign",
        "Window",
        "BufferLine",
        "BufferLineBackground",
        "BufferLineFill",
        "TabLine",
        "TabLineFill",
        "TabLineSel",
        "FloatBorder",
        "VertSplit",
        "WinSeparator",
        "NeoTreeNormal",
        "NeoTreeNormalNC",
        "NeoTreeWinSeparator",
        "NvimTreeNormal",
        "NvimTreeNormalNC",
        "NvimTreeWinSeparator",
        "TelescopeNormal",
        "TelescopeBorder",
        "TelescopePromptBorder",
        "WhichKeyFloat",
        "LazyNormal",
        "MasonNormal",
        "NotifyBackground",
      }

      for _, group in ipairs(transparent_groups) do
        Group.new(group, nil, c.none)
        vim.api.nvim_set_hl(0, group, { bg = "NONE", ctermbg = "NONE" })
      end
    end,
  },
  -- Inject transparent theme modifications to Lualine directly inside LazyVim
  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      -- Generate a clean transparent theme layout for section backgrounds
      local custom_transparent = {
        normal = { c = { bg = "NONE" } },
        insert = { c = { bg = "NONE" } },
        visual = { c = { bg = "NONE" } },
        replace = { c = { bg = "NONE" } },
        inactive = { c = { bg = "NONE" } },
      }
      opts.options = opts.options or {}
      opts.options.theme = custom_transparent
    end,
  },
}
