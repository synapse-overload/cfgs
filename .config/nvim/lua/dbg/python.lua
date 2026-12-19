-- Python through debugpy. debugpy runs from mason's own venv; the program being
-- debugged uses $VIRTUAL_ENV, else the project's .venv / venv, else python.
local tools = require("core.tools")

local M = {}

--- Interpreter for the debuggee when no $VIRTUAL_ENV / $CONDA_PREFIX is set.
--- Without the PATH fallback it would be debugpy's own venv, which has none of
--- the user's packages.
local function project_python()
	local root = vim.fs.root(0, { ".venv", "venv" })
	if root then
		for _, venv in ipairs({ ".venv", "venv" }) do
			local exe = vim.fs.joinpath(root, venv, tools.is_win and "Scripts/python.exe" or "bin/python")
			if vim.uv.fs_stat(exe) then
				return exe
			end
		end
	end
	local exe = vim.fn.exepath("python")
	return exe ~= "" and exe or vim.fn.exepath("python3")
end

function M.setup()
	local python = tools.is_win and tools.pkg("debugpy", "venv", "Scripts", "python.exe")
		or tools.pkg("debugpy", "venv", "bin", "python")
	local dap_python = require("dap-python")
	dap_python.resolve_python = project_python
	dap_python.setup(python)
end

return M
