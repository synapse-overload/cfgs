return {
	{
		-- Formatting via external tools, with LSP fallback (:Format).
		-- lazy.nvim registers stubs for the commands below, so the plugin loads
		-- on first :Format even though the real command is created in config().
		"stevearc/conform.nvim",
		cmd = { "Format", "ConformInfo" },
		config = function()
			local prettier = { "prettierd", "prettier", stop_after_first = true }
			require("conform").setup({
				formatters_by_ft = {
					lua = { "stylua" },
					-- Conform runs multiple formatters sequentially
					python = { "black", "isort" },
					-- stop_after_first: run only the first available formatter
					javascript = prettier,
					javascriptreact = prettier,
					typescript = prettier,
					typescriptreact = prettier,
					markdown = prettier,
					yaml = { "yamlfmt" },
					sh = { "shfmt" },
					zsh = { "shfmt" },
					json = { "fixjson" },
					c = { "clang-format" },
					cpp = { "clang-format" },
					go = { "goimports", "gofmt" },
					-- xml: no entry on purpose — :Format falls back to lemminx (LSP).
					-- rust: no entry on purpose — :Format falls back to rust-analyzer.
				},
			})

			require("conform").formatters.shfmt = {
				prepend_args = { "-i", "2" },
				-- The base args are { "-filename", "$FILENAME" } so the final args will be
				-- { "-i", "2", "-filename", "$FILENAME" }
			}

			-- :Format — whole buffer, or the given range (:'<,'>Format)
			vim.api.nvim_create_user_command("Format", function(args)
				local range = nil
				if args.count ~= -1 then
					local end_line = vim.api.nvim_buf_get_lines(0, args.line2 - 1, args.line2, true)[1]
					range = {
						start = { args.line1, 0 },
						["end"] = { args.line2, end_line:len() },
					}
				end
				require("conform").format({ async = true, lsp_fallback = true, range = range })
			end, { range = true })
		end,
	},

	{
		-- Auto-install the formatters conform references, via mason.
		-- Loads (and thus loads conform) shortly after startup, off the critical path.
		"zapling/mason-conform.nvim",
		event = "VeryLazy",
		dependencies = {
			"williamboman/mason.nvim",
			"stevearc/conform.nvim",
		},
		opts = function()
			-- Skip formatters whose installer is missing (see :Prereqs).
			local _, blocked = require("core.prereqs").keep({
				stylua = "prebuilt",
				black = "python",
				isort = "python",
				prettierd = "npm",
				prettier = "npm",
				yamlfmt = "prebuilt",
				shfmt = "prebuilt",
				fixjson = "npm",
				["clang-format"] = "python",
				goimports = "go",
			})
			return { ignore_install = blocked }
		end,
	},
}
