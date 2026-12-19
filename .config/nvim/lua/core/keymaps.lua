-- [[ Global keymaps ]]
-- Plugin maps live in their lazy specs (lua/plugins/*.lua) so the plugins can
-- lazy-load; LSP maps are bound on LspAttach in lua/plugins/lsp.lua.
local map = vim.keymap.set

-- Space is the leader, so it must not move the cursor. ("x", not "v": in select
-- mode a space has to reach the snippet placeholder being typed over.)
map({ "n", "x" }, "<Space>", "<Nop>", { silent = true })

-- Move by screen line when a line is wrapped
map("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
map("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })
-- <leader>w is the workspace prefix and <leader>q the diagnostics list, so
-- writing and quitting are on the capitals.
map("n", "<leader>W", "<cmd>write<cr>", { desc = "Write buffer" })
map("n", "<leader>Q", "<cmd>quit<cr>", { desc = "Quit window" })

-- Splits. In buffers with a language server <C-k> is signature help instead
-- (lua/plugins/lsp.lua); <C-w>k still moves up there.
map("n", "<C-h>", "<C-w>h", { desc = "Focus left split" })
map("n", "<C-j>", "<C-w>j", { desc = "Focus lower split" })
map("n", "<C-k>", "<C-w>k", { desc = "Focus upper split" })
map("n", "<C-l>", "<C-w>l", { desc = "Focus right split" })

-- Diagnostics ([d / ]d are Neovim defaults, see core/options.lua)
map("n", "<leader>e", vim.diagnostic.open_float, { desc = "Open floating diagnostic message" })
map("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostics list" })
map("n", "<leader>kd", function()
	vim.diagnostic.hide()
end, { desc = "[K]ill diagnostics (hide)" })
map("n", "<leader>ks", function()
	vim.diagnostic.show()
end, { desc = "[K]ill diagnostics stop (show)" })
map("n", "<leader>ke", function()
	vim.diagnostic.enable(true)
end, { desc = "[K]ill diagnostics: enable again" })
map("n", "<leader>kf", function()
	vim.diagnostic.enable(false)
end, { desc = "[K]ill diagnostics forever" })

-- Comma is the secondary "navigation" leader (buffer navigation).
map("n", ",q", "<cmd>Bclose<cr>", { desc = "[B]uffer del" })
map("n", ",l", "<cmd>bnext<cr>", { desc = "[B]uffer next" })
map("n", ",h", "<cmd>bprevious<cr>", { desc = "[B]uffer previous" })
-- That shadows the native "repeat last f/t/F/T backwards". Restore it on backslash.
map({ "n", "x", "o" }, "\\", ",", { desc = "Repeat f/t/F/T backwards" })

-- Terminal
map("t", "<Esc>", "<C-\\><C-n>", { desc = "Escape terminal mode" })

-- Toggle LSP inlay hints
map("n", "<leader>uh", function()
	vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, { desc = "Toggle Inlay Hints" })

-- "gr" is mapped to "references" on LspAttach. Neovim's own grn/gra/grr/... maps
-- share that prefix and would make "gr" wait for timeoutlen, so drop them
-- (rename and code action are on <leader>rn and <leader>ca).
for _, lhs in ipairs({ "grn", "gra", "grr", "gri", "grt", "grx" }) do
	pcall(vim.keymap.del, "n", lhs)
end
pcall(vim.keymap.del, "x", "gra")
