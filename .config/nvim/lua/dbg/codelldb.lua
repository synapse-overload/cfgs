-- C, C++ and Rust through CodeLLDB.
local tools = require("core.tools")

local M = {}

function M.adapter()
	-- LLDB's native PDB reader (its default) segfaults on a Rust/MSVC binary as
	-- soon as it is asked for a name it cannot resolve, which hovering and the
	-- debugger UI do all the time (vadimcn/codelldb#1426). The DIA reader does
	-- not. Set the variable yourself to override.
	if tools.is_win and not vim.env.LLDB_USE_NATIVE_PDB_READER then
		vim.env.LLDB_USE_NATIVE_PDB_READER = "0"
	end
	return {
		type = "server",
		port = "${port}",
		executable = {
			command = tools.exe(tools.pkg("codelldb", "extension", "adapter", "codelldb")),
			args = { "--port", "${port}" },
			detached = not tools.is_win, -- a detached child opens its own console on Windows
		},
	}
end

local function pick_program()
	return require("dap.utils").pick_file({
		-- leave out CMake's compiler probes and Cargo's intermediate binaries
		filter = function(path)
			local p = path:gsub("\\", "/")
			if p:find("/CMakeFiles/") or p:find("/target/.-/build/") or p:find("/target/.-/deps/") then
				return false
			end
			return not tools.is_win or p:match("%.exe$") ~= nil
		end,
		executables = not tools.is_win,
	})
end

local function launch_and_attach()
	return {
		{
			name = "Launch executable (codelldb)",
			type = "codelldb",
			request = "launch",
			program = pick_program,
			cwd = "${workspaceFolder}",
			stopOnEntry = false,
			args = {},
		},
		{
			-- Linux: if you get "Operation not permitted", relax ptrace_scope:
			--   echo 0 | sudo tee /proc/sys/kernel/yama/ptrace_scope
			name = "Attach to process (codelldb)",
			type = "codelldb",
			request = "attach",
			pid = require("dap.utils").pick_process,
			cwd = "${workspaceFolder}",
		},
	}
end

function M.setup()
	local dap = require("dap")
	dap.adapters.codelldb = M.adapter()
	dap.configurations.c = launch_and_attach()
	dap.configurations.cpp = launch_and_attach()
	dap.configurations.rust = launch_and_attach()
end

--- Build the Rust test executables, then debug the chosen one.
function M.debug_rust_test()
	local cwd = vim.fs.root(0, "Cargo.toml") or vim.fn.getcwd()
	vim.notify("cargo test --no-run ...")
	vim.system(
		{ "cargo", "test", "--no-run", "--message-format=json" },
		{ cwd = cwd, text = true },
		vim.schedule_wrap(function(result)
			if result.code ~= 0 then
				return vim.notify("cargo test --no-run failed:\n" .. (result.stderr or ""), vim.log.levels.ERROR)
			end
			local binaries = {}
			for line in (result.stdout or ""):gmatch("[^\r\n]+") do
				local ok, item = pcall(vim.json.decode, line, { luanil = { object = true } })
				if ok and item.reason == "compiler-artifact" and item.profile.test and item.executable then
					binaries[#binaries + 1] = item.executable
				end
			end
			if #binaries == 0 then
				return vim.notify("No debuggable Rust test executables were produced", vim.log.levels.WARN)
			end
			vim.ui.select(binaries, { prompt = "Debug test executable:" }, function(choice)
				if choice then
					require("dap").run({
						type = "codelldb",
						request = "launch",
						name = "Debug Rust test",
						program = choice,
						cwd = cwd,
					})
				end
			end)
		end)
	)
end

return M
