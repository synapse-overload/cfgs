return {
	{
		-- Live in-browser markdown preview (formerly markdown-preview.nvim)
		"selimacerbas/mdkite.nvim",
		ft = "markdown",
		cmd = "MdKite",
		dependencies = { "selimacerbas/kitehost.nvim" },
		config = function()
			require("mdkite").setup({
				instance_mode = "takeover", -- one tab; "multi" for a tab per instance
				port = 0, -- auto
				open_browser = true,
				default_theme = "dark",
				debounce_ms = 300,
			})
		end,
	},
}
