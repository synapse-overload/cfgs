-- nvim-treesitter `main` (the maintained rewrite; needs Neovim 0.12+, the
-- `tree-sitter` CLI and a C compiler). The old `master` branch is frozen and
-- breaks on Neovim 0.12+ (query directives now receive lists of nodes).
local parsers = {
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
	"markdown_inline",
	"json",
	"yaml",
	"xml",
	"toml",
	"asm",
	"nasm",
	"html",
}

return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		-- The rewrite does not support lazy-loading.
		lazy = false,
		build = ":TSUpdate",
		config = function()
			require("nvim-treesitter").setup({})

			-- No-op for parsers that are already installed; runs asynchronously.
			require("nvim-treesitter").install(parsers)

			-- Highlighting is no longer a nvim-treesitter module: start it per buffer.
			-- pcall because a parser may still be installing or not exist for the filetype.
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("user-treesitter-start", { clear = true }),
				callback = function(args)
					pcall(vim.treesitter.start, args.buf)
				end,
			})

			-- Incremental selection is built into Neovim 0.12+ as `an` / `in`
			-- (visual mode); keep the old <c-space> / <M-space> muscle memory.
			vim.keymap.set("n", "<c-space>", "van", { remap = true, desc = "Select treesitter node" })
			vim.keymap.set("x", "<c-space>", "an", { remap = true, desc = "Grow selection" })
			vim.keymap.set("x", "<M-space>", "in", { remap = true, desc = "Shrink selection" })
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		lazy = false,
		init = function()
			-- Stop built-in ftplugin mappings (e.g. ]] and [[) from shadowing ours.
			vim.g.no_plugin_maps = true
		end,
		config = function()
			require("nvim-treesitter-textobjects").setup({
				select = { lookahead = true },
				move = { set_jumps = true },
			})

			local select = require("nvim-treesitter-textobjects.select")
			local move = require("nvim-treesitter-textobjects.move")
			local swap = require("nvim-treesitter-textobjects.swap")

			local selects = {
				aa = "@parameter.outer",
				ia = "@parameter.inner",
				af = "@function.outer",
				["if"] = "@function.inner",
				ac = "@class.outer",
				ic = "@class.inner",
			}
			for lhs, query in pairs(selects) do
				vim.keymap.set({ "x", "o" }, lhs, function()
					select.select_textobject(query, "textobjects")
				end, { desc = "Select " .. query })
			end

			local moves = {
				["]m"] = { move.goto_next_start, "@function.outer" },
				["]]"] = { move.goto_next_start, "@class.outer" },
				["]M"] = { move.goto_next_end, "@function.outer" },
				["]["] = { move.goto_next_end, "@class.outer" },
				["[m"] = { move.goto_previous_start, "@function.outer" },
				["[["] = { move.goto_previous_start, "@class.outer" },
				["[M"] = { move.goto_previous_end, "@function.outer" },
				["[]"] = { move.goto_previous_end, "@class.outer" },
			}
			for lhs, spec in pairs(moves) do
				vim.keymap.set({ "n", "x", "o" }, lhs, function()
					spec[1](spec[2], "textobjects")
				end, { desc = "Go to " .. spec[2] })
			end

			vim.keymap.set("n", "<leader>a", function()
				swap.swap_next("@parameter.inner")
			end, { desc = "Swap parameter with next" })
			vim.keymap.set("n", "<leader>A", function()
				swap.swap_previous("@parameter.inner")
			end, { desc = "Swap parameter with previous" })
		end,
	},
}
