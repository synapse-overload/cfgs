-- Paths into mason's install directory, and the list of tools it must provide.
local M = {}

M.is_win = vim.fn.has("win32") == 1

--- Is any of these programs on PATH?
function M.has(...)
	for _, exe in ipairs({ ... }) do
		if vim.fn.executable(exe) == 1 then
			return true
		end
	end
	return false
end

--- Path inside an installed mason package.
function M.pkg(name, ...)
	return vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", name, ...)
end

--- Add the Windows executable suffix.
function M.exe(path)
	return M.is_win and (path .. ".exe") or path
end

-- Language servers, debug adapters, formatters and linters. Mason is only asked
-- for what this machine can install and run, so that a box without, say, .NET
-- does not retry a failing install on every start.
-- self-contained downloads first (tree-sitter-cli builds the parsers)
M.ensure_installed = {
	"clangd",
	"codelldb",
	"lemminx",
	"lua-language-server",
	"ruff",
	"shellcheck",
	"shfmt",
	"stylua",
	"tree-sitter-cli",
	"yamlfmt",
}

local function when(available, packages)
	if available then
		vim.list_extend(M.ensure_installed, packages)
	end
end

--- Mason builds Go tools with `go install`. Some distributions (Fedora) pin Go
--- with GOTOOLCHAIN=local, where a newer tool release fails to build, again on
--- every start. There, install the distribution's package instead.
local function go_tool(name)
	return {
		name,
		condition = function()
			if require("mason-registry").is_installed(name) then
				return true
			end
			local result = vim.system({ "go", "env", "GOTOOLCHAIN" }, { text = true }):wait(5000)
			return vim.trim(result.stdout or "") ~= "local"
		end,
	}
end

when(M.has("npm"), {
	"bash-language-server",
	"eslint-lsp",
	"html-lsp", -- roslyn.nvim uses it for Razor / Blazor
	"js-debug-adapter",
	"json-lsp",
	"prettierd",
	"vtsls",
	"yaml-language-server",
})
when(M.has("python3", "python", "py"), { "basedpyright", "clang-format", "debugpy" })
when(M.has("go"), { go_tool("delve"), go_tool("goimports"), go_tool("gopls") })
--- asm-lsp is compiled by cargo, which on Linux needs the OpenSSL headers.
local asm_lsp = {
	"asm-lsp",
	condition = function()
		return M.is_win
			or require("mason-registry").is_installed("asm-lsp")
			or (M.has("pkg-config") and vim.system({ "pkg-config", "--exists", "openssl" }):wait(5000).code == 0)
	end,
}
when(M.has("cargo"), { asm_lsp })
when(M.has("dotnet"), { "netcoredbg", "roslyn-language-server" })
when(M.has("pwsh", "powershell"), { "powershell-editor-services" })

return M
