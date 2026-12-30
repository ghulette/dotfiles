-- Minimal nvim config: VS Code Dark+ theme, Telescope, treesitter
-- highlighting, nvim-tree sidebar, which-key hints, surround, and lean.nvim. No other
-- LSP, no completion.

vim.g.mapleader = " "
vim.g.maplocalleader = ","

-- Options (mostly AstroNvim's defaults, plus my overrides)
local opt = vim.opt
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.wrap = true
opt.linebreak = true -- wrap at word boundaries
opt.breakindent = true -- wrapped lines keep their indent
opt.spell = false
opt.cursorline = true
opt.clipboard = "unnamedplus" -- system clipboard
opt.mouse = "a"
opt.ignorecase = true
opt.smartcase = true
opt.expandtab = true
opt.tabstop = 2
opt.shiftwidth = 0 -- follow tabstop
opt.shiftround = true
opt.copyindent = true
opt.preserveindent = true
opt.splitbelow = true
opt.splitright = true
opt.undofile = true
opt.confirm = true -- ask to save instead of failing on :q
opt.virtualedit = "block"
opt.laststatus = 3 -- one statusline for all windows
opt.title = true
opt.timeoutlen = 500
opt.updatetime = 300
opt.winborder = "rounded"
opt.fillchars = { eob = " " }
opt.shortmess:append { s = true, I = true }
opt.writebackup = false

-- Hard-wrap markdown at 80 columns as you type (markdown's ftplugin already
-- includes "t" in formatoptions; it only needs a textwidth). gq uses it too.
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function(args)
    vim.opt_local.textwidth = 80
    -- Hide markup off the cursor line: [text](url) shows as just the link
    -- text (gx opens it), **bold** as bold. The cursor line shows all.
    vim.opt_local.conceallevel = 2
    -- ,c: toggle between hidden (2) and all markup shown (0)
    vim.keymap.set("n", "<LocalLeader>c", function()
      vim.wo.conceallevel = vim.wo.conceallevel == 0 and 2 or 0
    end, { buffer = args.buf, desc = "Toggle hidden markup" })
    -- ,p: save and preview in the browser via ~/.local/bin/mdview (macOS
    -- only). After that, each save re-renders the page, which reloads itself.
    if vim.fn.executable "mdview" == 1 then
      local function mdview(...)
        local cmd = { "mdview", ... }
        table.insert(cmd, vim.api.nvim_buf_get_name(args.buf))
        vim.system(cmd, { text = true }, function(r)
          if r.code ~= 0 then
            vim.schedule(function()
              vim.notify(vim.trim(r.stderr), vim.log.levels.ERROR)
            end)
          end
        end)
      end
      vim.keymap.set("n", "<LocalLeader>p", function()
        vim.cmd "silent update"
        mdview()
        if not vim.b[args.buf].mdview_live then
          vim.b[args.buf].mdview_live = true
          vim.api.nvim_create_autocmd("BufWritePost", {
            buffer = args.buf,
            callback = function()
              mdview "-n"
            end,
          })
        end
      end, { buffer = args.buf, desc = "Preview in browser" })
    end
  end,
})

-- Keymaps (the AstroNvim ones I use)
local map = vim.keymap.set
-- Move by screen line on wrapped lines, unless given a count
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, desc = "Move cursor down" })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, desc = "Move cursor up" })
-- Esc in normal mode also clears search highlighting (as Ctrl-L does)
map("n", "<Esc>", "<Cmd>nohlsearch<CR><Esc>", { desc = "Clear search highlight" })
map("n", "<Leader>w", "<Cmd>w<CR>", { desc = "Save" })
map("n", "<Leader>q", "<Cmd>confirm q<CR>", { desc = "Quit window" })
map("n", "<Leader>Q", "<Cmd>confirm qall<CR>", { desc = "Quit nvim" })
map("n", "<Leader>n", "<Cmd>enew<CR>", { desc = "New file" })
map("n", "<Leader>c", "<Cmd>confirm bdelete<CR>", { desc = "Close buffer" })
map("n", "<Leader>/", "gcc", { remap = true, desc = "Toggle comment" })
map("x", "<Leader>/", "gc", { remap = true, desc = "Toggle comment" })
-- ]b / [b (next/previous buffer) are built into nvim 0.11+

-- gd goes to the LSP definition in buffers with a server (e.g. Lean); grr,
-- gri, grt, and gO open Telescope pickers instead of the quickfix list. The
-- other LSP keys (K, grn, gra, grx) are nvim 0.11+ defaults.
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local function lmap(lhs, rhs, desc)
      map("n", lhs, rhs, { buffer = args.buf, desc = desc })
    end
    lmap("gd", vim.lsp.buf.definition, "Go to definition")
    -- <Cmd>Telescope ...<CR> (not require) so lazy.nvim loads Telescope on first use
    lmap("grr", "<Cmd>Telescope lsp_references<CR>", "References")
    lmap("gri", "<Cmd>Telescope lsp_implementations<CR>", "Implementations")
    lmap("grt", "<Cmd>Telescope lsp_type_definitions<CR>", "Type definition")
    lmap("gO", "<Cmd>Telescope lsp_document_symbols<CR>", "Document symbols")
  end,
})

-- Plugins, via lazy.nvim
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system { "git", "clone", "--filter=blob:none", "--branch=stable", "https://github.com/folke/lazy.nvim.git", lazypath }
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  {
    "Mofiqul/vscode.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      require("vscode").setup { style = "dark" } -- VS Code Dark+
      vim.cmd.colorscheme "vscode"
    end,
  },
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope",
    keys = {
      { "<Leader>ff", "<Cmd>Telescope find_files<CR>", desc = "Find files" },
      { "<Leader>fF", "<Cmd>Telescope find_files hidden=true no_ignore=true<CR>", desc = "Find all files" },
      { "<Leader>fw", "<Cmd>Telescope live_grep<CR>", desc = "Find words" },
      { "<Leader>fb", "<Cmd>Telescope buffers<CR>", desc = "Find buffers" },
      { "<Leader>fo", "<Cmd>Telescope oldfiles<CR>", desc = "Find old files" },
      { "<Leader>fh", "<Cmd>Telescope help_tags<CR>", desc = "Find help" },
      { "<Leader>fk", "<Cmd>Telescope keymaps<CR>", desc = "Find keymaps" },
      { "<Leader>fc", "<Cmd>Telescope commands<CR>", desc = "Find commands" },
      { "<Leader>fr", "<Cmd>Telescope resume<CR>", desc = "Resume last search" },
      { "<Leader>fd", "<Cmd>Telescope diagnostics bufnr=0<CR>", desc = "Find diagnostics (this file)" },
      { "<Leader>fD", "<Cmd>Telescope diagnostics<CR>", desc = "Find diagnostics (all open files)" },
    },
    opts = {},
  },
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      -- Parsers build with the tree-sitter CLI (cargo-installed on each machine)
      local ts = require "nvim-treesitter"
      ts.install {
        "bash", "java", "json", "lua", "markdown", "markdown_inline",
        "python", "rust", "toml", "vimdoc", "yaml",
      }
      -- Highlight each buffer with treesitter. If its language has no parser
      -- yet but nvim-treesitter supports it, build one first (in the
      -- background; the buffer uses regex highlighting until it's ready).
      local available
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          local lang = vim.treesitter.language.get_lang(args.match)
          if not lang then return end
          if vim.treesitter.language.add(lang) then
            vim.treesitter.start(args.buf, lang)
            return
          end
          available = available or ts.get_available()
          if not vim.list_contains(available, lang) then return end
          ts.install(lang):await(vim.schedule_wrap(function(err)
            if not err and vim.api.nvim_buf_is_valid(args.buf) then
              pcall(vim.treesitter.start, args.buf, lang)
            end
          end))
        end,
      })
    end,
  },
  {
    -- Lean 4: LSP (via `lake serve`), infoview, unicode abbreviations (\to, \forall, ...)
    "Julian/lean.nvim",
    event = { "BufReadPre *.lean", "BufNewFile *.lean" },
    dependencies = { "nvim-telescope/telescope.nvim" }, -- Lean pickers, :Telescope loogle
    -- lean.nvim has no setup(); it reads vim.g.lean_config, so set it before load.
    init = function()
      vim.g.lean_config = {
        mappings = true, -- suggested <LocalLeader> mappings (e.g. ,i toggles the infoview)
      }
      -- Start ProofWidgets HTML displays folded: Veil's are custom web
      -- components that nvim can only dump as raw data, and they push the
      -- text messages off screen. <CR> on "▶ HTML Display" opens one. These
      -- shadow lean.nvim's own modules of the same name (same code, plus
      -- open = false), so recheck them if lean.nvim changes these widgets.
      for _, name in ipairs { "HtmlDisplay", "HtmlDisplayPanel" } do
        package.preload["lean.widgets.ProofWidgets." .. name] = function()
          local Element = require("lean.tui").Element
          local Html = require "proofwidgets.html"
          return function(ctx, props)
            return Element:foldable {
              title = Element.title "HTML Display",
              body = { Html(props.html, ctx) },
              gap = 1,
              open = false,
            }
          end
        end
      end
    end,
  },
  {
    -- File tree sidebar (icons need a Nerd Font)
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = { "NvimTreeToggle", "NvimTreeFindFileToggle", "NvimTreeFocus" },
    keys = {
      { "<Leader>e", "<Cmd>NvimTreeToggle<CR>", desc = "Toggle file tree" },
      { "<Leader>E", "<Cmd>NvimTreeFindFileToggle<CR>", desc = "Reveal file in tree" },
      {
        -- AstroNvim-style: jump into the tree, or back to the previous window if already there
        "<Leader>o",
        function()
          if vim.bo.filetype == "NvimTree" then
            vim.cmd.wincmd "p"
          else
            vim.cmd.NvimTreeFocus()
          end
        end,
        desc = "Toggle file tree focus",
      },
    },
    opts = {
      filters = { custom = { "^\\.git$" } }, -- hide .git/ but keep other dotfiles (like VS Code)
    },
  },
  {
    -- Surround: ysiw) wraps a word in (), ds( deletes, cs([ changes, S) in visual
    "kylechui/nvim-surround",
    event = "VeryLazy",
    opts = {},
  },
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      spec = { { "<Leader>f", group = "Find" } },
    },
  },
}, {
  install = { colorscheme = { "vscode", "habamax" } },
  rocks = { enabled = false },
})
