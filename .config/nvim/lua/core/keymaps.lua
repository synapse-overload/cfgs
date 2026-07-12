-- [[ Global keymaps ]]
-- Plugin-triggering maps live in their lazy specs (lua/plugins/*.lua) so the
-- plugins can lazy-load; LSP maps are bound on LspAttach in lua/plugins/lsp.lua.

-- Space is the leader, so it must not move the cursor.
vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true })

-- Remap for dealing with word wrap
vim.keymap.set("n", "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set("n", "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- Diagnostics
vim.keymap.set("n", "[d", function()
	vim.diagnostic.jump({ count = -1, float = true })
end, { desc = "Go to previous diagnostic message" })
vim.keymap.set("n", "]d", function()
	vim.diagnostic.jump({ count = 1, float = true })
end, { desc = "Go to next diagnostic message" })
vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { desc = "Open floating diagnostic message" })
vim.keymap.set("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostics list" })
vim.keymap.set("n", "<leader>kd", vim.diagnostic.hide, { desc = "[K]ill diagnostics" })
vim.keymap.set("n", "<leader>ks", vim.diagnostic.show, { desc = "[K]ill diagnostics stop" })
vim.keymap.set("n", "<leader>ke", vim.diagnostic.enable, { desc = "[K]ill diagnostics forever disable" })
vim.keymap.set("n", "<leader>kf", function()
	vim.diagnostic.enable(false)
end, { desc = "[K]ill diagnostics forever" })

-- Comma is the secondary "navigation" leader (buffer navigation).
vim.keymap.set("n", ",q", ":Bclose<CR>", { desc = "[B]uffer del" })
vim.keymap.set("n", ",l", ":bnext<CR>", { desc = "[B]uffer next" })
vim.keymap.set("n", ",h", ":bprev<CR>", { desc = "[B]uffer previous" })
-- Comma as navigation leader shadows its native "repeat last f/t/F/T
-- backwards" motion. Restore it on backslash.
vim.keymap.set({ "n", "x", "o" }, "\\", ",", { desc = "Repeat f/t/F/T backwards" })

-- Terminal
vim.keymap.set("t", "<Esc>", "<C-\\><C-n>", { desc = "Escape terminal mode" })

-- Toggle LSP inlay hints (rust-analyzer, clangd, gopls all support them)
if vim.lsp.inlay_hint then
	vim.keymap.set("n", "<leader>uh", function()
		vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
	end, { desc = "Toggle Inlay Hints" })
end
