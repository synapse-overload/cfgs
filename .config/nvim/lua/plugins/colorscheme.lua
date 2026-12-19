-- kanagawa is the default. tokyonight stays available: `:colorscheme tokyonight-moon`.
return {
	{
		"rebelot/kanagawa.nvim",
		lazy = false,
		priority = 1000, -- load before everything else that might read highlights
		config = function()
			require("kanagawa").setup({
				undercurl = true,
				commentStyle = { italic = true },
				keywordStyle = { italic = true },
				statementStyle = { bold = true },
				theme = "wave",
				background = { dark = "wave", light = "lotus" },
			})
			vim.cmd.colorscheme("kanagawa")
		end,
	},
	{ "folke/tokyonight.nvim", lazy = true, opts = { style = "moon" } },
}
