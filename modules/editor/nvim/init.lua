-- Prasanna OS — Neovim starter. Small on purpose: read it top to bottom in 5 minutes.
-- Leader is Space. Press Space and wait to see every mapping (which-key).

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- ── Options ─────────────────────────────────────────────────────────────────
local o = vim.opt
o.number = true
o.relativenumber = true
o.mouse = "a"
o.clipboard = "unnamedplus"      -- share the Wayland clipboard (wl-clipboard)
o.ignorecase = true
o.smartcase = true
o.undofile = true
o.signcolumn = "yes"
o.cursorline = true
o.termguicolors = true
o.splitright = true
o.splitbelow = true
o.scrolloff = 8
o.updatetime = 250
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.laststatus = 3
o.showmode = false

-- ── Keys ─────────────────────────────────────────────────────────────────────
local map = vim.keymap.set
map("n", "<Esc>", "<cmd>nohlsearch<CR>")
map("n", "<leader>w", "<cmd>write<CR>", { desc = "Save" })
map("n", "<leader>q", "<cmd>quit<CR>", { desc = "Quit" })
map("n", "<C-h>", "<C-w>h"); map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k"); map("n", "<C-l>", "<C-w>l")
map("v", "<", "<gv"); map("v", ">", ">gv")

-- Briefly highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", { callback = function() vim.hl.on_yank() end })

-- ── Plugins (lazy.nvim bootstraps itself) ───────────────────────────────────
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

-- Wallpaper colours: read the palette the theme engine wrote
local function palette()
  local f = io.open((os.getenv("XDG_STATE_HOME") or (os.getenv("HOME") .. "/.local/state"))
    .. "/prasanna/colors.json")
  if not f then return nil end
  local ok, c = pcall(vim.json.decode, f:read("*a")); f:close()
  return ok and c or nil
end

require("lazy").setup({
  -- mini.nvim: statusline, surround, pairs, comments, file explorer, colours
  { "echasnovski/mini.nvim", version = false, lazy = false, priority = 1000, config = function()
      local c = palette()
      if c then
        local base16 = require("mini.base16")
        local p = base16.mini_palette(c.surface, c.on_surface, 60)
        p.base0D = c.primary          -- functions / accents follow the wallpaper
        p.base0E = c.tertiary
        p.base02 = c.surface_container_high
        base16.setup({ palette = p, use_cterm = true })
      else
        vim.cmd.colorscheme("habamax")
      end
      require("mini.statusline").setup()
      require("mini.surround").setup()
      require("mini.pairs").setup()
      require("mini.icons").setup()
      require("mini.files").setup()
      map("n", "<leader>e", function() require("mini.files").open(vim.api.nvim_buf_get_name(0)) end, { desc = "Files" })
    end },

  { "folke/which-key.nvim", event = "VeryLazy", opts = { preset = "modern" },
    keys = { { "<leader>?", function() require("which-key").show({ global = false }) end, desc = "Keys" } } },

  { "nvim-telescope/telescope.nvim", branch = "0.1.x", dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope",
    keys = {
      { "<leader>f", "<cmd>Telescope find_files hidden=true<CR>", desc = "Find file" },
      { "<leader>/", "<cmd>Telescope live_grep<CR>", desc = "Search text" },
      { "<leader>b", "<cmd>Telescope buffers<CR>", desc = "Buffers" },
      { "<leader>r", "<cmd>Telescope oldfiles<CR>", desc = "Recent files" },
    } },

  -- The rewritten plugin (branch main): parsers are built with the tree-sitter command
  { "nvim-treesitter/nvim-treesitter", branch = "main", build = ":TSUpdate", lazy = false,
    config = function()
      local ts = require("nvim-treesitter")
      -- An older checkout has no install(); run :Lazy update once to switch it
      if ts.install and vim.fn.executable("tree-sitter") == 1 then
        ts.install({ "bash", "lua", "python", "javascript", "typescript", "json", "toml",
          "yaml", "markdown", "java", "c", "cpp" })
      end
      vim.api.nvim_create_autocmd("FileType", { callback = function(ev)
        if pcall(vim.treesitter.start, ev.buf) and ts.indentexpr then
          vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end })
    end },

  { "lewis6991/gitsigns.nvim", event = "BufReadPre", opts = {} },

  -- Completion + LSP: :Mason to install language servers (pyright, ts_ls, …)
  { "saghen/blink.cmp", version = "1.*", event = "InsertEnter",
    opts = { keymap = { preset = "default" }, completion = { documentation = { auto_show = true } } } },
  { "mason-org/mason.nvim", cmd = "Mason", opts = {} },
  { "mason-org/mason-lspconfig.nvim", event = "BufReadPre",
    dependencies = { "mason-org/mason.nvim", "neovim/nvim-lspconfig" }, opts = {} },
}, { ui = { border = "rounded" }, checker = { enabled = false }, change_detection = { notify = false } })

-- LSP keys (active once a server attaches)
vim.api.nvim_create_autocmd("LspAttach", { callback = function(ev)
  local b = { buffer = ev.buf }
  map("n", "gd", vim.lsp.buf.definition, b)
  map("n", "<leader>a", vim.lsp.buf.code_action, vim.tbl_extend("force", b, { desc = "Code action" }))
  map("n", "<leader>n", vim.lsp.buf.rename, vim.tbl_extend("force", b, { desc = "Rename" }))
  map("n", "<leader>d", vim.diagnostic.open_float, vim.tbl_extend("force", b, { desc = "Diagnostic" }))
end })
