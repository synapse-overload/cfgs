return {
	{ "nvim-tree/nvim-web-devicons", lazy = true },

	{
		-- Ctags sidebar; also feeds the "current tag" lualine component below,
		-- so it stays eager (the component calls tagbar#currenttag directly).
		"preservim/tagbar",
	},

	{
		-- Set lualine as statusline. See `:help lualine.txt`
		"nvim-lualine/lualine.nvim",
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
		"folke/which-key.nvim",
		event = "VeryLazy",
		config = function()
			local wk = require("which-key")
			wk.setup({})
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
		"lukas-reineke/indent-blankline.nvim",
		main = "ibl",
		event = { "BufReadPost", "BufNewFile" },
		opts = {
			indent = { char = "▏" },
			scope = { exclude = { language = { "python" } } },
		},
	},

	{
		-- Syntax highlighting for log files
		"fei6409/log-highlight.nvim",
		opts = {},
	},
}
