require("blink.cmp").setup({
    keymap = {
        preset = "none",
        ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<CR>"] = { "accept", "fallback" },
        ["<Esc>"] = { "hide", "fallback" },

        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
        ["<Down>"] = { "select_next", "fallback" },
        ["<Up>"] = { "select_prev", "fallback" },
        ["<ScrollWheelDown>"] = { "select_next", "fallback" },
        ["<ScrollWheelUp>"] = { "select_prev", "fallback" },

        ["<C-ScrollWheelUp>"] = { "scroll_documentation_up", "fallback" },
        ["<C-ScrollWheelDown>"] = { "scroll_documentation_down", "fallback" },
    },

    appearance = {
        nerd_font_variant = "mono",
    },

    completion = {
        list = { selection = { preselect = true, auto_insert = true } },
        documentation = { auto_show = true, auto_show_delay_ms = 200, window = { max_height = 20 } },
        menu = { max_height = 15 },
    },

    -- Signature help while typing function arguments
    signature = { enabled = true },

    -- Snippets: vim.snippet + friendly-snippets + ~/.config/nvim/snippets/
    sources = {
        default = { "lsp", "path", "snippets", "buffer" },
    },

    cmdline = {
        keymap = {
            preset = "cmdline",
            -- Arrows move through the menu like in insert mode (the history when it's closed),
            -- and Left / Right move the cursor instead of the selection
            ["<Down>"] = { "select_next", "fallback" },
            ["<Up>"] = { "select_prev", "fallback" },
            ["<Right>"] = { "fallback" },
            ["<Left>"] = { "fallback" },
        },
        completion = { menu = { auto_show = true } },
    },

    fuzzy = { implementation = "prefer_rust_with_warning" },
})
