return {
	-- Detect tabstop and shiftwidth automatically
	"tpope/vim-sleuth",

	-- "gc" to comment visual regions/lines
	{ "numToStr/Comment.nvim", opts = {}, event = "VeryLazy" },

	{
		-- :Bclose — delete a buffer without closing its window (used by ,q)
		"chrismccord/bclose.vim",
		cmd = "Bclose",
	},

	{
		-- Sphinx/reStructuredText docs helper. Unrelated to Rust/C++/Go — safe to
		-- remove if you don't author Sphinx documentation.
		"stsewd/sphinx.nvim",
	},
}
