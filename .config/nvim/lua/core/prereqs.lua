-- [[ External prerequisites ]]
-- Knows which programs this config relies on and how to install them, so a
-- fresh machine gets one short notice instead of a wall of failed installs.
--   :Prereqs            -- what is missing, and the commands to install it
--   M.has("npm")        -- is a prerequisite available?
--   M.keep({...})       -- drop auto-install entries whose prerequisite is missing
local M = {}

local is_windows = vim.fn.has("win32") == 1

local function on_path(...)
	for _, bin in ipairs({ ... }) do
		local path = vim.fn.exepath(bin)
		-- Windows ships fake python.exe stubs that only open the Store.
		if path ~= "" and not path:find("WindowsApps", 1, true) then
			return true
		end
	end
	return false
end

local function has_c_compiler()
	if vim.env.CC and vim.env.CC ~= "" then
		return true
	end
	if not is_windows then
		return on_path("cc")
	end
	if on_path("cl") then
		return true
	end
	-- MSVC is normally not on PATH; ask the Visual Studio installer.
	local vswhere = (vim.env["ProgramFiles(x86)"] or "C:\\Program Files (x86)")
		.. "\\Microsoft Visual Studio\\Installer\\vswhere.exe"
	if vim.fn.executable(vswhere) ~= 1 then
		return false
	end
	local component = "Microsoft.VisualStudio.Component.VC.Tools." .. (jit.arch == "arm64" and "ARM64" or "x86.x64")
	local out = vim.system({
		vswhere,
		"-latest",
		"-products",
		"*",
		"-requires",
		component,
		"-property",
		"installationPath",
	}, { text = true }):wait(5000)
	return out.code == 0 and vim.trim(out.stdout or "") ~= ""
end

local function has_python()
	if not on_path("python3", "python") then
		return false
	end
	-- Debian/Ubuntu split venv into its own package, and Mason needs it.
	if vim.fn.filereadable("/etc/debian_version") == 1 and vim.fn.exepath("python3") == "/usr/bin/python3" then
		return vim.fn.glob("/usr/lib/python3*/ensurepip") ~= ""
	end
	return true
end

-- Mason only has prebuilt downloads for common platforms (no musl, no 32-bit).
local function has_prebuilt()
	if is_windows then
		return jit.arch == "x64"
	end
	return (jit.arch == "x64" or jit.arch == "arm64") and vim.fn.glob("/lib/ld-musl-*") == ""
end

-- Package names per package manager; `cmd` is for tools installed another way.
local rustup = is_windows and "winget install -e --id Rustlang.Rustup"
	or "curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh"

local tools = {
	{ id = "git", why = "plugins", dnf = "git", apt = "git", pacman = "git", winget = "Git.Git" },
	{ id = "curl", why = "downloads", dnf = "curl", apt = "curl", pacman = "curl" },
	{ id = "tar", why = "downloads", dnf = "tar", apt = "tar", pacman = "tar" },
	{ id = "unzip", why = "downloads", dnf = "unzip", apt = "unzip", pacman = "unzip", skip = is_windows },
	{
		id = "cc",
		name = "C compiler",
		why = "treesitter parsers",
		check = has_c_compiler,
		dnf = "gcc",
		apt = "build-essential",
		pacman = "gcc",
		cmd = is_windows
				and 'winget install -e --id Microsoft.VisualStudio.2022.BuildTools --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"'
			or nil,
	},
	{
		id = "make",
		why = "faster fuzzy finding",
		dnf = "make",
		apt = "make",
		pacman = "make",
		winget = "ezwinports.make",
	},
	{
		id = "rg",
		name = "ripgrep",
		why = "text search",
		dnf = "ripgrep",
		apt = "ripgrep",
		pacman = "ripgrep",
		winget = "BurntSushi.ripgrep.MSVC",
	},
	{
		id = "npm",
		why = "Bash, Python, TypeScript, JSON and YAML language servers, prettier",
		dnf = "nodejs-npm",
		apt = "npm",
		pacman = "npm",
		winget = "OpenJS.NodeJS.LTS",
	},
	{
		id = "python",
		name = "python3",
		why = "black, isort, clang-format, debugpy",
		check = has_python,
		dnf = "python3 python3-pip",
		apt = "python3 python3-venv",
		pacman = "python",
		winget = "Python.Python.3.14",
	},
	{
		id = "go",
		why = "gopls, goimports, delve",
		dnf = "golang",
		apt = "golang-go",
		pacman = "go",
		winget = "GoLang.Go",
	},
	{ id = "cargo", name = "rust", why = "Rust, assembly language server", cmd = rustup },
	{ id = "rust-analyzer", why = "Rust language server", cmd = "rustup component add rust-analyzer" },
	{
		id = "clangd",
		why = "C/C++ language server",
		dnf = "clang-tools-extra",
		apt = "clangd",
		pacman = "clang",
		winget = "LLVM.LLVM",
	},
	{
		id = "ctags",
		why = "tag sidebar",
		dnf = "ctags",
		apt = "universal-ctags",
		pacman = "ctags",
		winget = "UniversalCtags.Ctags",
	},
	-- Optional runtimes: C# and PowerShell support follows them; never reported missing.
	{ id = "dotnet", skip = true },
	{
		id = "pwsh",
		skip = true,
		check = function()
			return on_path("pwsh", "powershell")
		end,
	},
}

local by_id = {}
for _, tool in ipairs(tools) do
	by_id[tool.id] = tool
end

---@param id string
function M.has(id)
	if id == "prebuilt" then
		return has_prebuilt() and M.has("curl") and M.has("tar") and (is_windows or M.has("unzip"))
	end
	local tool = assert(by_id[id], "unknown prerequisite: " .. id)
	if tool.check then
		return tool.check()
	end
	return on_path(id)
end

--- Split { name = prerequisite } into names that can be installed and names that cannot.
---@param wanted table<string, string>
---@return string[] usable, string[] blocked
function M.keep(wanted)
	local usable, blocked = {}, {}
	for name, id in pairs(wanted) do
		table.insert(M.has(id) and usable or blocked, name)
	end
	table.sort(usable)
	table.sort(blocked)
	return usable, blocked
end

function M.missing()
	return vim.tbl_filter(function(tool)
		return not tool.skip and not M.has(tool.id)
	end, tools)
end

--- Run `fn` only if the prerequisite exists; otherwise say what to install.
function M.with(id, fn)
	return function()
		if M.has(id) then
			return fn()
		end
		vim.notify((by_id[id].name or id) .. " is not installed. Run :Prereqs for help.", vim.log.levels.WARN)
	end
end

-- [[ tree-sitter CLI ]] nvim-treesitter compiles parsers with it.
local TS_MIN = "0.26.1"
local ts_marker = vim.fs.joinpath(vim.fn.stdpath("state"), "tree-sitter-cli-unusable")
local ts_hint = {
	dnf = "sudo dnf install tree-sitter-cli",
	pacman = "sudo pacman -S tree-sitter-cli",
	winget = "winget install -e --id tree-sitter.tree-sitter-cli",
}

--- Calls back with true when the `tree-sitter` on PATH runs and is new enough.
local function check_cli(callback)
	if vim.fn.executable("tree-sitter") ~= 1 then
		return callback(false)
	end
	local ok = pcall(vim.system, { "tree-sitter", "--version" }, { text = true, timeout = 5000 }, function(out)
		local version = out.code == 0 and vim.version.parse((out.stdout or ""):match("%d+%.%d+%.%d+") or "")
		vim.schedule(function()
			callback(version and vim.version.ge(version, TS_MIN) or false)
		end)
	end)
	if not ok then
		callback(false)
	end
end

local function read_marker()
	local file = io.open(ts_marker, "r")
	if not file then
		return nil
	end
	local text = file:read("*a")
	file:close()
	return text
end

local function write_file(path, text)
	vim.fn.mkdir(vim.fs.dirname(path), "p")
	local file = io.open(path, "w")
	if file then
		file:write(text)
		file:close()
	end
end

--- Remember why the CLI cannot be used here, and say so once per reason.
local function cli_unusable(reason)
	if read_marker() ~= reason then
		write_file(ts_marker, reason)
		vim.notify("Treesitter parsers need the tree-sitter CLI. Run :Prereqs for help.", vim.log.levels.WARN)
	end
end

--- Find a usable tree-sitter CLI, installing it through Mason if needed.
---@param callback fun(usable: boolean)
function M.ensure_tree_sitter(callback)
	if not (M.has("cc") and M.has("curl") and M.has("tar")) then
		return callback(false)
	end
	check_cli(function(usable)
		if usable then
			return callback(true)
		end
		if not M.has("prebuilt") then
			cli_unusable("no prebuilt binary")
			return callback(false)
		end
		-- Loading Mason also puts its bin directory on PATH.
		require("lazy").load({ plugins = { "mason.nvim" } })
		local registry = require("mason-registry")
		registry.refresh(vim.schedule_wrap(function()
			local found, pkg = pcall(registry.get_package, "tree-sitter-cli")
			if not found then
				return callback(false)
			end
			local version = pkg:get_latest_version()

			local function verify()
				check_cli(function(works)
					if works then
						return callback(true)
					end
					-- e.g. the binary needs a newer glibc. Remember that, and remove it so
					-- it cannot shadow one the user builds.
					cli_unusable(version)
					if pkg:is_installed() then
						pkg:uninstall(
							{},
							vim.schedule_wrap(function()
								callback(false)
							end)
						)
					else
						callback(false)
					end
				end)
			end

			if pkg:is_installed() then
				return verify()
			end
			if pkg:is_installing() or read_marker() == version then
				return callback(false)
			end
			pkg:install(
				{},
				vim.schedule_wrap(function(success)
					if success then
						verify()
					else
						callback(false)
					end
				end)
			)
		end))
	end)
end

-- [[ Reporting ]]
local function package_manager()
	for _, name in ipairs({ "winget", "dnf", "apt", "pacman" }) do
		if vim.fn.executable(name) == 1 then
			return name
		end
	end
end

local install_prefix = {
	dnf = "sudo dnf install ",
	apt = "sudo apt install ",
	pacman = "sudo pacman -S --needed ",
}

local function report_lines(missing, cli_usable)
	local manager = package_manager()
	local lines, packages, commands = {}, {}, {}
	if #missing == 0 and cli_usable then
		return { "All prerequisites are installed." }
	end

	lines[#lines + 1] = "Missing:"
	for _, tool in ipairs(missing) do
		lines[#lines + 1] = ("  %-16s %s"):format(tool.name or tool.id, tool.why)
		if tool.cmd then
			commands[#commands + 1] = tool.cmd
		elseif manager == "winget" and tool.winget then
			commands[#commands + 1] = "winget install -e --id " .. tool.winget
		elseif manager and manager ~= "winget" and tool[manager] then
			packages[#packages + 1] = tool[manager]
		end
	end
	if not cli_usable then
		lines[#lines + 1] = ("  %-16s %s"):format("tree-sitter CLI", TS_MIN .. "+, to install or update parsers")
		commands[#commands + 1] = ts_hint[manager] or "cargo install --locked tree-sitter-cli"
	end

	vim.list_extend(lines, { "", "Install with:" })
	if #packages > 0 then
		lines[#lines + 1] = "  " .. install_prefix[manager] .. table.concat(packages, " ")
	end
	for _, command in ipairs(commands) do
		lines[#lines + 1] = "  " .. command
	end
	if not manager then
		lines[#lines + 1] = "  (no known package manager found: use your system's own for the rest)"
	end
	vim.list_extend(lines, { "", "Then open a new terminal and restart Neovim. Press q to close." })
	return lines
end

local function show_report()
	check_cli(function(cli_usable)
		local lines = report_lines(M.missing(), cli_usable)
		vim.cmd("botright " .. math.min(#lines + 1, 20) .. "new")
		local buf = vim.api.nvim_get_current_buf()
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
		vim.bo[buf].buftype = "nofile"
		vim.bo[buf].bufhidden = "wipe"
		vim.bo[buf].modifiable = false
		vim.wo.wrap = false
		vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, nowait = true })
	end)
end

--- One line, and only when the set of missing tools changed since last time.
local function notify_once()
	local names = vim.tbl_map(function(tool)
		return tool.name or tool.id
	end, M.missing())
	local state = vim.fs.joinpath(vim.fn.stdpath("state"), "prereqs-notified")
	local current = table.concat(names, ",")
	local file = io.open(state, "r")
	local previous = file and file:read("*a") or ""
	if file then
		file:close()
	end
	if current == previous then
		return
	end
	write_file(state, current)
	if #names > 0 then
		vim.notify(
			("%d tools missing. Run :Prereqs for details."):format(#names):gsub("^1 tools", "1 tool"),
			vim.log.levels.WARN
		)
	end
end

function M.setup()
	vim.api.nvim_create_user_command("Prereqs", show_report, { desc = "Show missing external tools" })
	vim.api.nvim_create_autocmd("User", {
		pattern = "VeryLazy", -- lazy.nvim fires this after startup, only with a UI
		once = true,
		callback = notify_once,
	})
end

return M
