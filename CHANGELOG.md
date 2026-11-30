# Changelog

What's new in each MeteorNvim release. Run `:MeteorUpdate` to update, `:MeteorChangelog` to read this inside Neovim.

## 2.2.3

`:MeteorUpdate` fixes, and new releases are noticed sooner.

### Fixed

- `:MeteorUpdate` failed in configs that are a git clone ("unmatched '" in zsh, a syntax error in sh). It now runs its commands with `sh`, whatever your shell is (zsh, fish...).
- `:MeteorUpdate` in a git clone no longer stops on local changes that already match the new release.
- New releases are noticed sooner: the update check runs at most once an hour instead of once a day.

## 2.2.2

A fix for inlay hints in Vue files.

### Fixed

- Editing a `.vue` file could throw `Decoration provider "win" (ns=nvim.lsp.inlayhint): Invalid 'col': out of range`. Only vtsls sends inlay hints in Vue files now, not vue_ls as well.

## 2.2.1

Inlay hints for every language, and fixes found while taking the new screenshots.

### Added

- `Space H` turns inlay hints off and on. `vim.g.meteor_inlay_hints = false` starts with them off. lua-language-server and gopls now send them too.

### Fixed

- Inlay hints didn't show for clangd, rust-analyzer and other servers whose nvim-lspconfig setup has its own `on_attach`. rust-analyzer's also showed up only after editing, since it has none while it indexes.

- The start screen's Git Status showed "[Process exited 0]" on Neovim 0.12; it's plain text now, with colours.
- The quickfix list (`Space q`) showed up in the tab bar as "[No Name]".
- Single-file tasks use the file's name instead of its full path, so their commands and errors are shorter.

## 2.2.0

Run any file with one key, see what failed and jump to it, run your tests, and use MeteorNvim with tools from anywhere: your package manager, FreeBSD's ports, or a folder you point it to.

### Added

- **Run a single file.** Outside a project, `F6` runs the file you're editing (and `F7` builds it): C, C++, Rust, Zig, Go, Kotlin, Python, JavaScript, TypeScript, Java, C#, Lua, shell and more. `F5` debugs it, building it first.
- **Problems.** When a task fails, its errors (gcc, clang, rustc, Go, Zig, javac, tsc, Python tracebacks, Rust panics…) go to the quickfix list: `Space q` shows it, `]q` / `[q` jump between them.
- **Testing** with neotest: `Space T t` runs the test under the cursor, `Space T f` the file, `Space T a` everything, `Space T d` debugs it, `Space T s` opens the tests panel. ✓ / ✗ next to each test, failures on the line that failed. pytest, unittest, Jest, Vitest, Go, Rust (cargo-nextest) and Zig.
- **Input / output test cases.** `Space i` (`:MeteorCases`) builds your program once, runs it with each `tests/*.in` and compares what it prints with the matching `.out`, with a diff for each wrong answer, crashes and a time limit. `:MeteorCases new` adds a case.
- **Debugger:** variable values show next to the code while you step, and breakpoints are saved between sessions (`vim.g.meteor_save_breakpoints = false` to turn it off).
- **Sessions:** each folder's open files and splits are saved when you quit. Restore them from the start screen (`s`, or by picking the project) or with `Space w s`.
- **Tools outside Mason.** Language servers and debuggers installed with your package manager, `pip`, `rustup` or by hand are used when they're in your `PATH`, for platforms Mason doesn't cover or if you prefer your system's packages. C, C++, Rust and Zig can debug with `lldb-dap` or GDB 14+ when codelldb isn't installed, with the same configurations. `:checkhealth meteor` lists what it found. Turn it off with `vim.g.meteor_system_tools = false`.
- **`:MeteorTool`** tells MeteorNvim where a language server or debugger is: `:MeteorTool clangd /usr/local/llvm19/bin/clangd`, saved in `settings.json` (or `vim.g.meteor_tools` in your config). Versioned names like `clangd19` or `clangd-19` (FreeBSD ports, Debian) and LLVM's own folders are found without it. `:MeteorTool` alone lists what was found and where.
- **More languages** in `:MeteorLanguages`: Bash, C#, Docker, Kotlin, LaTeX, Markdown, Nix, OCaml, PHP, Ruby, SQL, Svelte, Terraform, TOML and XML. Dart, Swift, Haskell and Elixir servers are used from their toolchains. Every language has its page in the docs, and the Java one explains how to add debugging with nvim-jdtls.
- **Icons in the right-click menu**, which now also has Test cases and Problems. `vim.g.meteor_menu_icons = false` for plain labels, `vim.g.meteor_menu_hide = { "Test cases" }` to hide project entries. An existing `lua/userconfig/contextmenu.lua` isn't changed by the update: copy the new one to get icons in your own entries.
- **Update from the start screen:** when a new release is out, the start screen shows "Update MeteorNvim" (`u`).

### Changed

- `:MeteorUpdate` fast-forwards a `git clone` of MeteorNvim to the release tag (so the clone stays clean), copies the files into any other config, and works without `sh` on Windows. `update.sh` respects `NVIM_APPNAME` and syncs the plugins of the config it updated.
- Command line (`:` and `/`): the arrows move through the completion menu again, and Left / Right move the cursor.

### Fixed

- Debugging JavaScript and TypeScript: the `pwa-node` adapter wasn't set up, even with `js-debug-adapter` installed from Mason.

## 2.1.0

MeteorNvim now works like an IDE out of the box: run, build, test and debug your project with one key.

### Added

- **Project tasks.** `F6` runs, `F7` builds, `F8` tests, `Space p` picks any task. Their output shows in a floating terminal (`Ctrl+T` hides it, `Space o` brings it back), or in a split with `vim.g.meteor_task_terminal = "horizontal"` / `"vertical"` or a task's `"terminal"`. They're also at the top of the right-click menu. Tasks come from a `.meteor.json` in your project, or are detected from `Cargo.toml`, `package.json` (npm, pnpm, yarn, bun), `pyproject.toml`, `go.mod`, `build.zig`, `CMakeLists.txt`, `Makefile`, Maven and Gradle.
- **`:MeteorSetupProject`** (also on the start screen) creates a new project: pick Rust, JavaScript, TypeScript, Python, Go, Zig, C++ (CMake), C (Make) or an empty folder, give it a name, and it's created with git and its tasks, and opened.
- **`:MeteorInit`** adds a `.meteor.json` to an existing project, from a picker of those templates with the detected one first (with completion, through its JSON schema). Neovim asks before trusting a `.meteor.json` it hasn't seen, since its tasks run commands.
- **Debugger.** nvim-dap with its UI: `F5` start/continue, `F9` breakpoint, `F10`/`F11` step over/into, `Shift+F11` step out, `Shift+F5` stop. Debug configs come from `.meteor.json`, `.vscode/launch.json` or the language's defaults, and `preLaunchTask` builds before debugging.
- **`:MeteorLanguages`**: pick your languages and install their language server, formatter, debugger and syntax parsers in one go.
- **Floating terminal.** `Ctrl+T` toggles a terminal that keeps running when hidden; `Space s T` opens one in the current window (and goes back to your file), keeping it running in between. `Space g` opens lazygit, if installed.
- **`:checkhealth meteor`** (or `:MeteorHealth`) checks every requirement and says how to fix what's missing.
- **Update notifications.** MeteorNvim checks for new releases once a day and tells you. `:MeteorUpdate` installs them, `:MeteorChangelog` shows what changed, `:MeteorVersion` shows your version. Turn the check off with `vim.g.meteor_update_check = false` in `lua/userconfig/init.lua`.

- **New start screen** with [snacks.nvim](https://github.com/folke/snacks.nvim)'s dashboard: shortcuts, recent files, projects and git status side by side. Replaces dashboard-nvim.

### Changed

- `update.sh` installs the latest release (instead of the latest commit), also updates itself, `lua/meteor/` and this changelog, and can't break while replacing itself.

### Upgrading from 2.0

Your `lua/userconfig/mappings.lua` still maps `Ctrl+T` to `:terminal`. To get the floating terminal, delete these two lines from it:

```lua
M.map('n', "<C-t>", "<CMD>:terminal<CR>", { silent = true })
M.map('i', "<C-t>", "<CMD>:terminal<CR>", { silent = true })
```

### Fixed

- No more "system_open has been removed" message from nvim-tree, nor the `E216 FileExplorer` error at startup.
- No more `client.supports_method is deprecated` warning: the color picker (ccc.nvim) follows its main branch, which fixes it.
- nvim-notify no longer warns about a missing background with transparent themes.

## 2.0.0

The Neovim 0.12 release.

### Changed

- Requires Neovim 0.12 and `tree-sitter-cli` 0.26.1+. nvim-treesitter moves to its `main` branch; reinstall your plugins once (see the README).
- Autocompletion uses blink.cmp instead of nvim-cmp, with the same keys. LuaSnip was removed: your own snippets go in `~/.config/nvim/snippets/`.
- Comments (`Ctrl+/`) use Neovim's native `gc`, still JSX and Vue aware.
- Git signs come from gitsigns.nvim; rename and code actions use Neovim's built-in LSP UI.
- Mason moves to the `mason-org` plugins: installed servers start by themselves.
- Plugins load lazily: startup goes from ~107 ms to ~71 ms.
