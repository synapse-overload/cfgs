# Neovim configuration

Neovim 0.12+ on Windows 11 and Linux. Plugins are managed by
[lazy.nvim](https://github.com/folke/lazy.nvim), tools by
[mason.nvim](https://github.com/mason-org/mason.nvim).

```
init.lua
lua/core/     options, keymaps, autocmds, filetypes, lazy bootstrap, tool list
lua/plugins/  one file per concern
lua/dbg/      debugger setup per language
```

## Languages

| Language | Server | Lint | Format | Debugger |
|---|---|---|---|---|
| Python | basedpyright + ruff | ruff | ruff | debugpy |
| Rust | rust-analyzer (rustup) via rustaceanvim | clippy | rustfmt | codelldb |
| C / C++ | clangd | clang-tidy, warnings | clang-format | codelldb |
| Lua | lua_ls + lazydev | lua_ls | stylua | one-small-step-for-vimkind |
| PowerShell | PowerShell Editor Services | PSScriptAnalyzer | server | server |
| C# | roslyn | Roslyn analyzers | server | netcoredbg |
| TypeScript / JavaScript | vtsls, or `tsc` for TypeScript 7 projects; eslint | eslint (needs a project config) | prettier | js-debug |

Also: Go, Bash, JSON, YAML, XML, assembly, Markdown.

## Keys

`Space` is the leader, `,` the second one (its usual "repeat f/t backwards" is on `\`).
Press either and wait to see what follows.

| Keys | Action |
|---|---|
| `,h` `,l` `,q` | previous / next buffer, delete buffer |
| `,cf` (visual) | format the selected lines |
| `Space q` / `Space e` | list of problems / problem under the cursor |
| `Space w…` | workspace (project folder) commands, `ws` = symbols |
| `Space W` / `Space Q` | write / quit window |
| `Ctrl+k` | function signature help (moves up a split where there is no server) |
| `gd` `gr` `gI` `gD` `Space D` `K` | definition, references, implementation, declaration, type, hover |
| `Space rn` `Space ca` | rename, code action |
| `Space f` / `Space uf` | format buffer / toggle format on save |
| `Ctrl+p`, `Space s…`, `Space f…` | pickers |
| `F5` `F9` `F10` `Shift+F11` `Shift+F12` | continue, breakpoint, step over / into / out |
| `Space d…` | debugger: `dt` debug test or current file, `da` attach, `du` UI |
| `Ctrl+Space` `Ctrl+s` `Alt+Space` | grow / grow to scope / shrink selection (also `an`, `in`) |
| `-` | file explorer |

## Formatting on save

On for Rust, Lua and Go. For other languages only when the project has a
formatter config (`.clang-format`, `.prettierrc`, `ruff.toml` or `[tool.ruff]`,
`.editorconfig` for C#). `Space f` formats anything on demand.

## Installing

Copy this folder to `%LOCALAPPDATA%\nvim` (Windows) or `~/.config/nvim` (Linux)
and start `nvim`. Plugins install first, then mason installs the tools and
treesitter compiles its parsers in the background. `:checkhealth` reports
anything missing.

## Needed on the machine

**Neovim 0.12 or newer.** Some distributions still ship 0.11 (Fedora 43 does);
take the archive from the [Neovim releases](https://github.com/neovim/neovim/releases)
there.

| For | Windows | Linux |
|---|---|---|
| everything | git, ripgrep, fd, curl, tar, a Nerd Font | the same, plus unzip, gzip |
| parsers, fuzzy sorter | Visual Studio C++, CMake | gcc and g++, CMake or make |
| clipboard | built in | wl-clipboard or xclip |
| TypeScript, JavaScript, JSON, YAML, Bash | node with npm | node with npm |
| Python | Python 3 | Python 3 with venv |
| Rust | rustup (`rust-analyzer`, `clippy`, `rustfmt`) | the same |
| C# | .NET SDK | .NET SDK |
| PowerShell | PowerShell 7 (or the built-in 5.1) | `pwsh` |
| Go, assembly | Go, cargo | Go, cargo |

What is not installed is skipped: mason is only asked for tools whose runtime is
on `PATH`, and the C# and PowerShell plugins stay off without theirs.

Fedora pins Go (`GOTOOLCHAIN=local`), so mason is not asked to build the Go
tools there: `sudo dnf install gopls golang-x-tools-goimports`.

## Project notes

- **C / C++:** clangd needs `compile_commands.json` to see include paths and
  defines. With CMake use the Ninja generator from a Developer PowerShell:
  `cmake -S . -B build -G Ninja -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`.
  Build with debug info before debugging.
- **C#:** `F5`, then "Build and launch", runs `dotnet build` and debugs the
  assembly. `Space dt` debugs the test at the cursor.
- **Python:** a project `.venv` is used automatically.
- **TypeScript:** debugging runs `.ts` files directly in Node (no build step);
  syntax that needs compiling, such as `enum`, needs a build first.
- **Rust on Windows:** `lua/dbg/codelldb.lua` selects LLDB's DIA symbol reader,
  because the default one crashes the debugger
  ([codelldb#1426](https://github.com/vadimcn/codelldb/issues/1426)).

## Adding a language server

Add the mason package to `lua/core/tools.lua` and the server to the `servers`
table in `lua/plugins/lsp.lua`. Installing from `:Mason` alone does not enable it.
