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
| Go | gopls | gopls + staticcheck | goimports, gofmt | delve |

Also: Bash, JSON, YAML, XML, assembly, Markdown.

## Go in five lines

A Go project is a folder with a `go.mod`; without one the language server can
only guess. In a new folder: `go mod init example.com/myapp`, then write
`main.go` starting with `package main` and `func main()`. Run it with
`go run .`; debug it with `F5` ("Debug Package"). Tests live in `*_test.go`
files as `func TestSomething(t *testing.T)`; `Space dt` debugs the one under the
cursor. Saving formats the file and sorts the imports.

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
`.editorconfig` for C#), looked for from the file's folder up to the repository
root. One in your home directory does not count. `Space f` formats anything on
demand.

## Installing

This folder lives in the [cfgs repository](https://github.com/synapse-overload/cfgs).
On a new machine, with git and Python present:

```
git clone https://github.com/synapse-overload/cfgs
cd cfgs
python3 install_prereqs.py --dry-run   # what would be done
python3 install_prereqs.py             # do it, after asking
```

(`python` instead of `python3` on Windows.) The script installs what is missing
with `apt`, `dnf`/`yum` or `winget` (official releases where a distribution's
version is too old), links this folder to where Neovim looks for it (an existing
configuration is renamed, not removed), and installs the plugins, language tools
and parsers. Then open a new terminal and start `nvim`.

`:checkhealth` reports anything missing.

## Same setup everywhere

| What | Fixed by |
|---|---|
| plugins and parsers | `lazy-lock.json` |
| language servers, debuggers, formatters | `mason-lock.json` |
| Neovim, Node, Go, PowerShell, Rust | the versions at the top of `install_prereqs.py`, used when a machine lacks them |
| everything else (compilers, ripgrep, .NET ...) | whatever the system's package manager has |

On another machine: `git pull`, run the script again.

To update on purpose, on one machine, then commit the changed lock files:
plugins with `:Lazy update`; tools with `:Mason`, `U`, then `:ToolsLock`.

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

Some distributions pin their Go (`GOTOOLCHAIN=local`; Fedora does), where mason
cannot build the newest Go tools and does not try. The script installs the
official Go instead; `dnf install gopls delve golang-x-tools-goimports` also
works.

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
table in `lua/plugins/lsp.lua`, install it, and run `:ToolsLock`. Installing from
`:Mason` alone does not enable it.
