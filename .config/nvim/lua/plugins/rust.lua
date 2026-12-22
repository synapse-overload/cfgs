return {
	{
		-- Rust: rust-analyzer lifecycle, :RustLsp commands, DAP integration.
		-- Pinned to the v8 line: that is the last series supporting Neovim 0.11.
		-- (current/main requires Neovim 0.12+.)
		"mrcjkb/rustaceanvim",
		version = "^8",
		-- Upstream guidance: the plugin is already lazy (pure ftplugin);
		-- do not lazy-load it via lazy.nvim.
		lazy = false,
		init = function()
			vim.g.rustaceanvim = {
				-- LSP keymaps come from the shared `LspAttach` autocommand in
				-- lua/plugins/lsp.lua (no per-server on_attach needed).
				-- rust-analyzer is started by rustaceanvim itself.
				server = {
					default_settings = {
						["rust-analyzer"] = {},
					},
				},
				-- DAP integration discovers the mason-installed codelldb adapter.
				dap = {},
			}
			-- Without rust-analyzer, stay quiet instead of erroring on every .rs file.
			if not require("core.prereqs").has("rust-analyzer") then
				vim.g.rustaceanvim = { server = { auto_attach = false } }
			end
		end,
	},
}
