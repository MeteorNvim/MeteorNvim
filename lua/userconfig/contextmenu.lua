-- Right-click menu. "Meteor" is the normal/insert mode menu, "VMeteor" the visual mode one.
-- MeteorNvim adds the project entries (Run, Build, Test, Debug…) at the top by itself.
-- Icons are Nerd Font glyphs; set vim.g.meteor_menu_icons = false in init.lua for plain labels.
vim.cmd([[aunmenu PopUp]])

local label = require("core.meteor").menu_label

--- add("a", "Meteor", icon, "Label", rhs): "a" = all modes, "n" normal, "i" insert, "v" visual
local function add(modes, menu, icon, text, rhs)
    local prio = menu == "VMeteor" and "90.110" or "90.100"
    vim.cmd(string.format("%smenu %s %s.%s %s", modes, prio, menu, label(icon, text), rhs))
end
local function separator(menu, n)
    vim.cmd(string.format("amenu %s %s.-%d- *", menu == "VMeteor" and "90.110" or "90.100", menu, n))
end

-- LSP
add("a", "Meteor", "\u{f05b}", "Go to Definition", "<cmd>lua vim.lsp.buf.definition()<CR>")
add("a", "Meteor", "\u{f1b2}", "Go to Type Definition", "<cmd>lua vim.lsp.buf.type_definition()<CR>")
add("a", "Meteor", "\u{f1c9}", "Go to Implementations", "<cmd>Telescope lsp_implementations<CR>")
add("a", "Meteor", "\u{f0c1}", "Go to References", "<cmd>Telescope lsp_references<CR>")
separator("Meteor", 1)
add("a", "Meteor", "\u{f044}", "Rename Definition", "<cmd>lua vim.lsp.buf.rename()<CR>")
add("a", "Meteor", "\u{f0eb}", "Code Actions", "<cmd>lua vim.lsp.buf.code_action()<CR>")
separator("Meteor", 2)

-- Color picker
add("a", "Meteor", "\u{f1fb}", "Color Picker", "<cmd>CccPick<CR>")
add("a", "Meteor", "\u{f53f}", "Change Color Format", "<cmd>CccConvert<CR>")
separator("Meteor", 3)

-- Copy / Cut / Paste
for _, m in ipairs({ "i", "n" }) do
    add(m, "Meteor", "\u{f0c5}", "Copy", "<C-C>")
    add(m, "Meteor", "\u{f0c4}", "Cut", "<C-X>")
    add(m, "Meteor", "\u{f0ea}", "Paste", "<C-V>")
end
separator("Meteor", 4)

-- Format document
add("a", "Meteor", "\u{f036}", "Format Document", "<cmd>Neoformat<CR>")

-- Visual mode
add("v", "VMeteor", "\u{f0c5}", "Copy", '"+y')
add("v", "VMeteor", "\u{f0c4}", "Cut", '"+x')
add("v", "VMeteor", "\u{f0ea}", "Paste", "<C-V>")
separator("VMeteor", 1)
add("v", "VMeteor", "\u{f1f8}", "Delete", '"_d')

add("i", "VMeteor", "\u{f0c5}", "Copy", '"+y')
add("i", "VMeteor", "\u{f0c4}", "Cut", '"+x')
add("i", "VMeteor", "\u{f0ea}", "Paste", "<C-V>")
add("i", "VMeteor", "\u{f1f8}", "Delete", '"_dd')
