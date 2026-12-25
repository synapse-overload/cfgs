-- [[ Autocommands ]]

-- Highlight on yank. See `:help vim.hl.on_yank()`
local highlight_group = vim.api.nvim_create_augroup("YankHighlight", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
	callback = function()
		(vim.hl.hl_op or vim.hl.on_yank)() -- on_yank is deprecated since 0.13
	end,
	group = highlight_group,
	pattern = "*",
})

-- Built-in gdb integration (:Termdebug). Complements DAP; handy for quick runs.
vim.cmd([[
  packadd termdebug
  au User TermdebugStartPost vertical resize 50
  let g:termdebug_wide=1
]])
