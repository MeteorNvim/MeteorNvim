# Changelog

What's new in each MeteorNvim release. Run `:MeteorUpdate` to update, `:MeteorChangelog` to read this inside Neovim.

## Unreleased

### Added

- **Tools outside Mason.** Language servers and debuggers installed with your package manager, `pip`, `rustup` or by hand are used when they're in your `PATH`, for platforms Mason doesn't cover or if you prefer your system's packages. C, C++, Rust and Zig can debug with `lldb-dap` or GDB 14+ when codelldb isn't installed, with the same configurations. `:checkhealth meteor` lists what it found. Turn it off with `vim.g.meteor_system_tools = false`.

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
