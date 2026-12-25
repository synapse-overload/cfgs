-- Debugging (DAP). C/C++ use codelldb, configured below; Python, Go and C# use
-- mason-nvim-dap's defaults; JavaScript/TypeScript use js-debug. PowerShell comes
-- from powershell.nvim, and Rust from rustaceanvim (`:RustLsp debuggables`),
-- which discovers the same mason-installed codelldb on its own.
local is_windows = vim.fn.has("win32") == 1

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
			-- Some terminals report Shift+F11 / Shift+F12 as F23 / F24.
			{ "<F23>", "<S-F11>", remap = true, desc = "DAP: Step into" },
			{ "<F24>", "<S-F12>", remap = true, desc = "DAP: Step out" },
		},
		dependencies = {
			{ "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" } },
			"theHamsta/nvim-dap-virtual-text",
			{
				"jay-babu/mason-nvim-dap.nvim",
				dependencies = { "williamboman/mason.nvim" },
				opts = {
					ensure_installed = (
						require("core.prereqs").keep({
							codelldb = "prebuilt", -- Rust, C, C++
							python = "python",
							delve = "go",
							coreclr = "dotnet", -- C#
							js = "npm",
						})
					),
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
					detached = not is_windows, -- a detached child opens its own console there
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

			-- Run the program in the project's environment (an activated one is already
			-- handled by mason-nvim-dap), not in debugpy's own.
			local function python()
				local venv = vim.fs.find({ ".venv", "venv" }, { upward = true, path = vim.fn.expand("%:p:h") })[1]
				if venv then
					return venv .. (is_windows and "/Scripts/python.exe" or "/bin/python")
				end
				return vim.fn.exepath(is_windows and "python" or "python3")
			end
			for _, config in ipairs(dap.configurations.python or {}) do
				config.pythonPath = config.pythonPath or python
			end

			local mason = vim.fn.stdpath("data") .. "/mason/packages/"
			dap.adapters["pwa-node"] = {
				type = "server",
				host = "127.0.0.1", -- "localhost" can resolve to ::1 on one side only
				port = "${port}",
				executable = {
					command = "node",
					args = { mason .. "js-debug-adapter/js-debug/src/dapDebugServer.js", "${port}", "127.0.0.1" },
					detached = not is_windows,
				},
			}
			for _, filetype in ipairs({ "javascript", "javascriptreact", "typescript", "typescriptreact" }) do
				dap.configurations[filetype] = {
					{
						type = "pwa-node",
						name = "Launch file (Node)",
						request = "launch",
						program = "${file}",
						cwd = "${workspaceFolder}",
					},
					{
						type = "pwa-node",
						name = "Attach to Node process",
						request = "attach",
						processId = require("dap.utils").pick_process,
						cwd = "${workspaceFolder}",
					},
				}
			end

			if is_windows then
				-- Mason's .cmd shims cannot serve as adapters (see also plugins/lsp.lua).
				if dap.adapters.python then
					dap.adapters.python.command = mason .. "debugpy/venv/Scripts/python.exe"
					dap.adapters.python.args = { "-m", "debugpy.adapter" }
				end
				if dap.adapters.delve then
					dap.adapters.delve.executable.detached = false
				end
			end
		end,
	},
}
