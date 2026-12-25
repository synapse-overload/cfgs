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
	"c_sharp",
	"powershell",
}

return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		-- The rewrite does not support lazy-loading.
		lazy = false,
		build = function()
			require("core.prereqs").ensure_tree_sitter(function(usable)
				if usable then
					require("nvim-treesitter").update()
				end
			end)
		end,
		config = function()
			require("nvim-treesitter").setup({})

			-- Install missing parsers in the background, if this machine can build them
			-- (see :Prereqs). Until then those languages use basic highlighting.
			local installed = require("nvim-treesitter").get_installed("parsers")
			local missing = vim.tbl_filter(function(lang)
				return not vim.list_contains(installed, lang)
			end, parsers)
			if #missing > 0 then
				-- After startup, so that every plugin (Mason included) is registered.
				vim.api.nvim_create_autocmd("User", {
					pattern = "VeryLazy",
					once = true,
					callback = function()
						require("core.prereqs").ensure_tree_sitter(function(usable)
							if not usable then
								return
							end
							require("nvim-treesitter").install(missing):await(vim.schedule_wrap(function()
								-- Switch buffers that are already open over to the new parsers.
								for _, buf in ipairs(vim.api.nvim_list_bufs()) do
									if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype ~= "" then
										vim.api.nvim_buf_call(buf, function()
											for _, group in ipairs({
												"user-treesitter-start",
												"user-treesitter-textobjects",
											}) do
												vim.api.nvim_exec_autocmds(
													"FileType",
													{ group = group, pattern = vim.bo[buf].filetype }
												)
											end
										end)
									end
								end
							end))
						end)
					end,
				})
			end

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
			-- Do nothing, rather than print an LSP notice, when neither a parser nor a
			-- language server can answer.
			local function node_select(mode, lhs, keys, desc)
				vim.keymap.set(mode, lhs, function()
					if
						vim.treesitter.get_parser(0, nil, { error = false })
						or #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/selectionRange" }) > 0
					then
						return keys
					end
					return ""
				end, { expr = true, remap = true, desc = desc })
			end
			node_select("n", "<c-space>", "van", "Select treesitter node")
			node_select("x", "<c-space>", "an", "Grow selection")
			node_select("x", "<M-space>", "in", "Shrink selection")
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		lazy = false,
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
			local moves = {
				["]m"] = { move.goto_next_start, "@function.outer" },
				["]]"] = { move.goto_next_start, "@class.outer" },
				["]M"] = { move.goto_next_end, "@function.outer" },
				["]["] = { move.goto_next_end, "@class.outer" },
				["[m"] = { move.goto_previous_start, "@function.outer" },
				["[["] = { move.goto_previous_start, "@class.outer" },
				["[M"] = { move.goto_previous_end, "@function.outer" },
				["[]"] = { move.goto_previous_end, "@class.outer" },
				-- Easier to remember than ]] and ][: lowercase = start, uppercase = end.
				["]k"] = { move.goto_next_start, "@class.outer" },
				["[k"] = { move.goto_previous_start, "@class.outer" },
				["]K"] = { move.goto_next_end, "@class.outer" },
				["[K"] = { move.goto_previous_end, "@class.outer" },
			}

			-- Map per buffer, and only what the language's textobjects query supports.
			-- Everywhere else the ftplugin or native motions stay in place, so these
			-- keys never error in buffers without a parser. This runs after the
			-- built-in ftplugins, so ours win where both exist.
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("user-treesitter-textobjects", { clear = true }),
				callback = function(args)
					local buf = args.buf
					local ok, parser = pcall(vim.treesitter.get_parser, buf, nil, { error = false })
					if not ok or not parser then
						return
					end
					local query_ok, query = pcall(vim.treesitter.query.get, parser:lang(), "textobjects")
					if not query_ok or not query then
						return
					end

					local undo = {}
					local function map(modes, lhs, capture, rhs, desc)
						if vim.list_contains(query.captures, capture:sub(2)) then
							vim.keymap.set(modes, lhs, rhs, { buffer = buf, desc = desc .. " " .. capture })
							undo[#undo + 1] = "silent! unmap <buffer> " .. lhs
						end
					end

					for lhs, capture in pairs(selects) do
						map({ "x", "o" }, lhs, capture, function()
							select.select_textobject(capture, "textobjects")
						end, "Select")
					end
					for lhs, spec in pairs(moves) do
						map({ "n", "x", "o" }, lhs, spec[2], function()
							spec[1](spec[2], "textobjects")
						end, "Go to")
					end

					-- Drop the maps again if the buffer's filetype changes.
					local previous = vim.b[buf].undo_ftplugin
					if previous and previous ~= "" then
						table.insert(undo, 1, previous)
					end
					vim.b[buf].undo_ftplugin = table.concat(undo, " | ")
				end,
			})

			vim.keymap.set("n", "<leader>a", function()
				swap.swap_next("@parameter.inner")
			end, { desc = "Swap parameter with next" })
			vim.keymap.set("n", "<leader>A", function()
				swap.swap_previous("@parameter.inner")
			end, { desc = "Swap parameter with previous" })
		end,
	},
}
