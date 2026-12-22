-- Entry point. Configuration lives in:
--   lua/core/*    -- options, keymaps, autocmds, filetype tweaks, lazy bootstrap
--   lua/plugins/* -- one file per concern, auto-imported by lazy.nvim
--
-- Leader layout (intentional, do not "fix"):
--   Space -> primary leader (<leader>)
--   Comma -> secondary navigation leader (buffer nav, ,cf format-selection);
--            its native "repeat f/t/F/T backwards" motion is remapped to \

-- Leaders must be set before lazy.nvim and any plugin loads.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("core.options")
require("core.filetypes")
require("core.keymaps")
require("core.autocmds")
require("core.prereqs").setup()
require("core.lazy")
