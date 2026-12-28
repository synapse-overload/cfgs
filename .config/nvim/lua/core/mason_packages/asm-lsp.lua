-- asm-lsp, built without OpenSSL.
--
-- The official recipe runs `cargo install --locked`, and the lock file of
-- asm-lsp 0.10.1 pins openssl-sys 0.9.107, which refuses to build against
-- OpenSSL 4 (Fedora 45). It also needs the OpenSSL headers on every Linux
-- system. The server never uses them: only reqwest's default TLS feature pulls
-- OpenSSL in, for a download that is not part of the installed program. So
-- build the same release with that feature off.
--
-- Remove this file and its entry in init.lua once a release of asm-lsp builds
-- with OpenSSL 4: https://github.com/bergercookie/asm-lsp/issues/321
local REPO = "https://github.com/bergercookie/asm-lsp"
local VERSION = "0.10.1"
local COMMIT = "bacbe5eedfbfc202afe8f517faef2d5b9152bf95" -- tag v0.10.1

local MANIFEST = "src/asm-lsp/Cargo.toml"
local REQWEST = 'reqwest = { version = "0.12.8", '

--- Mason runs this in the package's staging directory; a failed command raises.
local function install(ctx)
	ctx.spawn.git({ "init", "--quiet", "src" })
	ctx.spawn.git({ "-C", "src", "fetch", "--depth", "1", REPO, COMMIT })
	ctx.spawn.git({ "-C", "src", "checkout", "--quiet", "FETCH_HEAD" })

	local manifest = ctx.fs:read_file(MANIFEST)
	local first, last = manifest:find(REQWEST, 1, true)
	assert(first, "asm-lsp: the reqwest dependency is not where this recipe expects it")
	ctx.fs:write_file(MANIFEST, manifest:sub(1, last) .. "default-features = false, " .. manifest:sub(last + 1))

	-- Not --locked: Cargo has to drop the TLS crates from the lock file. It keeps
	-- the pinned version of everything else.
	ctx.spawn.cargo({ "install", "--root", ".", "--path", "src/asm-lsp" })
	ctx.fs:rmrf("src")
end

return {
	name = "asm-lsp",
	description = "Language server for NASM/GAS/GO Assembly.",
	homepage = REPO,
	licenses = { "BSD-2-Clause" },
	languages = { "Assembly" },
	categories = { "LSP" },
	source = {
		id = "pkg:mason/asm-lsp@" .. VERSION,
		install = install,
	},
	schemas = {
		lsp = "https://raw.githubusercontent.com/bergercookie/asm-lsp/v{{version}}/asm-lsp_config_schema.json",
	},
	bin = { ["asm-lsp"] = "cargo:asm-lsp" },
	neovim = { lspconfig = "asm_lsp" },
}
