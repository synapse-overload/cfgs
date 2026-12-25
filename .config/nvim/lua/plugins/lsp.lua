-- LSP: mason (installer) + mason-lspconfig (bridge) + nvim-lspconfig (server
-- defaults for vim.lsp.config).
--
-- Keymaps are bound by a single LspAttach autocommand — no per-server
-- on_attach functions anywhere. LspAttach fires for EVERY client, including
-- rust-analyzer started by rustaceanvim, so one autocommand covers them all.
return {
	{
		-- Lua language-server enhancements for editing this config (replaces the
		-- deprecated neodev.nvim). Pure-Lua, loads only in Lua buffers.
		"folke/lazydev.nvim",
		ft = "lua",
		opts = {
			library = {
				{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
			},
		},
	},

	-- JSON/YAML schema catalog (pure data, loads on require)
	{ "b0o/schemastore.nvim", lazy = true },

	{
		"neovim/nvim-lspconfig",
		event = { "BufReadPre", "BufNewFile" },
		dependencies = {
			{
				"williamboman/mason.nvim",
				config = function()
					require("mason").setup()
					if vim.fn.has("win32") == 1 then
						-- Debug adapters cannot start through mason's .cmd shims: put the real
						-- executables first on PATH, for nvim-dap and rustaceanvim alike.
						local packages = vim.fn.stdpath("data") .. "\\mason\\packages\\"
						for _, dir in ipairs({ "codelldb\\extension\\adapter", "netcoredbg\\netcoredbg", "delve" }) do
							vim.env.PATH = packages .. dir .. ";" .. vim.env.PATH
						end
						-- LLDB's default PDB reader crashes on Rust binaries (vadimcn/codelldb#1426).
						vim.env.LLDB_USE_NATIVE_PDB_READER = vim.env.LLDB_USE_NATIVE_PDB_READER or "0"
					end
				end,
			},
			{
				"williamboman/mason-lspconfig.nvim",
				dependencies = { "williamboman/mason.nvim" },
				opts = {
					-- Auto-install the servers we configure (clangd uses the system binary).
					-- Each server is listed with what Mason needs to install it.
					ensure_installed = (
						require("core.prereqs").keep({
							bashls = "npm",
							lua_ls = "prebuilt",
							pyright = "npm",
							gopls = "go",
							jsonls = "npm",
							yamlls = "npm",
							lemminx = "prebuilt", -- XML
							asm_lsp = "cargo", -- x86/x86-64/ARM/RISC-V assembly
							-- No entry in `servers` below: the nvim-lspconfig defaults are enough.
							vtsls = "npm", -- TypeScript / JavaScript
							eslint = "npm",
							roslyn_ls = "dotnet", -- C#
							powershell_es = "pwsh", -- started by powershell.nvim
						})
					),
					-- On 0.11 mason-lspconfig auto-enables installed servers via vim.lsp.enable.
					-- Exclude the servers that rustaceanvim and powershell.nvim start themselves.
					automatic_enable = { exclude = { "rust_analyzer", "powershell_es" } },
				},
			},
			-- LSP progress messages in the corner
			{ "j-hui/fidget.nvim", opts = {} },
			"hrsh7th/cmp-nvim-lsp",
			"b0o/schemastore.nvim",
			"folke/lazydev.nvim",
		},
		config = function()
			-- [[ LSP Attachment and Keybindings ]] See `:help LspAttach`
			vim.api.nvim_create_autocmd("LspAttach", {
				desc = "LSP actions and keybindings",
				group = vim.api.nvim_create_augroup("UserLspAttach", { clear = true }),
				callback = function(event)
					local bufnr = event.buf

					local nmap = function(keys, func, desc)
						if desc then
							desc = "LSP: " .. desc
						end
						vim.keymap.set("n", keys, func, { buffer = bufnr, desc = desc })
					end

					nmap("<leader>rn", vim.lsp.buf.rename, "[R]e[n]ame")
					nmap("<leader>ca", vim.lsp.buf.code_action, "[C]ode [A]ction")
					nmap("gd", require("telescope.builtin").lsp_definitions, "[G]oto [D]efinition")
					nmap("gr", require("telescope.builtin").lsp_references, "[G]oto [R]eferences")
					nmap("gI", require("telescope.builtin").lsp_implementations, "[G]oto [I]mplementation")
					nmap("<leader>D", require("telescope.builtin").lsp_type_definitions, "Type [D]efinition")
					nmap("<leader>ds", require("telescope.builtin").lsp_document_symbols, "[D]ocument [S]ymbols")
					nmap(
						"<leader>ws",
						require("telescope.builtin").lsp_dynamic_workspace_symbols,
						"[W]orkspace [S]ymbols"
					)
					nmap("K", vim.lsp.buf.hover, "Hover Documentation")
					nmap("<C-k>", vim.lsp.buf.signature_help, "Signature Documentation")
					nmap("gD", vim.lsp.buf.declaration, "[G]oto [D]eclaration")
					nmap("<leader>wa", vim.lsp.buf.add_workspace_folder, "[W]orkspace [A]dd Folder")
					nmap("<leader>wr", vim.lsp.buf.remove_workspace_folder, "[W]orkspace [R]emove Folder")
					nmap("<leader>wl", function()
						vim.print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
					end, "[W]orkspace [L]ist Folders")

					-- Format just the visual selection through the LSP (,cf)
					vim.keymap.set("v", ",cf", vim.lsp.buf.format, { buffer = bufnr, desc = "Format with LSP" })
				end,
			})

			-- nvim-cmp advertises extra completion capabilities; broadcast them to every server.
			local capabilities = vim.lsp.protocol.make_client_capabilities()
			capabilities = require("cmp_nvim_lsp").default_capabilities(capabilities)

			-- Per-server overrides. The key is the server name used by `vim.lsp.config`/`vim.lsp.enable`.
			-- NOTE: Rust is intentionally absent here — rustaceanvim owns rust-analyzer and starts
			-- it itself (see lua/plugins/rust.lua); adding rust_analyzer here would create a
			-- duplicate LSP client.
			local servers = {
				bashls = {},

				lua_ls = {
					settings = {
						Lua = {
							diagnostics = { globals = { "vim" } },
							-- lazydev.nvim provides the runtime/plugin libraries on demand,
							-- so no eager workspace.library scan is needed here.
							workspace = { checkThirdParty = false },
						},
					},
				},

				pyright = {
					settings = {
						python = {
							analysis = {
								typeCheckingMode = "basic",
								autoSearchPaths = true,
								useLibraryCodeForTypes = true,
							},
						},
					},
				},

				-- Go (gopls). Requires the Go toolchain + gopls binary installed.
				gopls = {
					settings = {
						gopls = {
							analyses = { unusedparams = true },
							staticcheck = true,
							gofumpt = true,
						},
					},
				},

				jsonls = {
					settings = {
						json = {
							schemas = require("schemastore").json.schemas(),
							validate = { enable = true },
						},
					},
				},

				yamlls = {
					settings = {
						redhat = { telemetry = { enabled = false } },
						yaml = {
							-- Use schemastore.nvim instead of the builtin fetcher
							-- (must be disabled with an empty url for the override to work).
							schemaStore = { enable = false, url = "" },
							schemas = require("schemastore").yaml.schemas(),
						},
					},
				},

				-- XML (validation, XSD-aware completion, formatting for :Format's LSP fallback)
				lemminx = {},

				-- Assembly. asm-lsp serves x86/x86-64, ARM/AArch64, RISC-V and more;
				-- the architecture can be pinned per project with a .asm-lsp.toml at
				-- the repo root. Filetype detection (nasm vs GNU as) lives in
				-- lua/core/filetypes.lua.
				asm_lsp = {
					filetypes = { "asm", "nasm", "vmasm" },
				},

				clangd = {
					-- clangd's default filetypes (c, cpp, objc, objcpp, cuda, proto) are correct;
					-- header files inherit the c/cpp filetype, so indexing starts even when the
					-- first file opened is a lone .h — no override needed.
					-- utf-16 offset encoding avoids the "multiple offset encodings" warning when
					-- clangd shares a buffer with another client.
					capabilities = { offsetEncoding = { "utf-16" } },
					cmd = {
						"clangd",
						"--background-index",
						"--clang-tidy",
						"--completion-style=detailed",
						"--header-insertion=iwyu",
						"--function-arg-placeholders",
						"--fallback-style=llvm",
						"--all-scopes-completion",
						"--header-insertion-decorators",
						"--limit-references=0",
						-- Trust the GCC / ccache drivers used in compile_commands.json so clangd
						-- picks up the right system include paths for C++20.
						"--query-driver=/usr/bin/g++,/usr/bin/gcc,/usr/lib64/ccache/*",
					},
				},
			}

			-- Configure and enable each server (merging on top of nvim-lspconfig's
			-- defaults). Enabling servers that mason-lspconfig already auto-enabled
			-- is a no-op; the explicit loop also covers non-mason servers (clangd).
			for server_name, config in pairs(servers) do
				config.capabilities = vim.tbl_deep_extend("force", {}, capabilities, config.capabilities or {})
				vim.lsp.config(server_name, config)
				-- Skip servers that are not installed; mason-lspconfig enables its own
				-- once their install finishes.
				local cmd = vim.lsp.config[server_name].cmd
				if type(cmd) ~= "table" or vim.fn.executable(cmd[1]) == 1 then
					vim.lsp.enable(server_name)
				end
			end
		end,
	},
}
