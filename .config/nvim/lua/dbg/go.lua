-- Go through delve. nvim-dap-go supplies the adapter and the configurations
-- (debug file / package / test, attach) and finds the test under the cursor.
local tools = require("core.tools")

local M = {}

function M.setup()
	-- On Windows the real executable: mason puts only a .cmd wrapper on PATH,
	-- which cannot be started as an adapter. Elsewhere mason's or the system's
	-- dlv on PATH is fine.
	local mason_dlv = tools.pkg("delve", "dlv.exe")
	require("dap-go").setup({
		delve = { path = (tools.is_win and vim.uv.fs_stat(mason_dlv)) and mason_dlv or "dlv" },
	})
end

return M
