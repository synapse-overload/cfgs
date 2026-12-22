return {
	{
		-- Asynchronous linters that complement LSP diagnostics.
		-- NOTE: shellcheck stays in ensure_installed but is NOT wired here:
		-- bashls picks it up from PATH and surfaces its diagnostics itself, so
		-- running it through nvim-lint too would duplicate every warning.
		"mfussenegger/nvim-lint",
		event = { "BufReadPost", "BufNewFile" },
		config = function()
			local lint = require("lint")

			-- Add standalone linters here as needed, e.g.:
			--   lint.linters_by_ft = { dockerfile = { "hadolint" } }
			lint.linters_by_ft = {}

			vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave" }, {
				group = vim.api.nvim_create_augroup("UserLint", { clear = true }),
				callback = function()
					local linters = lint.linters_by_ft[vim.bo.filetype]
					if linters and #linters > 0 then
						lint.try_lint()
					end
				end,
			})
		end,
	},

	{
		"rshkarin/mason-nvim-lint",
		event = "VeryLazy",
		dependencies = {
			"williamboman/mason.nvim",
			"mfussenegger/nvim-lint",
		},
		opts = {
			-- shellcheck is used by bashls, not by nvim-lint (see note above)
			ensure_installed = (require("core.prereqs").keep({ shellcheck = "prebuilt" })),
			automatic_installation = false,
			quiet_mode = false,
		},
	},
}
