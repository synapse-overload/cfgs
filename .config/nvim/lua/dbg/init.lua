local M = {}

function M.setup()
	local dap, dapui = require("dap"), require("dapui")

	dapui.setup()
	require("nvim-dap-virtual-text").setup({}) -- inline variable values

	-- Open the UI with the session and close it when the program ends.
	dap.listeners.after.event_initialized["dapui_config"] = dapui.open
	dap.listeners.before.event_terminated["dapui_config"] = dapui.close
	dap.listeners.before.event_exited["dapui_config"] = dapui.close

	vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
	vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticError" })
	vim.fn.sign_define("DapLogPoint", { text = "◇", texthl = "DiagnosticInfo" })
	vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticWarn", linehl = "Visual" })

	require("dbg.codelldb").setup() -- C, C++, Rust
	require("dbg.python").setup()
	require("dbg.csharp").setup()
	require("dbg.javascript").setup() -- also TypeScript
	require("dbg.lua").setup()
	require("dbg.go").setup()
end

--- Run the first "attach" configuration of the current filetype.
function M.attach()
	local dap = require("dap")
	for _, config in ipairs(dap.configurations[vim.bo.filetype] or {}) do
		if config.request == "attach" then
			return dap.run(config)
		end
	end
	vim.notify("No attach configuration for filetype " .. vim.bo.filetype, vim.log.levels.WARN)
end

function M.debug_test()
	local by_filetype = {
		rust = function()
			require("dbg.codelldb").debug_rust_test()
		end,
		python = function()
			require("dap-python").test_method()
		end,
		cs = function()
			require("dbg.csharp").debug_test()
		end,
		go = function()
			require("dap-go").debug_test() -- the test under the cursor
		end,
		lua = function()
			require("dbg.lua").debug_file() -- current file, in a headless Neovim
		end,
	}
	local run = by_filetype[vim.bo.filetype]
	if run then
		return run()
	end
	vim.notify("No test debugger for filetype " .. vim.bo.filetype, vim.log.levels.WARN)
end

return M
