require('telescope').setup {
    defaults = {
        vimgrep_arguments = {
            "rg",
            "--color=never",
            "--no-heading",
            "--with-filename",
            "--line-number",
            "--column",
            "--smart-case",
        },
        prompt_prefix = " >  ",
        selection_caret = "  ",
        entry_prefix = "  ",
        initial_mode = "insert",
        selection_strategy = "reset",
        sorting_strategy = "ascending",
        layout_strategy = "horizontal",
        layout_config = {
            horizontal = {
                prompt_position = "top",
                preview_width = 0.55,
                results_width = 0.8,
            },
            vertical = {
                mirror = false,
            },
            width = 0.87,
            height = 0.80,
            preview_cutoff = 120,
        },
        file_sorter = require("telescope.sorters").get_fuzzy_file,
        file_ignore_patterns = { "node_modules", "lib", "lib64", "target", "bin", "package%-lock.json", "Cargo.lock" },
        generic_sorter = require("telescope.sorters").get_generic_fuzzy_sorter,
        path_display = { "truncate" },
        winblend = 0,
        border = {},
        borderchars = { " ", " ", " ", " ", " ", " ", " ", " " },
        color_devicons = true,
        use_less = true,
        set_env = { ["COLORTERM"] = "truecolor" },
        file_previewer = require("telescope.previewers").vim_buffer_cat.new,
        grep_previewer = require("telescope.previewers").vim_buffer_vimgrep.new,
        qflist_previewer = require("telescope.previewers").vim_buffer_qflist.new,
        buffer_previewer_maker = require("telescope.previewers").buffer_previewer_maker,
    },
}

-- Highlights: se re-aplican en cada cambio de colorscheme (theme switcher incluido)
local function apply_highlights()
    local links = {
        TelescopeBorder = "NormalFloat",
        TelescopePromptBorder = "Conceal",
        TelescopePreviewBorder = "NormalFloat",
        TelescopeResultsBorder = "NormalFloat",
        TelescopePromptNormal = "ModeMsg",
        TelescopePromptPrefix = "MoreMsg",
        TelescopeNormal = "NormalFloat",
        TelescopeResultsTitle = "NormalFloat",
        TelescopeSelection = "StatusLine",
    }
    for group, target in pairs(links) do
        vim.api.nvim_set_hl(0, group, { link = target })
    end
    vim.api.nvim_set_hl(0, "TelescopePreviewTitle", { fg = "#000000", bg = "#98C379" })
    vim.api.nvim_set_hl(0, "TelescopePromptTitle", { fg = "#000000", bg = "#5AA0D9" })
end

apply_highlights()
vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("MeteorTelescopeHl", { clear = true }),
    callback = apply_highlights,
})
