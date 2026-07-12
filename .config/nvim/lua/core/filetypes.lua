-- [[ Filetype tweaks ]]
-- Assembly: distinguish NASM from GNU as (x86 AT&T / ARM / AArch64) so
-- treesitter picks the right parser and asm-lsp gets a correct filetype.
--   *.s / *.S      -> "asm" (GNU as; ARM assembly normally ships as .s/.S)
--   *.nasm         -> "nasm"
--   *.asm          -> content sniff: NASM directives => "nasm", else "asm"
-- An explicit `let g:asmsyntax=...` still wins.

local function detect_asm(_, bufnr)
	if vim.g.asmsyntax and vim.g.asmsyntax ~= "" then
		return vim.g.asmsyntax
	end
	local lines = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, 100, false), "\n"):lower()
	-- NASM fingerprints: %-prefixed preprocessor, section/bits/global directives
	if
		lines:match("%%macro")
		or lines:match("%%include")
		or lines:match("%%define")
		or lines:match("section%s+%.%a")
		or lines:match("segment%s+%.%a")
		or lines:match("bits%s+%d%d")
		or lines:match("global%s+_?%a")
	then
		return "nasm"
	end
	return "asm"
end

vim.filetype.add({
	extension = {
		nasm = "nasm",
		asm = detect_asm,
	},
})
