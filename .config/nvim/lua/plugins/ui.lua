return {
	{ "nvim-tree/nvim-web-devicons", lazy = true },

	{
		-- Symbol outline and "where am I" for the statusline (replaces tagbar,
		-- which needs ctags).
		"stevearc/aerial.nvim",
		event = { "BufReadPost", "BufNewFile" },
		cmd = { "AerialToggle", "AerialNavToggle" },
		dependencies = { "nvim-tree/nvim-web-devicons" },
		keys = { { "<leader>cs", "<cmd>AerialToggle<cr>", desc = "[C]ode [S]ymbol outline" } },
		opts = { backends = { "treesitter", "lsp", "markdown", "man" } },
	},

	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons", "stevearc/aerial.nvim" },
		opts = {
			options = { icons_enabled = true, theme = "auto" },
			tabline = { lualine_a = { "buffers" } },
			sections = {
				lualine_a = { "mode" },
				lualine_b = { "branch", "diff", "diagnostics" },
				lualine_c = { { "filename", path = 2 } },
				lualine_x = { "aerial", "encoding", "fileformat", "filetype" },
				lualine_y = { "progress" },
				lualine_z = { "location" },
			},
		},
	},

	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {
			spec = {
				{ "<leader>c", group = "[C]ode" },
				{ "<leader>d", group = "[D]ebug / [D]ocument" },
				{ "<leader>f", group = "[F]ind / [F]ormat" },
				{ "<leader>g", group = "[G]it" },
				{ "<leader>h", group = "Git [H]unk" },
				{ "<leader>k", group = "[K]ill diagnostics" },
				{ "<leader>p", group = "[P]owerShell" },
				{ "<leader>r", group = "[R]ename / [R]ust" },
				{ "<leader>s", group = "[S]earch" },
				{ "<leader>u", group = "Toggle" },
				{ "<leader>w", group = "[W]orkspace" },
				-- Comma is the secondary "navigation" leader
				{ ",", group = "navigation" },
				{ ",c", group = "[c]ode", mode = "x" },
			},
		},
	},

	{
		"lukas-reineke/indent-blankline.nvim",
		main = "ibl",
		event = { "BufReadPost", "BufNewFile" },
		opts = {
			indent = { char = "▏" },
			scope = { exclude = { language = { "python" } } },
		},
	},

	-- Syntax highlighting for log files
	{ "fei6409/log-highlight.nvim", opts = {} },
}
