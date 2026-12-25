-- Fuzzy finder (files, grep, LSP symbols, ...)
-- All entry points are declared as `keys` so telescope lazy-loads on first use.
return {
	{
		"nvim-telescope/telescope-fzf-native.nvim",
		-- CMake (MSVC on Windows) where present, else make.
		build = vim.fn.executable("cmake") == 1
				and "cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release --target install"
			or "make",
		lazy = true,
		cond = function()
			return vim.fn.executable("cmake") == 1 or vim.fn.executable("make") == 1
		end,
	},

	{
		"nvim-telescope/telescope.nvim",
		cmd = "Telescope",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-telescope/telescope-live-grep-args.nvim",
			"nvim-telescope/telescope-fzf-native.nvim",
		},
		keys = {
			{
				"<leader>?",
				function()
					require("telescope.builtin").oldfiles()
				end,
				desc = "[?] Find recently opened files",
			},
			{
				"<leader><space>",
				function()
					require("telescope.builtin").buffers()
				end,
				desc = "[ ] Find existing buffers",
			},
			{
				"<leader>/",
				function()
					-- You can pass additional configuration to telescope to change theme, layout, etc.
					require("telescope.builtin").current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
						winblend = 10,
						previewer = false,
					}))
				end,
				desc = "[/] Fuzzily search in current buffer",
			},
			{
				"<leader>gf",
				function()
					require("telescope.builtin").git_files()
				end,
				desc = "Search [G]it [F]iles",
			},
			{
				"<leader>sf",
				function()
					require("telescope.builtin").find_files()
				end,
				desc = "[S]earch [F]iles",
			},
			{
				"<C-p>",
				function()
					require("telescope.builtin").find_files()
				end,
				desc = "[S]earch [F]iles",
			},
			{
				"<leader>sh",
				function()
					require("telescope.builtin").help_tags()
				end,
				desc = "[S]earch [H]elp",
			},
			{
				"<leader>sw",
				require("core.prereqs").with("rg", function()
					require("telescope.builtin").grep_string()
				end),
				desc = "[S]earch current [W]ord",
			},
			{
				"<leader>sg",
				require("core.prereqs").with("rg", function()
					require("telescope.builtin").live_grep()
				end),
				desc = "[S]earch by [G]rep",
			},
			{
				"<leader>sd",
				function()
					require("telescope.builtin").diagnostics()
				end,
				desc = "[S]earch [D]iagnostics",
			},
			{
				"<leader>sr",
				function()
					require("telescope.builtin").resume()
				end,
				desc = "[S]earch [R]esume",
			},
			{
				"<leader>fg",
				require("core.prereqs").with("rg", function()
					require("telescope").extensions.live_grep_args.live_grep_args()
				end),
				desc = "[g]rep params",
			},
		},
		config = function()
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

			-- Enable extensions, if installed
			pcall(require("telescope").load_extension, "fzf")
			pcall(require("telescope").load_extension, "live_grep_args")
		end,
	},
}
