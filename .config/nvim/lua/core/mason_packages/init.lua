-- [[ Mason package overrides ]]
-- A Mason registry that is searched before the official one (see `registries`
-- in plugins/lsp.lua). Use it when an official package does not install on some
-- systems and the fix has not reached Mason or the tool itself yet.
-- Each entry maps a Mason package name to the module holding its recipe.
return {
	["asm-lsp"] = "core.mason_packages.asm-lsp",
}
