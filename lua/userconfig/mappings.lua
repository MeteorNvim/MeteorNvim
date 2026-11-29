-- Create a table for storing functions and mappings
local M = {}

-- Set leader key
vim.g.mapleader = " "

-- Define a function to set key mappings
M.map = function(mode, lhs, rhs, opts)
    local options = { noremap = true }
    if opts then
        -- If additional options are provided, merge them with the default options
        options = vim.tbl_extend("force", options, opts)
    end
    -- Use the Neovim API to set key mappings
    vim.api.nvim_set_keymap(mode, lhs, rhs, options)
end

-- Themes
M.map('n', '<Leader>t', ':Telescope theme_switcher<CR>', { noremap = true, silent = true })

-- Hover
M.map('n', '<Leader>h', ':lua vim.lsp.buf.hover()<CR>', { noremap = true, silent = true })

-- Signature Help
M.map('n', '<Leader>s', ':lua vim.lsp.buf.signature_help()<CR>', { noremap = true, silent = true })

-- Signature Help
M.map('n', '<Leader>l', ':noh<CR>', { noremap = true, silent = true })

-- Neoformat
M.map('n', '<Leader>f', ':lua vim.lsp.buf.format()<CR>', { noremap = true, silent = true })

-- Renamer
M.map('n', '<Leader>r', "<cmd>lua vim.lsp.buf.rename()<CR>", { noremap = true, silent = true })

-- Code actions
M.map('n', '<Leader>c', "<cmd>lua vim.lsp.buf.code_action()<CR>", { noremap = true, silent = true })

-- NvimTree
M.map("n", "<C-B>", "<CMD>:NvimTreeToggle<CR>")
M.map("i", "<C-B>", "<CMD>:NvimTreeToggle<CR>")

-- Terminal (Ctrl+T toggles a floating terminal), lazygit (Space g), project tasks (F6/F7/F8, Space p)
-- and the debugger (F5, F9, F10, F11) are set by MeteorNvim in lua/core/meteor; remap them here if you like.

-- Ctrl+Delete
M.map("i", "<C-BS>", "<C-w>")
M.map("i", "<C-h>", "<C-w>")

-- Contextual Menu
M.map("n", "<RightMouse>", "<cmd>:popup Meteor<CR>")
M.map("i", "<RightMouse>", "<cmd>:popup Meteor<CR>")
M.map("v", "<RightMouse>", "<cmd>:popup VMeteor<CR>")

-- Splits
M.map("n", "<leader>sv", ":vsp<CR>", { noremap = true })
M.map("n", "<leader>sh", ":sp<CR>", { noremap = true })

-- Clipboard (clipboard=unnamedplus: yank/delete/put ya usan el portapapeles del sistema)
-- Copy
M.map("v", "<C-C>", "ygv", {silent = true})
M.map("n", "<C-C>", "yy", {silent = true})
M.map("i", "<C-C>", "<c-o>yy", {silent = true})

-- Cut
M.map("v", "<C-X>", "x", {silent = true})
M.map("n", "<C-X>", "dd", {silent = true})
M.map("i", "<C-X>", "<c-o>dd", {silent = true})

-- Paste (insert/visual usan paste.vim del runtime de Neovim)
M.map("n", "<C-V>", "p", {silent = true})
M.map("c", "<C-V>", "<C-R>+")
vim.cmd("exe 'inoremap <script> <C-V>' paste#paste_cmd['i']")
vim.cmd("exe 'vnoremap <script> <C-V>' paste#paste_cmd['v']")

-- Undo
M.map("n", "<C-Z>", ":u<CR>")
M.map("i", "<C-Z>", "<c-o>:u<CR>")
M.map("v", "<C-Z>", "<ESC> :u<CR>")

-- Redo
M.map("n", "<C-Y>", ":redo<CR>")
M.map("i", "<C-Y>", "<c-o>:redo<CR>")
M.map("v", "<C-Y>", "<ESC> :redo<CR>")

-- Select all
M.map("n", "<C-A>", "ggVG", {silent = true})
M.map("i", "<C-A>", "<c-o>gg<c-o>VG<cr>", {silent = true})

-- Save
M.map("n", "<C-S>", [[:retab | :w!<CR>]])
M.map("i", "<C-S>", [[<c-o>:retab | :w!<CR>]])

-- Move Selection
M.map("v", "<TAB>", ">gv")
M.map("v", "<S-TAB>", "<gv")

-- Delete in election mode
M.map("v", "<BS>", [["_d]])

-- Delete without save in the clipboard
M.map("n", "<C-K>", [["_dd]])
M.map("i", "<C-K>", [[<c-o>"_dd]])
M.map("v", "<C-K>", [["_d]])

-- Bufferline next/prev
M.map("n", "<C-PageDown>", ":BufferLineCycleNext<CR>")
M.map("i", "<C-PageDown>", "<c-o>:BufferLineCycleNext<CR>")

M.map("n", "<C-PageUp>", ":BufferLineCyclePrev<CR>")
M.map("i", "<C-PageUp>", "<c-o>:BufferLineCyclePrev<CR>")

-- Bufferline move tab
M.map("n", "<C-ScrollWheelUp>", ":BufferLineMoveNext<CR>")
M.map("i", "<C-ScrollWheelUp>", "<c-o>:BufferLineMoveNext<CR>")

M.map("n", "<C-ScrollWheelDown>", ":BufferLineMovePrev<CR>")
M.map("i", "<C-ScrollWheelDown>", "<c-o>:BufferLineMovePrev<CR>")

-- Commenter: comentarios nativos de Neovim (gc/gcc), necesitan remap
-- <C-_> = alacritty/gnome-terminal, <C-7> = kitty/xterm
for _, key in ipairs({"<C-_>", "<C-7>"}) do
    M.map("n", key, "gcc", {noremap = false})
    M.map("i", key, "<c-o>gcc", {noremap = false})
    M.map("v", key, "gcgv", {noremap = false})
end

-- Move lines
M.map("n", "<C-Down>", ":m .+1<CR>==")
M.map("n", "<C-Up>", ":m .-2<CR>==")

M.map("i", "<C-Down>", "<Esc>:m .+1<CR>==gi")
M.map("i", "<C-Up>", "<Esc>:m .-2<CR>==gi")

M.map("v", "<C-Down>", ":m '>+1<CR>gv=gv")
M.map("v", "<C-Up>", ":m '<-2<CR>gv=gv")

return M
