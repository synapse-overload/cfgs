-- Treesitter on the `main` branch: the plugin only installs parsers and ships
-- queries; highlighting is switched on here with Neovim's own API.
local parsers = {
	"asm",
	"bash",
	"c",
	"c_sharp",
	"cmake",
	"cpp",
	"css",
	"diff",
	"git_config",
	"git_rebase",
	"gitcommit",
	"go",
	"gomod",
	"gosum",
	"gowork",
	"html",
	"javascript",
	"jsdoc",
	"json",
	"lua",
	"luadoc",
	"make",
	"markdown",
	"markdown_inline",
	"nasm",
	"ninja",
	"powershell",
	"python",
	"query",
	"regex",
	"rst",
	"rust",
	"toml",
	"tsx",
	"typescript",
	"vim",
	"vimdoc",
	"xml",
	"yaml",
}

local function has_parser(buf)
	local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
	return lang ~= nil and vim.treesitter.language.add(lang) == true
end

--- Text object, motion and swap maps. Buffer-local so that they win over the
--- ]m / ]] maps that some filetype plugins (python, rust, ...) define.
local function textobject_maps(buf)
	local function map(mode, lhs, rhs, desc)
		vim.keymap.set(mode, lhs, rhs, { buf = buf, desc = desc })
	end

	for lhs, query in pairs({
		aa = "@parameter.outer",
		ia = "@parameter.inner",
		af = "@function.outer",
		["if"] = "@function.inner",
		ac = "@class.outer",
		ic = "@class.inner",
	}) do
		map({ "x", "o" }, lhs, function()
			require("nvim-treesitter-textobjects.select").select_textobject(query, "textobjects")
		end, query)
	end

	for lhs, spec in pairs({
		["]m"] = { "goto_next_start", "@function.outer" },
		["]]"] = { "goto_next_start", "@class.outer" },
		["]M"] = { "goto_next_end", "@function.outer" },
		["]["] = { "goto_next_end", "@class.outer" },
		["[m"] = { "goto_previous_start", "@function.outer" },
		["[["] = { "goto_previous_start", "@class.outer" },
		["[M"] = { "goto_previous_end", "@function.outer" },
		["[]"] = { "goto_previous_end", "@class.outer" },
	}) do
		map({ "n", "x", "o" }, lhs, function()
			require("nvim-treesitter-textobjects.move")[spec[1]](spec[2], "textobjects")
		end, spec[1] .. " " .. spec[2])
	end

	map("n", "<leader>a", function()
		require("nvim-treesitter-textobjects.swap").swap_next("@parameter.inner")
	end, "Swap parameter with next")
	map("n", "<leader>A", function()
		require("nvim-treesitter-textobjects.swap").swap_previous("@parameter.inner")
	end, "Swap parameter with previous")
end

return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false, -- the plugin does not support lazy-loading
		build = ":TSUpdate",
		dependencies = { "mason-org/mason.nvim" }, -- puts tree-sitter-cli on PATH
		config = function()
			-- PowerShell's parser is named differently from its filetype.
			vim.treesitter.language.register("powershell", "ps1")

			local group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true })

			-- No-op for parsers already installed; needs tree-sitter-cli and a C
			-- compiler. Skipped in headless runs, which would quit before it finishes.
			local function install()
				if vim.fn.executable("tree-sitter") == 1 and #vim.api.nvim_list_uis() > 0 then
					require("nvim-treesitter").install(parsers)
				end
			end
			install()
			-- On a new machine tree-sitter-cli only arrives once mason is done.
			vim.api.nvim_create_autocmd("User", {
				group = group,
				pattern = "MasonToolsUpdateCompleted",
				callback = vim.schedule_wrap(install),
			})

			vim.api.nvim_create_autocmd("FileType", {
				group = group,
				callback = function(event)
					if has_parser(event.buf) then
						vim.treesitter.start(event.buf)
					end
				end,
			})
		end,
	},

	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		lazy = false, -- must see the FileType event of the first file
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		config = function()
			require("nvim-treesitter-textobjects").setup({
				select = { lookahead = true },
				move = { set_jumps = true },
			})
			vim.api.nvim_create_autocmd("FileType", {
				group = vim.api.nvim_create_augroup("UserTextobjects", { clear = true }),
				callback = function(event)
					if has_parser(event.buf) then
						textobject_maps(event.buf)
					end
				end,
			})
		end,
	},

	{
		-- Incremental selection (dropped from nvim-treesitter's main branch).
		-- Neovim's own `an` / `in` work in visual mode too.
		"MeanderingProgrammer/treesitter-modules.nvim",
		dependencies = { "nvim-treesitter/nvim-treesitter" },
		opts = {},
		keys = {
			{
				"<c-space>",
				function()
					require("treesitter-modules").init_selection()
				end,
				desc = "Start incremental selection",
			},
			{
				"<c-space>",
				function()
					require("treesitter-modules").node_incremental()
				end,
				mode = "x",
				desc = "Grow selection to parent node",
			},
			{
				"<c-s>",
				function()
					require("treesitter-modules").scope_incremental()
				end,
				mode = "x",
				desc = "Grow selection to parent scope",
			},
			{
				"<M-space>",
				function()
					require("treesitter-modules").node_decremental()
				end,
				mode = "x",
				desc = "Shrink selection",
			},
		},
	},
}
