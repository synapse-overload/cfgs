-- Formatting with external tools, falling back to the language server.
--
-- Format on save runs for Rust, Lua and Go, and for other languages only when
-- the project itself carries a formatter config (one in the home directory does
-- not count), so that saving a file in someone else's project does not reformat
-- all of it. `<leader>uf` turns it off.

local prettier = { "prettierd", "prettier", stop_after_first = true }
local prettier_files = {
	".prettierrc",
	".prettierrc.json",
	".prettierrc.yaml",
	".prettierrc.yml",
	".prettierrc.js",
	".prettierrc.cjs",
	".prettierrc.mjs",
	"prettier.config.js",
	"prettier.config.cjs",
	"prettier.config.mjs",
}
local clang_files = { ".clang-format", "_clang-format" }

local always = { rust = true, lua = true, go = true }
local project_configs = {
	c = clang_files,
	cpp = clang_files,
	cs = { ".editorconfig" },
	javascript = prettier_files,
	javascriptreact = prettier_files,
	typescript = prettier_files,
	typescriptreact = prettier_files,
	json = prettier_files,
	css = prettier_files,
	html = prettier_files,
}

--- Canonical form of a path, so that two spellings of a folder compare equal.
local function canonical(path)
	path = vim.fs.normalize(vim.uv.fs_realpath(path) or path)
	return require("core.tools").is_win and path:lower() or path
end

--- The first of `names` that belongs to the file's project: looks from the
--- file's folder up to the repository root, and never in the home directory or
--- above it. A personal ~/.clang-format must not reformat every file under home.
local function find_in_project(buf, names)
	local file = vim.api.nvim_buf_get_name(buf)
	if file == "" then
		return nil
	end
	local home = canonical(vim.uv.os_homedir())
	local dir = vim.fs.dirname(vim.fs.normalize(file))
	while canonical(dir) ~= home do
		for _, name in ipairs(names) do
			local path = vim.fs.joinpath(dir, name)
			if vim.uv.fs_stat(path) then
				return path
			end
		end
		local parent = vim.fs.dirname(dir)
		if vim.uv.fs_stat(vim.fs.joinpath(dir, ".git")) or parent == dir then
			return nil
		end
		dir = parent
	end
end

local function project_opts_in(buf, ft)
	if ft == "python" then
		if find_in_project(buf, { "ruff.toml", ".ruff.toml" }) then
			return true
		end
		local pyproject = find_in_project(buf, { "pyproject.toml" })
		if pyproject then
			for line in io.lines(pyproject) do
				if line:match("^%[tool%.ruff") then
					return true
				end
			end
		end
		return false
	end
	return project_configs[ft] ~= nil and find_in_project(buf, project_configs[ft]) ~= nil
end

return {
	{
		"stevearc/conform.nvim",
		event = "BufWritePre",
		cmd = { "Format", "ConformInfo" },
		keys = {
			{
				"<leader>f",
				function()
					require("conform").format({ async = true })
				end,
				desc = "Format buffer",
			},
			{
				",cf", -- format just the selected lines
				function()
					local first, last = vim.fn.line("v"), vim.fn.line(".")
					if first > last then
						first, last = last, first
					end
					vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
					-- Explicit range: conform's own stops a character short of the
					-- line end, and stylua skips what is not entirely inside it.
					vim.cmd({ cmd = "Format", range = { first, last } })
				end,
				mode = "x",
				desc = "Format selection",
			},
			{
				"<leader>uf",
				function()
					vim.g.disable_autoformat = not vim.g.disable_autoformat
					vim.notify("Format on save: " .. (vim.g.disable_autoformat and "off" or "on"))
				end,
				desc = "Toggle format on save",
			},
		},
		config = function()
			require("conform").setup({
				default_format_opts = { lsp_format = "fallback" },
				formatters_by_ft = {
					c = { "clang-format" },
					cpp = { "clang-format" },
					css = prettier,
					go = { "goimports", "gofmt" },
					html = prettier,
					javascript = prettier,
					javascriptreact = prettier,
					json = prettier,
					jsonc = prettier,
					lua = { "stylua" },
					markdown = prettier,
					python = { "ruff_organize_imports", "ruff_format" },
					rust = { "rustfmt" },
					sh = { "shfmt" },
					typescript = prettier,
					typescriptreact = prettier,
					yaml = { "yamlfmt" },
					zsh = { "shfmt" },
					-- cs, ps1, xml, asm: no entry, the language server formats them.
				},
				formatters = { shfmt = { prepend_args = { "-i", "2" } } },
				format_on_save = function(buf)
					if vim.g.disable_autoformat or vim.b[buf].disable_autoformat then
						return
					end
					local ft = vim.bo[buf].filetype
					if always[ft] or project_opts_in(buf, ft) then
						return { timeout_ms = 3000 }
					end
				end,
			})

			-- :Format -- whole buffer, or the given range (:'<,'>Format)
			vim.api.nvim_create_user_command("Format", function(args)
				local range = nil
				if args.count ~= -1 then
					local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
					range = {
						start = { args.line1, 0 },
						["end"] = { args.line2, end_line:len() },
					}
				end
				require("conform").format({ async = true, range = range })
			end, { range = true })
		end,
	},
}
