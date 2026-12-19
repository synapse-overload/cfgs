-- [[ Options ]] See `:help vim.o`
local o = vim.opt

-- No plugin here needs the perl or ruby providers.
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

o.number = true
o.relativenumber = true
o.mouse = "a"
o.clipboard = "unnamedplus" -- share the OS clipboard
o.ignorecase = true -- \C forces case-sensitive
o.smartcase = true -- a capital in the pattern does too
o.termguicolors = true
o.signcolumn = "yes"
o.cursorline = true
o.scrolloff = 8
o.sidescrolloff = 8
o.wrap = true
o.breakindent = true

-- 2 spaces by default; 4-wide languages are set in core/autocmds.lua and
-- guess-indent overrides both for files that already have a style.
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.softtabstop = 2
o.smartindent = true

o.splitright = true
o.splitbelow = true
o.equalalways = false -- don't re-balance windows on split/close

o.undofile = true
o.updatetime = 250
o.timeoutlen = 500
o.completeopt = "menu,menuone,noselect"
o.winborder = "rounded"

vim.diagnostic.config({
	severity_sort = true,
	signs = true,
	underline = true,
	update_in_insert = false,
	float = { border = "rounded", source = "if_many" },
	-- [d and ]d (built in since 0.11) open the float for the diagnostic they land on.
	jump = {
		on_jump = function(diagnostic, bufnr)
			if diagnostic then
				vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
			end
		end,
	},
})
