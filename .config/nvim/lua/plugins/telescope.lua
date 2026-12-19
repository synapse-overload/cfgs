-- Fuzzy finder (files, grep, LSP symbols, ...)
-- All entry points are declared as `keys` so telescope lazy-loads on first use.

local function builtin(name)
	return function()
		require("telescope.builtin")[name]()
	end
end

return {
	{
		-- Native sorter. Built with CMake (MSVC on Windows), or else with make.
		"nvim-telescope/telescope-fzf-native.nvim",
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
		version = "*",
		cmd = "Telescope",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-telescope/telescope-live-grep-args.nvim",
			"nvim-telescope/telescope-fzf-native.nvim",
		},
		keys = {
			{ "<leader>?", builtin("oldfiles"), desc = "[?] Find recently opened files" },
			{ "<leader><space>", builtin("buffers"), desc = "[ ] Find existing buffers" },
			{
				"<leader>/",
				function()
					require("telescope.builtin").current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
						winblend = 10,
						previewer = false,
					}))
				end,
				desc = "[/] Fuzzily search in current buffer",
			},
			{ "<C-p>", builtin("find_files"), desc = "[S]earch [F]iles" },
			{ "<leader>sf", builtin("find_files"), desc = "[S]earch [F]iles" },
			{ "<leader>sh", builtin("help_tags"), desc = "[S]earch [H]elp" },
			{ "<leader>sw", builtin("grep_string"), desc = "[S]earch current [W]ord" },
			{ "<leader>sg", builtin("live_grep"), desc = "[S]earch by [G]rep" },
			{ "<leader>sd", builtin("diagnostics"), desc = "[S]earch [D]iagnostics" },
			{ "<leader>sr", builtin("resume"), desc = "[S]earch [R]esume" },
			{ "<leader>gf", builtin("git_files"), desc = "Search [G]it [F]iles" },
			{ "<leader>ff", builtin("find_files"), desc = "Find files" },
			{ "<leader>fb", builtin("buffers"), desc = "Find buffers" },
			{ "<leader>fr", builtin("oldfiles"), desc = "Recent files" },
			{ "<leader>fs", builtin("lsp_document_symbols"), desc = "Document symbols" },
			{ "<leader>fS", builtin("lsp_dynamic_workspace_symbols"), desc = "Workspace symbols" },
			{
				-- live grep that also accepts rg arguments, e.g. "foo" -t rust
				"<leader>fg",
				function()
					require("telescope").extensions.live_grep_args.live_grep_args()
				end,
				desc = "Search text ([g]rep, with rg params)",
			},
		},
		config = function()
			local actions = require("telescope.actions")
			require("telescope").setup({
				defaults = {
					initial_mode = "insert",
					wrap_results = true,
					path_display = { shorten = { len = 2, exclude = { -2, -1 } } },
					dynamic_preview_title = true,
					layout_strategy = "horizontal",
					layout_config = { prompt_position = "top" },
					sorting_strategy = "ascending",
					mappings = {
						i = { ["<C-u>"] = false, ["<C-d>"] = actions.delete_buffer },
						n = { ["<C-d>"] = actions.delete_buffer },
					},
				},
			})

			-- Enable extensions, if installed
			pcall(require("telescope").load_extension, "fzf")
			pcall(require("telescope").load_extension, "live_grep_args")
		end,
	},
}
