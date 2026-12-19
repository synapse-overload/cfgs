-- Lua inside Neovim (this config, plugins) through one-small-step-for-vimkind.
--   <leader>dt runs the current file under the debugger in a headless Neovim.
--   To debug a running Neovim instead: <leader>dl there, then F5 -> "Attach"
--   in a second one.
local M = {}

--- Run the current Lua file under the debugger in a throwaway Neovim.
function M.debug_file()
	local dap = require("dap")
	require("osv") -- loads the plugin, so it is on 'runtimepath' for the child
	local file = vim.api.nvim_buf_get_name(0)

	local child = vim.fn.jobstart(
		{ vim.v.progpath, "-u", "NONE", "-i", "NONE", "-n", "--embed", "--headless" },
		{ rpc = true }
	)
	vim.rpcrequest(child, "nvim_exec_lua", "vim.o.runtimepath = ...", { vim.o.runtimepath })
	local server = vim.rpcrequest(child, "nvim_exec_lua", "return require('osv').launch({ port = 0 })", {})

	-- Start the script only once breakpoints have been sent to the adapter.
	dap.listeners.after.configurationDone["user_lua_file"] = function()
		dap.listeners.after.configurationDone["user_lua_file"] = nil
		vim.rpcnotify(
			child,
			"nvim_exec_lua",
			[[local file = ...
			vim.defer_fn(function()
				local ok, err = pcall(dofile, file)
				if not ok then
					print(err)
				end
				vim.cmd("qa!")
			end, 100)]],
			{ file }
		)
	end

	dap.run({
		type = "nlua",
		request = "attach",
		name = "Debug " .. vim.fs.basename(file),
		host = server.host,
		port = server.port,
	})
end

function M.setup()
	local dap = require("dap")
	dap.adapters.nlua = function(callback, config)
		callback({ type = "server", host = config.host or "127.0.0.1", port = config.port or 8086 })
	end
	dap.configurations.lua = {
		{
			type = "nlua",
			request = "attach",
			name = "Attach to running Neovim (port 8086)",
		},
	}
end

return M
