--- The PowerShell to run. Neovim cannot start a Microsoft Store (MSIX) `pwsh`,
--- because the PATH entry is a zero-byte "app execution alias". cmd.exe can, so
--- ask it where the real one is. (Asked on every load: the folder is versioned.)
local function powershell_exe()
	if vim.fn.executable("pwsh") == 1 then
		return "pwsh"
	end
	if require("core.tools").is_win then
		local ok, result = pcall(function()
			return vim.system({
				"cmd.exe",
				"/d",
				"/c",
				"pwsh",
				"-NoProfile",
				"-NonInteractive",
				"-Command",
				"[Environment]::ProcessPath",
			}, { text = true }):wait(10000)
		end)
		local path = ok and vim.trim(result.stdout or "") or ""
		if path ~= "" and vim.fn.executable(path) == 1 then
			return path
		end
	end
	return "powershell" -- Windows PowerShell 5.1
end

return {
	{
		-- PowerShell: language server (with PSScriptAnalyzer), extension terminal
		-- and debugger, all from PowerShell Editor Services.
		"TheLeoP/powershell.nvim",
		ft = "ps1",
		cond = function()
			return require("core.tools").has("pwsh", "powershell")
		end,
		dependencies = { "mfussenegger/nvim-dap", "saghen/blink.cmp", "neovim/nvim-lspconfig" },
		opts = function()
			return {
				shell = powershell_exe(),
				bundle_path = require("core.tools").pkg("powershell-editor-services"),
				capabilities = require("blink.cmp").get_lsp_capabilities(),
				-- The server's own default puts every "{" on its own line; these
				-- are VS Code's defaults ("one true brace style").
				settings = {
					powershell = {
						codeFormatting = {
							preset = "OTBS",
							openBraceOnSameLine = true,
							newLineAfterOpenBrace = true,
							newLineAfterCloseBrace = false,
							whitespaceBeforeOpenBrace = true,
							whitespaceBeforeOpenParen = true,
							whitespaceAroundOperator = true,
							whitespaceAfterSeparator = true,
						},
					},
				},
			}
		end,
		keys = {
			{
				"<leader>pt",
				function()
					require("powershell").toggle_term()
				end,
				ft = "ps1",
				desc = "PowerShell: extension terminal",
			},
			{
				"<leader>pd",
				function()
					require("powershell").toggle_debug_term()
				end,
				ft = "ps1",
				desc = "PowerShell: debug terminal",
			},
			{
				"g=",
				function()
					return require("powershell").eval_operator()
				end,
				ft = "ps1",
				mode = { "n", "x" },
				expr = true,
				desc = "PowerShell: evaluate",
			},
		},
	},
}
