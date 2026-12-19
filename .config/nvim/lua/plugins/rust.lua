return {
	{
		-- rust-analyzer lifecycle, :RustLsp commands, DAP integration.
		-- rust-analyzer itself comes from rustup, so it matches the toolchain.
		"mrcjkb/rustaceanvim",
		version = "^9",
		lazy = false, -- already lazy (it is a filetype plugin)
		init = function()
			vim.g.rustaceanvim = function()
				return {
					tools = { float_win_config = { border = "rounded" } },
					server = {
						default_settings = {
							["rust-analyzer"] = {
								cargo = { allFeatures = true, buildScripts = { enable = true } },
								checkOnSave = true,
								check = { command = "clippy" },
								procMacro = { enable = true },
								lens = { enable = true },
								inlayHints = {
									bindingModeHints = { enable = true },
									closureReturnTypeHints = { enable = "always" },
								},
							},
						},
					},
					-- Point at codelldb.exe directly: the mason .cmd shim is unreliable on Windows.
					dap = { adapter = require("dbg.codelldb").adapter() },
				}
			end
		end,
		keys = {
			{ "<leader>rs", "<cmd>RustLsp hover actions<cr>", ft = "rust", desc = "Rust hover/actions" },
			{ "<leader>rR", "<cmd>RustLsp runnables<cr>", ft = "rust", desc = "Rust runnables" },
			{ "<leader>rD", "<cmd>RustLsp debuggables<cr>", ft = "rust", desc = "Rust debuggables" },
			{ "<leader>rm", "<cmd>RustLsp expandMacro<cr>", ft = "rust", desc = "Expand Rust macro" },
		},
	},
}
