<div align="center">
  <img src="https://github.com/user-attachments/assets/b9418e86-09d9-47ba-a6ea-b0d42b3a0107" width="250px"/>
</div>

<br>
<div align="center">
  <h1>MeteorNvim: Elevating Neovim to New Heights</h1>
</div>
<div align = center>

[![Button Shield]][Docs] 
[![Badge Likes]][#]

</div>
Welcome to MeteorNvim, your customized gateway to the development universe with neovim. This environment has been meticulously configured to provide an exceptional technical experience that enhances your productivity and takes your development to new heights.

## Preview

<div align="center">
  <img src="https://meteornvim.github.io/MeteorDocs/images/dashboard.png" alt="The start screen"/>
  <img src="https://meteornvim.github.io/MeteorDocs/images/javascript.png" alt="Completion with documentation"/>
  <img src="https://meteornvim.github.io/MeteorDocs/images/debugging.png" alt="Debugging with values next to the code"/>
</div>

## Requirements

- [Neovim](https://github.com/neovim/neovim/releases) **0.12** or later
- `git`, `curl`, `tar` and a C compiler (`gcc`/`clang`)
- [`tree-sitter-cli`](https://github.com/tree-sitter/tree-sitter/blob/master/crates/cli/README.md) **0.26.1+**, installed from your package manager (not npm), used to build syntax parsers
  - Arch: `sudo pacman -S tree-sitter-cli` · macOS: `brew install tree-sitter-cli`
- [`ripgrep`](https://github.com/BurntSushi/ripgrep) for Telescope live grep and TODO search
- `node`/`npm` to install JS-based language servers with Mason
- A [Nerd Font](https://www.nerdfonts.com/) in your terminal

## Installation

```sh
# Back up your current config first
mv ~/.config/nvim ~/.config/nvim.bak
git clone https://github.com/MeteorNvim/MeteorNvim ~/.config/nvim
nvim
```

Plugins are installed automatically on first launch. Then:

- `:checkhealth meteor` checks that everything MeteorNvim needs is installed.
- `:MeteorLanguages` installs the language servers, formatters and debuggers for the languages you pick.

Mason not available on your system? Language servers and debuggers in your `PATH` (from your package manager, `pip`, `rustup`…) are used by themselves, including `lldb-dap` and GDB 14+ for C, C++, Rust and Zig. See [Language Servers](https://meteornvim.github.io/MeteorDocs/editor/lsp#without-mason) and [Debugging](https://meteornvim.github.io/MeteorDocs/editor/debugging#without-mason).

## Updating

MeteorNvim tells you when a new release is out. Run `:MeteorUpdate` to install it (your `lua/userconfig/` and `settings.json` are kept) and `:MeteorChangelog` to see what changed. From a shell: `~/.config/nvim/update.sh`.

## Upgrading from MeteorNvim 1.x

This release moves to the new `nvim-treesitter` (`main` branch) and to the `mason-org` plugins, so a clean plugin reinstall is recommended:

```sh
cd ~/.config/nvim && git pull
rm -rf ~/.local/share/nvim/lazy/nvim-treesitter   # old compiled parsers are incompatible
nvim "+Lazy! sync" +qa
```

Then run `:checkhealth nvim-treesitter` to confirm `tree-sitter-cli` is detected.

What changes for you:
- Autocompletion now uses [blink.cmp](https://github.com/saghen/blink.cmp) instead of nvim-cmp (same keys: `Tab`/`S-Tab`, arrows, `Enter`, `Ctrl+Space`). LuaSnip was removed: put your own snippets in `~/.config/nvim/snippets/` (VS Code JSON format).
- Commenting (`Ctrl+/`) uses Neovim's native `gc`/`gcc`, still JSX/Vue aware.
- Git signs in the gutter come from gitsigns.nvim (replaces vim-signify).
- Rename (`Space r`) and code actions (`Space c`) use Neovim's built-in LSP UI.
- `update.sh` now backs up `lua/core`, `lua/plugins` and `init.lua` to `.meteor-backup/` before updating, and never touches `lua/userconfig/` or `settings.json`.

## Key Features

### 🛠️ Run, build, test and debug
`:MeteorSetupProject` creates a new project, ready to go. `F6`, `F7` and `F8` run your project's tasks, detected from `Cargo.toml`, `package.json`, `go.mod`, `CMakeLists.txt` and more, or set in a `.meteor.json` (`:MeteorInit`). Outside a project, `F6` runs the file you're editing. When a build fails, its errors go to the quickfix list (`Space q`, `]q`). `F5` starts the debugger, with breakpoints that are kept between sessions, stepping, variable values next to the code and a variables panel.

### 🧪 Testing
Run the test under the cursor, a file or everything with `Space T` (neotest: pytest, Jest, Vitest, Go, Rust, Zig) and see ✓ / ✗ next to each test. For exercises and competitive programming, `Space i` runs your program against `tests/*.in` and compares with `*.out`.

### 💾 Sessions
Each project's open files and splits come back from the start screen.

### 🌍 31 languages
`:MeteorLanguages` installs the language server, formatter, debugger and parsers for C/C++, C#, Go, Java, JavaScript/TypeScript, Kotlin, PHP, Python, Ruby, Rust, Zig and many more. See the [language pages](https://meteornvim.github.io/MeteorDocs/languages/bash).

### 🌟 LSP-based Autocompletion (Language Server Protocol)
MeteorNvim incorporates a powerful autocompletion system based on LSP, providing intelligent suggestions and enhancing your workflow.

### 🌈 Theme Switcher
Customize your visual experience with ease thanks to the integrated Theme Switcher. Adapt the environment to your mood or preferences, transforming the interface with just a few commands.

### 🚀 Discord RPC Integration
Keep your community informed about your progress. With Discord RPC integration, MeteorNvim automatically updates your status on Discord, showcasing to everyone what you're building.

### 📌 Inlay Hints
Optimize code reading with Inlay Hints, providing contextual clues directly in the editor for quicker and more efficient code comprehension.

### 📡 Contextual Menu
Effortlessly access powerful functionalities through a contextual menu, streamlining your interaction with MeteorNvim's features.

## Other Features
- ⚙️ **Plugin Management:**
  Simplify the installation and management of your favorite plugins with LazyNvim.

- ⌨️ **Intuitive Keyboard Shortcuts:**
  MeteorNvim features carefully selected keyboard shortcuts to streamline your daily tasks and maximize efficiency.

- 📂 **Efficient Project Organization:**
  Leverage an organized project system for easy navigation and effortless management.

**Embark on this technical journey with MeteorNvim and take your development to the next level!** 🚀✨



<!---------------------------------------------------------------------------->

[Button Shield]: https://img.shields.io/badge/Docs-EF9421?style=for-the-badge

[Docs]: https://meteornvim.github.io/MeteorDocs
[#]: #


<!---------------------------------[ Badges ]---------------------------------->
[Badge Likes]: https://img.shields.io/github/stars/MeteorNvim/MeteorNvim?style=for-the-badge&labelColor=d0ab23&color=b0901e&logoColor=white&logo=Trus
