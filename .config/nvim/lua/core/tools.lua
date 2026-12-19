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

-- Exact versions live in mason-lock.json, so that every machine gets the same
-- tools. To update: `:Mason`, `U`, then `:ToolsLock`, and commit the file.
local lock_file = vim.fs.joinpath(vim.fn.stdpath("config"), "mason-lock.json")

local function read_lock()
	local file = io.open(lock_file)
	if not file then
		return {}
	end
	local ok, lock = pcall(vim.json.decode, file:read("*a"))
	file:close()
	return ok and lock or {}
end

--- `ensure_installed` as specs that carry the locked version.
function M.locked()
	local lock = read_lock()
	return vim.tbl_map(function(entry)
		local spec = type(entry) == "string" and { entry } or vim.tbl_extend("force", {}, entry)
		spec.version = lock[spec[1]]
		return spec
	end, M.ensure_installed)
end

--- Record the installed versions. Tools this machine does not use keep theirs.
function M.write_lock()
	local registry = require("mason-registry")
	local lock = read_lock()
	for _, spec in ipairs(M.locked()) do
		if registry.is_installed(spec[1]) then
			lock[spec[1]] = registry.get_package(spec[1]):get_installed_version()
		end
	end
	local names = vim.tbl_keys(lock)
	table.sort(names)
	local lines = vim.tbl_map(function(name)
		return ('  "%s": "%s"'):format(name, lock[name])
	end, names)
	vim.fn.writefile(vim.split("{\n" .. table.concat(lines, ",\n") .. "\n}", "\n"), lock_file)
end

--- Tools and parsers that should be here but are not, or are another version.
function M.missing()
	local registry = require("mason-registry")
	local missing = {}
	for _, spec in ipairs(M.locked()) do
		if not spec.condition or spec.condition() then
			local found = registry.is_installed(spec[1])
				and (not spec.version or registry.get_package(spec[1]):get_installed_version() == spec.version)
			if not found then
				missing[#missing + 1] = spec[1]
			end
		end
	end
	for _, parser in ipairs(require("core.parsers")) do
		if #vim.api.nvim_get_runtime_file("parser/" .. parser .. ".so", false) == 0 then
			missing[#missing + 1] = "parser:" .. parser
		end
	end
	return missing
end

return M
