-- Debugging (DAP) for C/C++ via codelldb. Rust debugging goes through
-- rustaceanvim (`:RustLsp debuggables`), which discovers the same
-- mason-installed codelldb on its own.
return {
	{
		"mfussenegger/nvim-dap",
		-- VeryLazy (not startup): lets mason-nvim-dap install codelldb in the
		-- background; the F-keys below also load it on demand.
		event = "VeryLazy",
		keys = {
			{
				"<F5>",
				function()
					require("dap").continue()
				end,
				desc = "DAP: Continue",
			},
			{
				"<F9>",
				function()
					require("dap").toggle_breakpoint()
				end,
				desc = "DAP: Toggle breakpoint",
			},
			{
				"<F10>",
				function()
					require("dap").step_over()
				end,
				desc = "DAP: Step over",
			},
			{
				"<S-F11>",
				function()
					require("dap").step_into()
				end,
				desc = "DAP: Step into",
			},
			{
				"<S-F12>",
				function()
					require("dap").step_out()
				end,
				desc = "DAP: Step out",
			},
		},
		dependencies = {
			{ "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" } },
			"theHamsta/nvim-dap-virtual-text",
			{
				"jay-babu/mason-nvim-dap.nvim",
				dependencies = { "williamboman/mason.nvim" },
				opts = {
					-- Install the codelldb adapter (best-in-class for Rust/C/C++ on Linux/WSL2).
					ensure_installed = (require("core.prereqs").keep({ codelldb = "prebuilt" })),
					handlers = {},
				},
			},
		},
		config = function()
			local dap = require("dap")
			local dapui = require("dapui")

			-- Inline variable values while debugging
			require("nvim-dap-virtual-text").setup({})

			-- Auto-open/close the UI with the debug session
			dapui.setup()
			dap.listeners.after.event_initialized["dapui_config"] = function()
				dapui.open()
			end
			dap.listeners.before.event_terminated["dapui_config"] = function()
				dapui.close()
			end
			dap.listeners.before.event_exited["dapui_config"] = function()
				dapui.close()
			end

			-- Mason puts a `codelldb` shim on PATH; resolve it explicitly so the
			-- adapter works regardless of load order.
			local function codelldb_command()
				local exe = vim.fn.exepath("codelldb")
				if exe ~= "" then
					return exe
				end
				return "codelldb"
			end

			dap.adapters.codelldb = {
				type = "server",
				port = "${port}",
				executable = {
					command = codelldb_command(),
					args = { "--port", "${port}" },
				},
			}

			dap.configurations.cpp = {
				{
					name = "Launch (codelldb)",
					type = "codelldb",
					request = "launch",
					program = function()
						return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
					end,
					cwd = "${workspaceFolder}",
					stopOnEntry = false,
					args = {},
				},
				{
					-- If you get "Operation not permitted", relax ptrace_scope:
					--   echo 0 | sudo tee /proc/sys/kernel/yama/ptrace_scope
					name = "Attach to process (codelldb)",
					type = "codelldb",
					request = "attach",
					pid = require("dap.utils").pick_process,
					args = {},
				},
			}
			dap.configurations.c = dap.configurations.cpp
		end,
	},
}
