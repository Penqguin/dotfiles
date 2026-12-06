-- CS135 BSL (Beginning Student, Racket v9.3) integration for LazyVim.
-- Strict parity via real `racket` / `raco` backend, not lint emulation.
-- Header is byte-identical to DrRacket's hidden 3-line header.
--
-- Set local env vars in ~/.zshrc.local (or PowerShell ~/.profile.local.ps1) to customize:
--   export CS135_STUDENT_NAME="Your Name"
--   export CS135_STUDENT_ID="00000000"

-- 1. Treesitter: use scheme grammar for .rkt highlighting (closest to BSL)
local treesitter_spec = {
  "nvim-treesitter/nvim-treesitter",
  opts = function(_, opts)
    opts.ensure_installed = opts.ensure_installed or {}
    if not vim.tbl_contains(opts.ensure_installed, "scheme") then
      table.insert(opts.ensure_installed, "scheme")
    end
  end,
}

-- 2. Core BSL config lives here; runs at require time (LazyVim loads specs on startup)
vim.filetype.add({
  extension = { rkt = "racket" },
})

local BSL_READER = '#reader(lib "htdp-beginner-abbr-reader.ss" "lang")'
local BSL_SETTINGS = "(htdp-settings #(#t constructor mixed-fraction #f #t none #f () #t))"

local function bsl_header(modname)
  return {
    ";; The first three lines of this file were inserted by DrRacket. They record metadata",
    ";; about the language level of this file in a form that our tools can easily process.",
    BSL_READER
      .. "((modname "
      .. modname
      .. ") (read-case-sensitive #t) (teachpacks ()) "
      .. BSL_SETTINGS
      .. ")",
  }
end

local function buf_modname(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  local base = vim.fn.fnamemodify(name, ":t:r")
  if base == "" then
    return "untitled"
  end
  -- Racket modname must be a valid symbol-ish token; sanitize spaces/dashes
  base = base:gsub("%s+", "-"):gsub("[^%w%-%_]", "-")
  return base
end

local function has_bsl_header(buf)
  local ok, lines = pcall(vim.api.nvim_buf_get_lines, buf, 0, 3, false)
  if not ok or #lines < 3 then
    return false
  end
  return lines[3]:find("htdp%-beginner%-abbr%-reader", 1) ~= nil
end

local function insert_template(buf)
  local modname = buf_modname(buf)
  local header = bsl_header(modname)
  local student_name = vim.env.CS135_STUDENT_NAME or "Student Name"
  local student_id = vim.env.CS135_STUDENT_ID or "00000000"
  local template = {}
  vim.list_extend(template, header)
  vim.list_extend(template, {
    ";;",
    ";; ***************************************************",
    ";; " .. student_name .. " (" .. student_id .. ")",
    ";; CS 135 Fall 2026",
    ";; Assignment 00, Problem 0",
    ";; ***************************************************",
    ";;",
    "",
  })
  vim.api.nvim_buf_set_lines(buf, 0, 0, false, template)
  -- place cursor after template
  vim.api.nvim_win_set_cursor(0, { #template + 1, 0 })
end

local function update_modname(buf)
  if not has_bsl_header(buf) then
    return
  end
  local modname = buf_modname(buf)
  local line = vim.api.nvim_buf_get_lines(buf, 2, 3, false)[1] or ""
  local updated, n = line:gsub("%(modname [^%)]+%)", "(modname " .. modname .. ")")
  if n > 0 and updated ~= line then
    vim.api.nvim_buf_set_lines(buf, 2, 3, false, { updated })
  end
end

local aug = vim.api.nvim_create_augroup("CS135_BSL", { clear = true })

-- New .rkt files open with exact DrRacket header + student block
vim.api.nvim_create_autocmd("BufNewFile", {
  group = aug,
  pattern = "*.rkt",
  callback = function(args)
    insert_template(args.buf)
  end,
})

-- Keep (modname <basename>) in sync like DrRacket's Save does
vim.api.nvim_create_autocmd("BufWritePre", {
  group = aug,
  pattern = "*.rkt",
  callback = function(args)
    update_modname(args.buf)
  end,
})

-- Lisp-friendly buffer options
vim.api.nvim_create_autocmd("FileType", {
  group = aug,
  pattern = "racket",
  callback = function()
    vim.opt_local.lisp = true
    vim.opt_local.autoindent = true
    vim.opt_local.showmatch = true
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
    vim.opt_local.expandtab = true
  end,
})

-- Terminal helpers (Snacks built-in, fallback to :terminal)
local function term_toggle(cmd, title)
  local ok, Snacks = pcall(require, "snacks")
  if ok and Snacks.terminal and Snacks.terminal.toggle then
    Snacks.terminal.toggle(cmd, {
      win = { position = "bottom", height = 0.35 },
      env = { TERM = "xterm-256color" },
    })
  else
    vim.cmd("split | terminal " .. cmd)
  end
  if title then
    vim.notify(title, vim.log.levels.INFO)
  end
end

local function current_file_or_notify()
  local f = vim.api.nvim_buf_get_name(0)
  if f == "" then
    vim.notify("Save the .rkt file first", vim.log.levels.WARN)
    return nil
  end
  return f
end

local function run_bsl_raco()
  local f = current_file_or_notify()
  if not f then
    return
  end
  vim.cmd("silent! write")
  update_modname(vim.api.nvim_get_current_buf())
  -- raco test == DrRacket Run: executes definitions + prints check-expect summary
  term_toggle("raco test " .. vim.fn.shellescape(f), "BSL: raco test (DrRacket Run)")
end

local function run_bsl_plain()
  local f = current_file_or_notify()
  if not f then
    return
  end
  vim.cmd("silent! write")
  update_modname(vim.api.nvim_get_current_buf())
  -- plain racket: prints bare-expression values, no test summary
  term_toggle("racket " .. vim.fn.shellescape(f), "BSL: racket run")
end

local function repl_bsl()
  -- Bare BSL interactions window. NOTE: like DrRacket, define belongs in the
  -- file; the REPL accepts expressions only (defines are rejected by BSL).
  term_toggle("racket -i -l lang/htdp-beginner-abbr", "BSL+List Abbrev interactions REPL")
end

-- User commands
vim.api.nvim_create_user_command("RacketRun", run_bsl_raco, { desc = "BSL: raco test (== DrRacket Run)" })
vim.api.nvim_create_user_command("RacketRunPlain", run_bsl_plain, { desc = "BSL: racket file (values only)" })
vim.api.nvim_create_user_command("RacketRepl", repl_bsl, { desc = "BSLA interactions REPL" })

-- Buffer-local keys for .rkt only (won't clash with LazyVim defaults)
vim.api.nvim_create_autocmd("FileType", {
  group = aug,
  pattern = "racket",
  callback = function(args)
    local opts = { buffer = args.buf, silent = true, desc = "" }
    local function map(lhs, rhs, desc)
      opts.desc = desc
      vim.keymap.set("n", lhs, rhs, opts)
    end
    map("<leader>r", run_bsl_raco, "BSL Run (raco test == DrRacket Run)")
    map("<leader>R", run_bsl_plain, "BSL Run plain (racket)")
    map("<leader>i", repl_bsl, "BSLA REPL (interactions)")
  end,
})

return { treesitter_spec }
