return {
	{
		-- Roslyn language server (the one VS Code's C# extension uses).
		-- Needs the .NET SDK; the server is installed by mason.
		"seblyng/roslyn.nvim",
		ft = "cs",
		cond = function()
			return require("core.tools").has("dotnet")
		end,
		dependencies = { "neovim/nvim-lspconfig" },
		config = function(_, opts)
			vim.lsp.config("roslyn", {
				settings = {
					["csharp|inlay_hints"] = {
						csharp_enable_inlay_hints_for_implicit_object_creation = true,
						csharp_enable_inlay_hints_for_implicit_variable_types = true,
					},
					["csharp|code_lens"] = {
						dotnet_enable_references_code_lens = true,
						dotnet_enable_tests_code_lens = true,
					},
				},
			})
			require("roslyn").setup(opts)
			-- Code lenses carry roslyn's "Run Test" / "Debug Test" actions.
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("UserRoslyn", { clear = true }),
				callback = function(event)
					local client = vim.lsp.get_client_by_id(event.data.client_id)
					if client and client.name == "roslyn" then
						vim.lsp.codelens.enable(true, { bufnr = event.buf })
					end
				end,
			})
		end,
		opts = {},
	},
}
