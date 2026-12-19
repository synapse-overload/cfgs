return {
	{ "tpope/vim-fugitive", event = "VeryLazy", keys = { { "<leader>gB", "<cmd>Git<cr>", desc = "Fugitive status" } } },
	{ "tpope/vim-rhubarb", event = "VeryLazy", dependencies = { "tpope/vim-fugitive" } },

	{
		"lewis6991/gitsigns.nvim",
		event = { "BufReadPre", "BufNewFile" },
		opts = {
			current_line_blame = false,
			signs = {
				add = { text = "+" },
				change = { text = "~" },
				delete = { text = "_" },
				topdelete = { text = "‾" },
				changedelete = { text = "~" },
			},
			-- gitsigns' own per-buffer hook (hunk keymaps), unrelated to LSP.
			on_attach = function(buf)
				local gs = require("gitsigns")
				local function map(mode, lhs, rhs, desc, opts)
					vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { buf = buf, desc = desc }, opts or {}))
				end
				-- In diff mode ]c / [c keep their built-in meaning.
				local function hunk(key, direction)
					return function()
						if vim.wo.diff then
							return key
						end
						vim.schedule(function()
							gs.nav_hunk(direction)
						end)
						return "<Ignore>"
					end
				end
				map({ "n", "x" }, "]c", hunk("]c", "next"), "Next git hunk", { expr = true })
				map({ "n", "x" }, "[c", hunk("[c", "prev"), "Previous git hunk", { expr = true })
				map("n", "<leader>hp", gs.preview_hunk, "Preview git hunk")
				map("n", "<leader>gp", gs.preview_hunk, "Preview git hunk")
				map("n", "<leader>gr", gs.reset_hunk, "Reset git hunk")
				map("n", "<leader>gb", function()
					gs.blame_line({ full = true })
				end, "Blame line")
			end,
		},
	},

	{
		"sindrets/diffview.nvim",
		dependencies = { "nvim-lua/plenary.nvim" },
		cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
		keys = {
			{ "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Open Git diff" },
			{ "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Close Git diff" },
			{ "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File Git history" },
			{ "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "Repository Git history" },
		},
		opts = { enhanced_diff_hl = true },
	},

	{
		"NeogitOrg/neogit",
		dependencies = { "nvim-lua/plenary.nvim", "sindrets/diffview.nvim", "nvim-telescope/telescope.nvim" },
		cmd = "Neogit",
		keys = {
			{
				"<leader>gg",
				function()
					require("neogit").open()
				end,
				desc = "Open Neogit",
			},
		},
		opts = { integrations = { diffview = true, telescope = true } },
	},

	{
		"akinsho/git-conflict.nvim",
		version = "*",
		event = { "BufReadPost", "BufNewFile" },
		opts = { default_mappings = true, default_commands = true },
		keys = {
			{ "<leader>gco", "<cmd>GitConflictChooseOurs<cr>", desc = "Choose our conflict side" },
			{ "<leader>gct", "<cmd>GitConflictChooseTheirs<cr>", desc = "Choose their conflict side" },
			{ "<leader>gcb", "<cmd>GitConflictChooseBoth<cr>", desc = "Choose both conflict sides" },
		},
	},
}
