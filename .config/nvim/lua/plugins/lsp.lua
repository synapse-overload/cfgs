-- LSP: mason installs the servers, nvim-lspconfig supplies their defaults for
-- the built-in vim.lsp.config / vim.lsp.enable.
--
-- Keymaps are bound by a single LspAttach autocommand, which also covers the
-- clients started by rustaceanvim, roslyn.nvim and powershell.nvim.

--- Lazy wrapper so telescope only loads when a picker is actually used.
local function picker(name)
	return function()
		require("telescope.builtin")[name]()
	end
end

local function on_attach(event)
	local buf = event.buf
	local client = vim.lsp.get_client_by_id(event.data.client_id)
	if not client then
		return
	end

	local function nmap(keys, func, desc)
		vim.keymap.set("n", keys, func, { buf = buf, desc = "LSP: " .. desc })
	end

	nmap("gd", picker("lsp_definitions"), "[G]oto [D]efinition")
	nmap("gr", picker("lsp_references"), "[G]oto [R]eferences")
	nmap("gI", picker("lsp_implementations"), "[G]oto [I]mplementation")
	nmap("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
	nmap("<leader>D", picker("lsp_type_definitions"), "Type [D]efinition")
	nmap("<leader>ds", picker("lsp_document_symbols"), "[D]ocument [S]ymbols")
	nmap("<leader>ws", picker("lsp_dynamic_workspace_symbols"), "[W]orkspace [S]ymbols")
	nmap("K", vim.lsp.buf.hover, "Hover Documentation")
	nmap("<C-k>", vim.lsp.buf.signature_help, "Signature Documentation")
	nmap("<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")
	nmap("<leader>wa", vim.lsp.buf.add_workspace_folder, "[W]orkspace [A]dd Folder")
	nmap("<leader>wr", vim.lsp.buf.remove_workspace_folder, "[W]orkspace [R]emove Folder")
	nmap("<leader>wl", function()
		vim.print(vim.lsp.buf.list_workspace_folders())
	end, "[W]orkspace [L]ist Folders")

	if client.name == "rust-analyzer" then
		nmap("<leader>ca", function()
			vim.cmd.RustLsp("codeAction") -- keeps rust-analyzer's grouped actions
		end, "[C]ode [A]ction")
	else
		nmap("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction")
	end
	vim.keymap.set("x", "<leader>ca", vim.lsp.buf.code_action, { buf = buf, desc = "LSP: [C]ode [A]ction" })

	-- basedpyright gives the better hover; ruff is there for lint and format.
	if client.name == "ruff" then
		client.server_capabilities.hoverProvider = false
	end
end

--- Major version and folder of the TypeScript installed in the project, if any.
local function ts_install(root)
	local dirs = { root }
	for parent in vim.fs.parents(root) do
		dirs[#dirs + 1] = parent
	end
	for _, dir in ipairs(dirs) do
		local package = vim.fs.joinpath(dir, "node_modules", "typescript")
		local file = io.open(vim.fs.joinpath(package, "package.json"))
		if file then
			local ok, json = pcall(vim.json.decode, file:read("*a"))
			file:close()
			local version = ok and vim.version.parse(json.version or "")
			if version then
				return version.major, package
			end
			return
		end
	end
end

--- TypeScript 7 ships its own language server (`tsc --lsp`) and has no tsserver,
--- so those projects get "tsc"; everything else gets vtsls. Never both.
local function typescript_root(wants_native)
	return function(bufnr, on_dir)
		if vim.fs.root(bufnr, { "deno.json", "deno.jsonc", "deno.lock" }) then
			return
		end
		local locks = { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" }
		local root = vim.fs.root(bufnr, { locks, { "package.json", "tsconfig.json", "jsconfig.json" }, { ".git" } })
			or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
		if ((ts_install(root) or 0) >= 7) == wants_native then
			on_dir(root)
		end
	end
end

--- Start the project's own TypeScript 7. Through node, so that no shell shim or
--- global install is needed.
local function tsc_cmd(dispatchers, config)
	local _, package = ts_install(config.root_dir)
	return vim.lsp.rpc.start({ "node", vim.fs.joinpath(package, "bin", "tsc"), "--lsp", "--stdio" }, dispatchers)
end

return {
	{ "mason-org/mason.nvim", lazy = false, priority = 900, opts = { ui = { border = "rounded" } } },

	{
		"WhoIsSethDaniel/mason-tool-installer.nvim",
		lazy = false,
		dependencies = { "mason-org/mason.nvim" },
		config = function()
			local tools = require("core.tools")
			vim.api.nvim_create_user_command("ToolsLock", tools.write_lock, {
				desc = "Record the installed tool versions in mason-lock.json",
			})
			require("mason-tool-installer").setup({
				ensure_installed = tools.locked(),
				-- Not in headless runs: quitting would cut installs off half way.
				-- (`:MasonToolsInstallSync` installs from a script.)
				run_on_start = #vim.api.nvim_list_uis() > 0,
				integrations = { ["mason-lspconfig"] = false, ["mason-nvim-dap"] = false },
			})
		end,
	},

	{
		-- Lua language-server knowledge of the Neovim API and plugins.
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } } },
		},
	},

	-- JSON/YAML schema catalog
	{ "b0o/schemastore.nvim", lazy = true },

	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = {
			"mason-org/mason.nvim",
			"saghen/blink.cmp",
			"b0o/schemastore.nvim",
			{ "j-hui/fidget.nvim", opts = {} }, -- LSP progress messages
		},
		config = function()
			vim.api.nvim_create_autocmd("LspAttach", {
				desc = "LSP actions and keybindings",
				group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
				callback = on_attach,
			})

			vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })

			local clangd_cmd = {
				"clangd",
				"--background-index",
				"--clang-tidy",
				"--completion-style=detailed",
				"--header-insertion=iwyu",
				"--function-arg-placeholders=1",
				"--fallback-style=llvm",
				"--all-scopes-completion",
				"--header-insertion-decorators",
				"--limit-references=0",
			}
			if not require("core.tools").is_win then
				-- Trust the GCC / ccache drivers named in compile_commands.json.
				table.insert(clangd_cmd, "--query-driver=/usr/bin/g++,/usr/bin/gcc,/usr/lib64/ccache/*")
			end

			-- Per-server overrides on top of nvim-lspconfig's defaults. Rust, C# and
			-- PowerShell are absent: their plugins start those servers themselves.
			local servers = {
				asm_lsp = { filetypes = { "asm", "nasm", "vmasm" } },
				basedpyright = {
					settings = {
						basedpyright = {
							disableOrganizeImports = true, -- ruff does this
							analysis = {
								typeCheckingMode = "basic",
								autoSearchPaths = true,
								useLibraryCodeForTypes = true,
							},
						},
					},
				},
				bashls = {},
				clangd = { cmd = clangd_cmd },
				eslint = {},
				gopls = {
					settings = {
						gopls = { analyses = { unusedparams = true }, staticcheck = true, gofumpt = true },
					},
				},
				jsonls = {
					settings = {
						json = { schemas = require("schemastore").json.schemas(), validate = { enable = true } },
					},
				},
				lemminx = {},
				lua_ls = {
					settings = {
						Lua = {
							diagnostics = { globals = { "vim" } },
							hint = { enable = true },
							workspace = { checkThirdParty = false },
						},
					},
				},
				ruff = {},
				tsc = { cmd = tsc_cmd, root_dir = typescript_root(true) },
				vtsls = {
					root_dir = typescript_root(false),
					-- the project's TypeScript, so errors match its build
					settings = { vtsls = { autoUseWorkspaceTsdk = true } },
				},
				yamlls = {
					settings = {
						redhat = { telemetry = { enabled = false } },
						yaml = {
							schemaStore = { enable = false, url = "" }, -- schemastore.nvim instead
							schemas = require("schemastore").yaml.schemas(),
						},
					},
				},
			}

			for name, config in pairs(servers) do
				vim.lsp.config(name, config)
			end
			vim.lsp.enable(vim.tbl_keys(servers))
		end,
	},
}
