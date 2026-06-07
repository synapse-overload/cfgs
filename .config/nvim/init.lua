vim.g.mapleader = " "
vim.g.maplocalleader = " "

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable", -- latest stable release
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
	-- Sphinx/reStructuredText docs helper. Unrelated to Rust/C++/Go — safe to remove
	-- if you don't author Sphinx documentation.
	"stsewd/sphinx.nvim",
	{ "nvim-tree/nvim-web-devicons", lazy = true },
	"tpope/vim-fugitive",
	"tpope/vim-rhubarb",
	"tpope/vim-sleuth",
	{
		-- Lua language-server enhancements for editing this config (replaces the
		-- deprecated neodev.nvim). Pure-Lua, loads only in Lua buffers.
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
			},
		},
	},
	{
		"preservim/tagbar",
	},
	{
		-- Pinned to the v8 line: that is the last series supporting Neovim 0.11.
		-- (current/main requires Neovim 0.12+.)
		"mrcjkb/rustaceanvim",
		version = "^8",
		lazy = false,
	},
	{
		"williamboman/mason.nvim",
		config = function()
			require("mason").setup({})
		end,
		lazy = false,
	},
	-- Please make sure conform is loaded AFTER mason
	{
		"stevearc/conform.nvim",
		lazy = false,
		config = function()
			require("conform").setup({
				formatters_by_ft = {
					lua = { "stylua" },
					-- Conform will run multiple formatters sequentially
					python = { "black", "isort" },
					-- Use a sub-list to run only the first available formatter
					javascript = { "prettierd", "prettier" },
					yaml = { "yamlfmt" },
					sh = { "shfmt" },
					zsh = { "shfmt" },
					json = { "fixjson" },
					c = { "clang-format" },
					cpp = { "clang-format" },
					go = { "goimports", "gofmt" },
				},
			})

			require("conform").formatters.shfmt = {
				prepend_args = { "-i", "2" },
				-- The base args are { "-filename", "$FILENAME" } so the final args will be
				-- { "-i", "2", "-filename", "$FILENAME" }
			}
			-- prepend_args can be a function, just like args
			-- require("conform").formatters.shfmt = {
			-- 	prepend_args = function(self, ctx)
			-- 		return { "-i", "2" }
			-- 	end,
			-- }

			vim.api.nvim_create_user_command("Format", function(args)
				local range = nil
				if args.count ~= -1 then
					local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
					range = {
						start = { args.line1, 0 },
						["end"] = { args.line2, end_line:len() },
					}
				end
				require("conform").format({ async = true, lsp_fallback = true, range = range })
			end, { range = true })
		end,
	},
	{
		"williamboman/mason-lspconfig.nvim",
		lazy = false,
		dependencies = {
			"williamboman/mason.nvim",
		},
		opts = {
			-- Auto-install the servers we configure (clangd uses the system binary).
			ensure_installed = { "bashls", "lua_ls", "pyright", "gopls" },
			-- On 0.11 mason-lspconfig auto-enables installed servers via vim.lsp.enable.
			-- Exclude rust_analyzer so it never double-starts alongside rustaceanvim.
			automatic_enable = { exclude = { "rust_analyzer" } },
		},
	},
	-- Please make sure mason-conform is loaded AFTER mason and conform
	{
		"zapling/mason-conform.nvim",
		config = function()
			require("mason-conform").setup()
		end,
	},
	"mfussenegger/nvim-lint",
	{
		"neovim/nvim-lspconfig",
		-- Wrong config
		-- opts = {
		-- 	setup = {
		-- 		rust_analyzer = function()
		-- 			return true
		-- 		end,
		-- 	},
		-- },
	},
	"rshkarin/mason-nvim-lint",
	{
		"neovim/nvim-lspconfig",
		dependencies = {
			"williamboman/mason.nvim",
			"williamboman/mason-lspconfig.nvim",
			{ "j-hui/fidget.nvim", tag = "legacy", opts = {} },
			"folke/lazydev.nvim",
		},
		config = function()
			require("mason-nvim-lint").setup({
				ensure_installed = {
					"shellcheck",
				},
				automatic_installation = false,
				quiet_mode = false,
			})
		end,
	},
	{
		"hrsh7th/nvim-cmp",
		dependencies = {
			"L3MON4D3/LuaSnip",
			"saadparwaiz1/cmp_luasnip",
			"hrsh7th/cmp-nvim-lsp",
			"rafamadriz/friendly-snippets",
		},
	},
	{
		"folke/which-key.nvim",
		opts = {},
		config = function()
			local wk = require("which-key")
			wk.add({
				{ "<leader>c", group = "[C]ode" },
				{ "<leader>d", group = "[D]ocument" },
				{ "<leader>g", group = "[G]it" },
				{ "<leader>h", group = "More git" },
				{ "<leader>r", group = "[R]ename" },
				{ "<leader>s", group = "[S]earch" },
				{ "<leader>w", group = "[W]orkspace" },
				{ "<leader>k", group = "[K]ill" },
				{ "<leader>f", group = "[f]iddle" },
				-- Comma is the secondary "navigation" leader (Space is the primary leader)
				{ ",", group = "navigation" },
				{ ",c", group = "[c]ode" },
			})
		end,
	},
	{
		"lewis6991/gitsigns.nvim",
		opts = {
			signs = {
				add = { text = "+" },
				change = { text = "~" },
				delete = { text = "_" },
				topdelete = { text = "‾" },
				changedelete = { text = "~" },
			},
			on_attach = function(bufnr)
				vim.keymap.set(
					"n",
					"<leader>hp",
					require("gitsigns").preview_hunk,
					{ buffer = bufnr, desc = "Preview git hunk" }
				)
				local gs = package.loaded.gitsigns
				vim.keymap.set({ "n", "v" }, "]c", function()
					if vim.wo.diff then
						return "]c"
					end
					vim.schedule(function()
						gs.next_hunk()
					end)
					return "<Ignore>"
				end, { expr = true, buffer = bufnr, desc = "Jump to next hunk" })
				vim.keymap.set({ "n", "v" }, "[c", function()
					if vim.wo.diff then
						return "[c"
					end
					vim.schedule(function()
						gs.prev_hunk()
					end)
					return "<Ignore>"
				end, { expr = true, buffer = bufnr, desc = "Jump to previous hunk" })
			end,
		},
	},
	{
		"chrismccord/bclose.vim",
	},
	{
		"rebelot/kanagawa.nvim",
		lazy = false,
		config = function()
			require("kanagawa").setup({
				compile = false, -- enable compiling the colorscheme
				undercurl = true, -- enable undercurls
				commentStyle = { italic = true },
				functionStyle = {},
				keywordStyle = { italic = true },
				statementStyle = { bold = true },
				typeStyle = {},
				transparent = false, -- do not set background color
				dimInactive = false, -- dim inactive window `:h hl-NormalNC`
				terminalColors = true, -- define vim.g.terminal_color_{0,17}
				colors = { -- add/modify theme and palette colors
					palette = {},
					theme = { wave = {}, lotus = {}, dragon = {}, all = {} },
				},
				overrides = function(_) -- add/modify highlights
					return {}
				end,
				theme = "wave", -- Load "wave" theme when 'background' option is not set
				background = { -- map the value of 'background' option to a theme
					dark = "wave", -- try "dragon" !
					light = "lotus",
				},
			})

			-- setup must be called before loading
			-- vim.cmd("colorscheme kanagawa")
		end,
	},
	{
		-- Set lualine as atatusline
		"nvim-lualine/lualine.nvim",
		-- See `:help lualine.txt`
		opts = {
			options = {
				icons_enabled = true,
				theme = "auto",
				-- component_separators = '|',
				-- section_separators = '',
			},
			tabline = {
				lualine_a = { "buffers" },
			},
			sections = {
				lualine_a = { "mode" },
				lualine_b = { "branch", "diff", "diagnostics" },
				lualine_c = { { "filename", path = 2 } },
				lualine_x = { "%{tagbar#currenttag('[%s] ','')}", "encoding", "fileformat", "filetype" },
				lualine_y = { "progress" },
				lualine_z = { "location" },
			},
		},
	},
	{
		"lukas-reineke/indent-blankline.nvim",
		main = "ibl",
		opts = {
			indent = { char = "▏" },
			scope = { exclude = { language = { "python" } } },
		},
	},
	{ "numToStr/Comment.nvim", opts = {} },
	{
		"nvim-telescope/telescope-fzf-native.nvim",
		build = "make",
		cond = function()
			return vim.fn.executable("make") == 1
		end,
	},
	{
		"nvim-telescope/telescope.nvim",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-telescope/telescope-live-grep-args.nvim",
			"nvim-telescope/telescope-fzf-native.nvim",
		},
	},
	{
		"nvim-treesitter/nvim-treesitter",
		dependencies = {
			"nvim-treesitter/nvim-treesitter-textobjects",
		},
		build = ":TSUpdate",
	},
	{
		"theHamsta/nvim-dap-virtual-text",
		event = "VeryLazy",
		config = function()
			require("nvim-dap-virtual-text").setup({})
		end,
	},
	{
		"rcarriga/nvim-dap-ui",
		dependencies = {
			"mfussenegger/nvim-dap",
			"nvim-neotest/nvim-nio",
		},
		event = "VeryLazy",
		config = function()
			local dap = require("dap")
			local dapui = require("dapui")
			dapui.setup()
			dap.listeners.after.event_initialized["dapui_config"] = function()
				dapui.open()
			end
			dap.listeners.before.event_terminated["dapui_config"] = function()
				dapui.close()
			end
			dap.listeners.before.event_exited["dapui_config"] = function()
				dapui.close()
			end
		end,
	},
	{
		"jay-babu/mason-nvim-dap.nvim",
		event = "VeryLazy",
		dependencies = {
			"williamboman/mason.nvim",
			"mfussenegger/nvim-dap",
		},
		opts = {
			-- Install the codelldb adapter (best-in-class for Rust/C/C++ on Linux/WSL2).
			ensure_installed = { "codelldb" },
			handlers = {},
		},
	},
	{ "mfussenegger/nvim-dap" },
	{
		"fei6409/log-highlight.nvim",
		config = function()
			require("log-highlight").setup({})
		end,
	},
})

-- [[ Setting options ]]
-- See `:help vim.o`
-- NOTE: You can change these options as you wish!

-- Set highlight on search
vim.o.hlsearch = true

-- Make line numbers default
vim.wo.number = true

-- Enable mouse mode
vim.o.mouse = ""

-- tab stuff
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.smarttab = true
vim.o.expandtab = true
vim.o.softtabstop = 4

-- Sync clipboard between OS and Neovim.
--  Remove this option if you want your OS clipboard to remain independent.
--  See `:help 'clipboard'`
vim.o.clipboard = "unnamedplus"

-- Enable break indent
vim.o.breakindent = true

-- Save undo history
vim.o.undofile = true

-- Case-insensitive searching UNLESS \C or capital in search
vim.o.ignorecase = true
-- vim.o.smartcase = true

-- Keep signcolumn on by default
vim.wo.signcolumn = "yes"

-- Decrease update time
vim.o.updatetime = 1000
vim.o.timeoutlen = 500

-- Set completeopt to have a better completion experience
vim.o.completeopt = "menuone,noinsert,noselect"

-- NOTE: You should make sure your terminal supports this
vim.o.termguicolors = true

-- [[ Basic Keymaps ]]

-- Keymaps for better default experience
-- See `:help vim.keymap.set()`
vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true })

-- Remap for dealing with word wrap
vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- [[ Highlight on yank ]]
-- See `:help vim.highlight.on_yank()`
local highlight_group = vim.api.nvim_create_augroup("YankHighlight", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
	callback = function()
		vim.highlight.on_yank()
	end,
	group = highlight_group,
	pattern = "*",
})

-- [[ Configure Telescope ]]
-- See `:help telescope` and `:help telescope.setup()`
require("telescope").setup({
	defaults = {
		initial_mode = "insert",
		wrap_results = true,
		path_display = {
			shorten = {
				len = 2,
				exclude = { -2, -1 },
			},
		},
		dynamic_preview_title = true,
		mappings = {
			i = {
				["<C-u>"] = false,
				["<C-d>"] = require("telescope.actions").delete_buffer,
			},
			n = {
				["<C-d>"] = require("telescope.actions").delete_buffer,
			},
		},
	},
})

-- Enable telescope fzf native, if installed
pcall(require("telescope").load_extension, "fzf")

-- See `:help telescope.builtin`
vim.keymap.set("n", "<leader>?", require("telescope.builtin").oldfiles, { desc = "[?] Find recently opened files" })
vim.keymap.set("n", "<leader><space>", require("telescope.builtin").buffers, { desc = "[ ] Find existing buffers" })
vim.keymap.set("n", "<leader>/", function()
	-- You can pass additional configuration to telescope to change theme, layout, etc.
	require("telescope.builtin").current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
		winblend = 10,
		previewer = false,
	}))
end, { desc = "[/] Fuzzily search in current buffer" })

vim.keymap.set("n", "<leader>gf", require("telescope.builtin").git_files, { desc = "Search [G]it [F]iles" })
vim.keymap.set("n", "<leader>sf", require("telescope.builtin").find_files, { desc = "[S]earch [F]iles" })
vim.keymap.set("n", "<C-p>", require("telescope.builtin").find_files, { desc = "[S]earch [F]iles" })
vim.keymap.set("n", "<leader>sh", require("telescope.builtin").help_tags, { desc = "[S]earch [H]elp" })
vim.keymap.set("n", "<leader>sw", require("telescope.builtin").grep_string, { desc = "[S]earch current [W]ord" })
vim.keymap.set("n", "<leader>sg", require("telescope.builtin").live_grep, { desc = "[S]earch by [G]rep" })
vim.keymap.set("n", "<leader>sd", require("telescope.builtin").diagnostics, { desc = "[S]earch [D]iagnostics" })
vim.keymap.set("n", "<leader>sr", require("telescope.builtin").resume, { desc = "[S]earch [R]esume" })
vim.keymap.set("n", "<leader>kd", vim.diagnostic.hide, { desc = "[K]ill diagnostics" })
vim.keymap.set("n", "<leader>ks", vim.diagnostic.show, { desc = "[K]ill diagnostics stop" })
vim.keymap.set("n", "<leader>ke", vim.diagnostic.enable, { desc = "[K]ill diagnostics forever disable" })
vim.keymap.set("n", "<leader>kf", function()
	vim.diagnostic.enable(false)
end, { desc = "[K]ill diagnostics forever" })
vim.keymap.set("n", ",q", ":Bclose <CR>", { desc = "[B]uffer del" })
vim.keymap.set("n", ",l", ":bnext <CR>", { desc = "[B]uffer next" })
vim.keymap.set("n", ",h", ":bprev<CR>", { desc = "[B]uffer previous" })
-- Comma is repurposed as the navigation leader, which shadows its native
-- "repeat last f/t/F/T backwards" motion. Restore it on backslash.
vim.keymap.set({ "n", "x", "o" }, "\\", ",", { desc = "Repeat f/t/F/T backwards" })
-- [[ Configure Treesitter ]]
-- See `:help nvim-treesitter`
-- Defer Treesitter setup after first render to improve startup time of 'nvim {filename}'
vim.defer_fn(function()
	require("nvim-treesitter.configs").setup({
		-- Add languages to be installed here that you want installed for treesitter
		ensure_installed = {
			"c",
			"cpp",
			"go",
			"lua",
			"python",
			"rust",
			"tsx",
			"javascript",
			"typescript",
			"vimdoc",
			"vim",
			"bash",
			"markdown",
		},

		-- Autoinstall languages that are not installed. Defaults to false (but you can change for yourself!)
		auto_install = false,

		highlight = { enable = true },
		indent = { enable = false },
		incremental_selection = {
			enable = true,
			keymaps = {
				init_selection = "<c-space>",
				node_incremental = "<c-space>",
				scope_incremental = "<c-s>",
				node_decremental = "<M-space>",
			},
		},
		textobjects = {
			select = {
				enable = true,
				lookahead = true, -- Automatically jump forward to textobj, similar to targets.vim
				keymaps = {
					-- You can use the capture groups defined in textobjects.scm
					["aa"] = "@parameter.outer",
					["ia"] = "@parameter.inner",
					["af"] = "@function.outer",
					["if"] = "@function.inner",
					["ac"] = "@class.outer",
					["ic"] = "@class.inner",
				},
			},
			move = {
				enable = true,
				set_jumps = true, -- whether to set jumps in the jumplist
				goto_next_start = {
					["]m"] = "@function.outer",
					["]]"] = "@class.outer",
				},
				goto_next_end = {
					["]M"] = "@function.outer",
					["]["] = "@class.outer",
				},
				goto_previous_start = {
					["[m"] = "@function.outer",
					["[["] = "@class.outer",
				},
				goto_previous_end = {
					["[M"] = "@function.outer",
					["[]"] = "@class.outer",
				},
			},
			swap = {
				enable = true,
				swap_next = {
					["<leader>a"] = "@parameter.inner",
				},
				swap_previous = {
					["<leader>A"] = "@parameter.inner",
				},
			},
		},
		modules = {},
		sync_install = true,
		ignore_install = {},
	})
end, 0)

-- Diagnostic keymaps
vim.keymap.set("n", "[d", vim.diagnostic.goto_prev, { desc = "Go to previous diagnostic message" })
vim.keymap.set("n", "]d", vim.diagnostic.goto_next, { desc = "Go to next diagnostic message" })
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Open floating diagnostic message" })
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostics list" })

-- [[ Configure LSP ]]
-- LSP keymaps are set by the `LspAttach` autocommand further below, which fires
-- for every client (including rustaceanvim). See `:help LspAttach`.

-- [[ Configure nvim-cmp ]]
-- See `:help cmp`
local cmp = require("cmp")
local luasnip = require("luasnip")
require("luasnip.loaders.from_vscode").lazy_load()
luasnip.config.setup({})

cmp.setup({
	snippet = {
		expand = function(args)
			luasnip.lsp_expand(args.body)
		end,
	},
	mapping = cmp.mapping.preset.insert({
		["<C-n>"] = cmp.mapping.select_next_item(),
		["<C-p>"] = cmp.mapping.select_prev_item(),
		["<C-d>"] = cmp.mapping.scroll_docs(-4),
		["<C-f>"] = cmp.mapping.scroll_docs(4),
		["<C-Space>"] = cmp.mapping.complete({}),
		["<CR>"] = cmp.mapping.confirm({
			behavior = cmp.ConfirmBehavior.Replace,
			select = false,
		}),
		["<Tab>"] = cmp.mapping(function(fallback)
			if cmp.visible() then
				cmp.select_next_item()
			elseif luasnip.expand_or_locally_jumpable() then
				luasnip.expand_or_jump()
			else
				fallback()
			end
		end, { "i", "s" }),
		["<S-Tab>"] = cmp.mapping(function(fallback)
			if cmp.visible() then
				cmp.select_prev_item()
			elseif luasnip.locally_jumpable(-1) then
				luasnip.jump(-1)
			else
				fallback()
			end
		end, { "i", "s" }),
	}),
	sources = {
		{ name = "nvim_lsp" },
		{ name = "luasnip" },
	},
})
-- [[ Configure DAP (debugging) for C/C++ via codelldb ]]
-- codelldb is installed by mason-nvim-dap (ensure_installed above). rustaceanvim
-- discovers codelldb automatically, so Rust uses `:RustLsp debuggables` instead of
-- the configurations defined here.
do
	local dap = require("dap")
	local mason_registry = require("mason-registry")

	-- Resolve the codelldb binary that Mason installed.
	local function codelldb_path()
		local ok, pkg = pcall(mason_registry.get_package, "codelldb")
		if not ok then
			return "codelldb"
		end
		return pkg:get_install_path() .. "/extension/adapter/codelldb"
	end

	dap.adapters.codelldb = {
		type = "server",
		port = "${port}",
		executable = {
			command = codelldb_path(),
			args = { "--port", "${port}" },
		},
	}

	dap.configurations.cpp = {
		{
			name = "Launch (codelldb)",
			type = "codelldb",
			request = "launch",
			program = function()
				return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
			end,
			cwd = "${workspaceFolder}",
			stopOnEntry = false,
			args = {},
		},
		{
			-- If you get "Operation not permitted", relax ptrace_scope:
			--   echo 0 | sudo tee /proc/sys/kernel/yama/ptrace_scope
			name = "Attach to process (codelldb)",
			type = "codelldb",
			request = "attach",
			pid = require("dap.utils").pick_process,
			args = {},
		},
	}
	dap.configurations.c = dap.configurations.cpp
end

-- ---------------------Mason-lspconfig--------------------------------------------------
-- This needs to be executed AFTER nvim-cmp setup
-- Enable the following language servers
--  Feel free to add/remove any LSPs that you want here. They will automatically be installed.
--
--  Add any additional override configuration in the following tables. They will be passed to
--  the `settings` field of the server config. You must look up that documentation yourself.

-- nvim-cmp supports additional completion capabilities, so broadcast that to servers
-- Remove the telescope_on_attach function and the vim.lsp.config("*", {...}) call
-- Replace with this LspAttach autocommand

-- LSP Attachment and Keybindings
vim.api.nvim_create_autocmd('LspAttach', {
  desc = 'LSP actions and keybindings',
  callback = function(event)
    local bufnr = event.buf
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    
    -- vim.print("LSP attached! Client:", client.name, "Buffer:", bufnr)
    
    local nmap = function(keys, func, desc)
      if desc then
        desc = "LSP: " .. desc
      end
      vim.keymap.set("n", keys, func, { buffer = bufnr, desc = desc })
    end

    nmap("<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")
    nmap("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction")
    nmap("gd", require("telescope.builtin").lsp_definitions, "[G]oto [D]efinition")
    nmap("gr", require("telescope.builtin").lsp_references, "[G]oto [R]eferences")
    nmap("gI", require("telescope.builtin").lsp_implementations, "[G]oto [I]mplementation")
    nmap("<leader>D", require("telescope.builtin").lsp_type_definitions, "Type [D]efinition")
    nmap("<leader>ds", require("telescope.builtin").lsp_document_symbols, "[D]ocument [S]ymbols")
    nmap("<leader>ws", require("telescope.builtin").lsp_dynamic_workspace_symbols, "[W]orkspace [S]ymbols")
    nmap("K", vim.lsp.buf.hover, "Hover Documentation")
    nmap("<C-k>", vim.lsp.buf.signature_help, "Signature Documentation")
    nmap("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
    nmap("<leader>wa", vim.lsp.buf.add_workspace_folder, "[W]orkspace [A]dd Folder")
    nmap("<leader>wr", vim.lsp.buf.remove_workspace_folder, "[W]orkspace [R]emove Folder")
    nmap("<leader>wl", function()
      vim.print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
    end, "[W]orkspace [L]ist Folders")
    
    vim.keymap.set("v", ",cf", vim.lsp.buf.format, { buffer = bufnr, desc = "Format with LSP" })
    
    -- vim.print("LSP keymaps setup complete for buffer", bufnr, "with client", client.name)
  end,
})

-- nvim-cmp advertises extra completion capabilities; broadcast them to every server.
local capabilities = vim.lsp.protocol.make_client_capabilities()
capabilities = require("cmp_nvim_lsp").default_capabilities(capabilities)

-- Per-server overrides. The key is the server name used by `vim.lsp.config`/`vim.lsp.enable`.
-- NOTE: Rust is intentionally absent here — rustaceanvim owns rust-analyzer and starts
-- it itself; adding rust_analyzer here would create a duplicate LSP client.
local server_configs = {
  bashls = {},

  lua_ls = {
    settings = {
      Lua = {
        diagnostics = { globals = { "vim" } },
        workspace = {
          library = vim.api.nvim_get_runtime_file("", true),
          checkThirdParty = false,
        },
      },
    },
  },

  pyright = {
    settings = {
      python = {
        analysis = {
          typeCheckingMode = "basic",
          autoSearchPaths = true,
          useLibraryCodeForTypes = true,
        },
      },
    },
  },

  -- Go (gopls). Requires the Go toolchain + gopls binary installed (see README/notes).
  gopls = {
    settings = {
      gopls = {
        analyses = { unusedparams = true },
        staticcheck = true,
        gofumpt = true,
      },
    },
  },

  clangd = {
    -- clangd's default filetypes (c, cpp, objc, objcpp, cuda, proto) are correct;
    -- header files inherit the c/cpp filetype, so no override is needed.
    -- utf-16 offset encoding avoids the "multiple offset encodings" warning when
    -- clangd shares a buffer with another client.
    capabilities = vim.tbl_deep_extend("force", {}, capabilities, { offsetEncoding = { "utf-16" } }),
    cmd = {
      "clangd",
      "--background-index",
      "--clang-tidy",
      "--completion-style=detailed",
      "--header-insertion=iwyu",
      "--function-arg-placeholders",
      "--fallback-style=llvm",
      "--all-scopes-completion",
      "--header-insertion-decorators",
      "--limit-references=0",
      -- Trust the GCC / ccache drivers used in compile_commands.json so clangd
      -- picks up the right system include paths for C++20.
      "--query-driver=/usr/bin/g++,/usr/bin/gcc,/usr/lib64/ccache/*",
    },
  },
}

-- Configure and enable each server once (mason.setup already ran in the plugin spec).
for server_name, config in pairs(server_configs) do
  if config.capabilities == nil then
    config.capabilities = capabilities
  end
  vim.lsp.config(server_name, config)
  vim.lsp.enable(server_name)
end

vim.keymap.set("n", "<F5>", function()
	require("dap").continue()
end)
vim.keymap.set("n", "<F10>", function()
	require("dap").step_over()
end)
vim.keymap.set("n", "<S-F11>", function()
	require("dap").step_into()
end)
vim.keymap.set("n", "<S-F12>", function()
	require("dap").step_out()
end)
vim.keymap.set("n", "<F9>", function()
	require("dap").toggle_breakpoint()
end)
-- The line beneath this is called `modeline`. See `:help modeline`
-- vim: ts=2 sts=2 sw=2 et

vim.opt.equalalways = false
vim.opt.wrap = true
vim.keymap.set("t", "<Esc>", "<C-\\><C-n>", { desc = "Escape terminal mode" })

vim.cmd([[
  packadd termdebug
  au User TermdebugStartPost vertical resize 50
  let g:termdebug_wide=1
]])

-- vim.keymap.set("n", "<leader>fg", ":lua require('telescope').extensions.live_grep_args.live_grep_args()<CR>")

vim.keymap.set("n", "<leader>fg", function()
	require("telescope").extensions.live_grep_args.live_grep_args()
end, { desc = "[g]rep params" })

if vim.lsp.inlay_hint then
	vim.keymap.set("n", "<leader>uh", function()
		vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
	end, { desc = "Toggle Inlay Hints" })
end

-- vim.cmd("colorscheme tokyonight-moon")
vim.cmd("colorscheme kanagawa")

vim.g.rustaceanvim = {
	-- LSP keymaps are applied by the shared `LspAttach` autocommand above (no
	-- per-server on_attach needed). rust-analyzer is started by rustaceanvim itself.
	server = {
		default_settings = {
			["rust-analyzer"] = {},
		},
	},
	-- DAP integration uses the codelldb adapter configured above.
	dap = {},
}
