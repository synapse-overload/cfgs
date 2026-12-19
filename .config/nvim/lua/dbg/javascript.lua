-- JavaScript and TypeScript through vscode-js-debug.
-- Node 22.18+ runs .ts files directly (type stripping), so "launch current
-- file" covers TypeScript without a build step.
local tools = require("core.tools")

local M = {}

function M.setup()
	local dap = require("dap")
	local server = tools.pkg("js-debug-adapter", "js-debug", "src", "dapDebugServer.js")

	for _, type in ipairs({ "pwa-node", "pwa-chrome", "pwa-msedge" }) do
		dap.adapters[type] = {
			type = "server",
			host = "127.0.0.1", -- spelled out: "localhost" can resolve to ::1 on one side only
			port = "${port}",
			executable = {
				command = "node",
				args = { server, "${port}", "127.0.0.1" },
				detached = not tools.is_win, -- on Windows a detached server outlives Neovim
			},
		}
	end

	local configurations = {
		{
			type = "pwa-node",
			request = "launch",
			name = "Launch current file (Node)",
			program = "${file}",
			cwd = "${workspaceFolder}",
			sourceMaps = true,
			skipFiles = { "<node_internals>/**" },
		},
		{
			type = "pwa-node",
			request = "attach",
			name = "Attach to Node process",
			processId = require("dap.utils").pick_process,
			cwd = "${workspaceFolder}",
			sourceMaps = true,
			skipFiles = { "<node_internals>/**" },
		},
		{
			type = tools.is_win and "pwa-msedge" or "pwa-chrome",
			request = "launch",
			name = "Launch browser against a dev server",
			url = function()
				return vim.fn.input("URL: ", "http://localhost:5173")
			end,
			webRoot = "${workspaceFolder}",
			sourceMaps = true,
		},
	}

	for _, ft in ipairs({ "javascript", "javascriptreact", "typescript", "typescriptreact" }) do
		dap.configurations[ft] = vim.deepcopy(configurations)
	end
end

return M
