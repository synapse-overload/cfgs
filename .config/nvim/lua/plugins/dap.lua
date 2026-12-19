-- Debugging (DAP). Adapters and launch configurations live in lua/dbg/, one
-- file per language; PowerShell's come from powershell.nvim.

local function dap(method)
	return function()
		require("dap")[method]()
	end
end

return {
	{
		"mfussenegger/nvim-dap",
		dependencies = {
			{ "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" } },
			"theHamsta/nvim-dap-virtual-text",
			"mfussenegger/nvim-dap-python",
			"jbyuki/one-small-step-for-vimkind",
			"leoluz/nvim-dap-go",
		},
		keys = {
			{ "<F5>", dap("continue"), desc = "DAP: Start / continue" },
			{ "<F9>", dap("toggle_breakpoint"), desc = "DAP: Toggle breakpoint" },
			{ "<F10>", dap("step_over"), desc = "DAP: Step over" },
			{ "<S-F11>", dap("step_into"), desc = "DAP: Step into" },
			{ "<S-F12>", dap("step_out"), desc = "DAP: Step out" },
			-- Some terminals report Shift+F11 / Shift+F12 as F23 / F24.
			{ "<F23>", dap("step_into"), desc = "DAP: Step into" },
			{ "<F24>", dap("step_out"), desc = "DAP: Step out" },

			{ "<leader>db", dap("toggle_breakpoint"), desc = "Toggle breakpoint" },
			{
				"<leader>dB",
				function()
					require("dap").set_breakpoint(vim.fn.input("Condition: "))
				end,
				desc = "Conditional breakpoint",
			},
			{
				"<leader>dL",
				function()
					require("dap").set_breakpoint(nil, nil, vim.fn.input("Log message: "))
				end,
				desc = "Set logpoint",
			},
			{ "<leader>dc", dap("continue"), desc = "Start/continue debugger" },
			{ "<leader>df", dap("step_into"), desc = "Step into function" },
			{ "<leader>do", dap("step_over"), desc = "Step over" },
			{ "<leader>dO", dap("step_out"), desc = "Step out" },
			{ "<leader>dx", dap("terminate"), desc = "Terminate debugger" },
			{
				"<leader>da",
				function()
					require("dbg").attach()
				end,
				desc = "Attach debugger",
			},
			{
				"<leader>dt",
				function()
					require("dbg").debug_test()
				end,
				desc = "Debug test (or current file)",
			},
			{
				"<leader>dl",
				function()
					require("osv").launch({ port = 8086 })
				end,
				desc = "Start Lua debug server in this Neovim",
			},
			{
				"<leader>du",
				function()
					require("dapui").toggle()
				end,
				desc = "Toggle debugger UI",
			},
			{
				"<leader>dr",
				function()
					require("dap").repl.toggle()
				end,
				desc = "Toggle debug REPL",
			},
		},
		config = function()
			require("dbg").setup()
		end,
	},
}
