return {
	-- Detect indentation of existing files (replaces vim-sleuth)
	{ "NMAC427/guess-indent.nvim", event = { "BufReadPost", "BufNewFile" }, opts = {} },

	-- Neovim has gc / gcc built in; this adds gb / gbc and gco / gcO / gcA.
	{ "numToStr/Comment.nvim", event = "VeryLazy", opts = {} },

	{
		-- :Bclose -- delete a buffer without closing its window (used by ,q)
		"nvim-mini/mini.bufremove",
		cmd = "Bclose",
		config = function()
			vim.api.nvim_create_user_command("Bclose", function(args)
				require("mini.bufremove").delete(0, args.bang)
			end, { bang = true, desc = "Delete buffer, keep the window" })
		end,
	},

	{
		-- File explorer as a buffer; also replaces netrw for `nvim <dir>`.
		"stevearc/oil.nvim",
		lazy = false,
		dependencies = { "nvim-tree/nvim-web-devicons" },
		opts = {},
		keys = { { "-", "<cmd>Oil<cr>", desc = "Browse parent directory" } },
	},

	-- Sphinx / reStructuredText queries. Remove if you don't write Sphinx docs.
	{ "stsewd/sphinx.nvim", ft = "rst" },
}
