-- Entry point. Configuration lives in:
--   lua/core/*    -- options, keymaps, autocmds, filetypes, lazy bootstrap, tool paths
--   lua/plugins/* -- one file per concern, auto-imported by lazy.nvim
--   lua/dbg/*     -- debugger (DAP) setup, one file per language
--
-- Leader layout (intentional, do not "fix"):
--   Space -> primary leader (<leader>)
--   Comma -> secondary navigation leader (buffer nav, ,cf format-selection);
--            its native "repeat f/t/F/T backwards" motion is remapped to \

if vim.fn.has("nvim-0.12") == 0 then
	error("This config needs Neovim 0.12 or newer")
end

-- Leaders must be set before lazy.nvim and any plugin loads.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("core.options")
require("core.filetypes")
require("core.keymaps")
require("core.autocmds")
require("core.lazy")
