-- [[ Autocommands ]]
local group = vim.api.nvim_create_augroup("UserConfig", { clear = true })

-- Highlight on yank. (on_yank was renamed to hl_op in 0.13.)
vim.api.nvim_create_autocmd("TextYankPost", {
	group = group,
	callback = function()
		(vim.hl.hl_op or vim.hl.on_yank)()
	end,
})

-- Languages whose convention is 4 columns. (Python and Rust ftplugins already
-- set this; guess-indent runs later and wins for files with their own style.)
vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = { "c", "cpp", "cs", "ps1", "go", "asm", "nasm" },
	callback = function()
		vim.bo.shiftwidth = 4
		vim.bo.tabstop = 4
		vim.bo.softtabstop = 4
	end,
})

-- Built-in gdb integration (:Termdebug). Complements DAP where gdb exists.
if vim.fn.executable("gdb") == 1 then
	vim.g.termdebug_wide = 1
	vim.cmd.packadd("termdebug")
	vim.api.nvim_create_autocmd("User", {
		group = group,
		pattern = "TermdebugStartPost",
		command = "vertical resize 50",
	})
end
