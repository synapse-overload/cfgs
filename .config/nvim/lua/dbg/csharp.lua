-- C# / .NET through netcoredbg.
local tools = require("core.tools")

local M = {}

--- Assemblies that can be run: a .dll under bin/Debug with a runtimeconfig.
local function runnable_dlls(root)
	local found = vim.fs.find(function(name, path)
		return name:match("%.runtimeconfig%.json$") ~= nil and path:match("[/\\]bin[/\\]Debug[/\\]") ~= nil
	end, { path = root, limit = 50, type = "file" })
	return vim.tbl_map(function(config)
		return (config:gsub("%.runtimeconfig%.json$", ".dll"))
	end, found)
end

--- `dotnet build`, then pick the assembly. Runs as a coroutine so the UI stays
--- responsive while building.
local function build_and_pick()
	local dap = require("dap")
	local root = vim.fs.root(0, function(name)
		return name:match("%.slnx?$") ~= nil or name:match("%.csproj$") ~= nil
	end) or vim.fn.getcwd()

	return coroutine.create(function(dap_run_co)
		local function done(value)
			coroutine.resume(dap_run_co, value)
		end
		vim.notify("dotnet build ...")
		vim.system(
			{ "dotnet", "build", "--nologo" },
			{ cwd = root, text = true },
			vim.schedule_wrap(function(result)
				if result.code ~= 0 then
					vim.notify("dotnet build failed:\n" .. (result.stdout or ""), vim.log.levels.ERROR)
					return done(dap.ABORT)
				end
				local dlls = runnable_dlls(root)
				if #dlls == 0 then
					vim.notify("No runnable assembly under bin/Debug", vim.log.levels.ERROR)
					return done(dap.ABORT)
				elseif #dlls == 1 then
					return done(dlls[1])
				end
				vim.ui.select(dlls, { prompt = "Assembly to debug:" }, function(choice)
					done(choice or dap.ABORT)
				end)
			end)
		)
	end)
end

--- Run roslyn's "Debug Test" code lens for the test at or above the cursor.
--- (vim.lsp.codelens.run would offer a menu that also has "Run Test".)
function M.debug_test()
	local buf = vim.api.nvim_get_current_buf()
	local row = vim.api.nvim_win_get_cursor(0)[1] - 1
	local best
	for _, item in ipairs(vim.lsp.codelens.get({ bufnr = buf })) do
		local command, line = item.lens.command, item.lens.range.start.line
		if command and command.title == "Debug Test" and line <= row then
			if not best or line > best.line then
				best = { line = line, command = command, client_id = item.client_id }
			end
		end
	end
	local client = best and vim.lsp.get_client_by_id(best.client_id)
	if not client then
		return vim.notify("No test to debug at or above the cursor", vim.log.levels.WARN)
	end
	client:exec_cmd(best.command, { bufnr = buf })
end

function M.setup()
	local dap = require("dap")
	local adapter = {
		type = "executable",
		-- The real executable: mason's .cmd wrapper breaks launch on Windows.
		command = tools.is_win and tools.pkg("netcoredbg", "netcoredbg", "netcoredbg.exe")
			or vim.fn.exepath("netcoredbg"),
		args = { "--interpreter=vscode" },
		options = { detached = not tools.is_win },
	}
	dap.adapters.coreclr = adapter
	dap.adapters.netcoredbg = adapter

	dap.configurations.cs = {
		{
			type = "coreclr",
			name = "Build and launch (.NET)",
			request = "launch",
			program = build_and_pick,
			cwd = "${workspaceFolder}",
			stopAtEntry = false,
		},
		{
			type = "coreclr",
			name = "Attach to .NET process",
			request = "attach",
			processId = require("dap.utils").pick_process,
		},
	}
end

return M
