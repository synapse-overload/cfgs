-- PowerShell: language server, debugger and terminal from PowerShell Editor
-- Services (installed by mason).

local function shell()
	if vim.fn.executable("pwsh") == 1 then
		return "pwsh"
	end
	if vim.fn.has("win32") == 1 then
		-- Neovim cannot start a Microsoft Store pwsh through its PATH alias; ask cmd.exe for the real path.
		local command = { "cmd.exe", "/d", "/c", "pwsh", "-NoProfile", "-Command", "[Environment]::ProcessPath" }
		local path = vim.trim(vim.system(command, { text = true }):wait(10000).stdout or "")
		if path ~= "" then
			return path
		end
	end
	return "powershell" -- Windows PowerShell 5.1
end

return {
	{
		"TheLeoP/powershell.nvim",
		ft = "ps1",
		cond = function()
			return require("core.prereqs").has("pwsh")
		end,
		dependencies = { "mfussenegger/nvim-dap" },
		opts = function()
			return {
				shell = shell(),
				bundle_path = vim.fn.stdpath("data") .. "/mason/packages/powershell-editor-services",
				capabilities = require("cmp_nvim_lsp").default_capabilities(),
				settings = { powershell = { codeFormatting = { preset = "OTBS" } } },
			}
		end,
		keys = {
			{
				"<leader>pt",
				function()
					require("powershell").toggle_term()
				end,
				ft = "ps1",
				desc = "PowerShell: terminal",
			},
			{
				"<leader>pd",
				function()
					require("powershell").toggle_debug_term()
				end,
				ft = "ps1",
				desc = "PowerShell: debug output",
			},
		},
	},
}
