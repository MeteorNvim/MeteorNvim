return {
    -- Language server protocol configuration (provee lsp/<server>.lua)
    {
        "neovim/nvim-lspconfig",
        lazy = true,
    },
    -- Configure lsp with json
    {
        "tamago324/nlsp-settings.nvim",
        lazy = true,
    },
    -- Install lsp servers
    {
        "mason-org/mason.nvim",
        cmd = { "Mason", "MasonInstall", "MasonUninstall", "MasonUpdate", "MasonLog" },
        opts = {},
    },
    {
        "mason-org/mason-lspconfig.nvim",
        event = { "BufReadPre", "BufNewFile" },
        cmd = { "LspInstall", "LspUninstall" },
        dependencies = {
            "mason-org/mason.nvim",
            "neovim/nvim-lspconfig",
            "tamago324/nlsp-settings.nvim",
            "saghen/blink.cmp",
        },
        config = function ()
            require('plugins.config.mason')
        end
    },
    -- Notification plugin
    {
        'rcarriga/nvim-notify',
        lazy = false,
        config = function ()
            local notify = require("notify")
            -- Themes with a transparent background have no Normal bg: give notify a fallback for its fade
            notify.setup({ background_colour = "#000000" })
            vim.notify = notify
        end
    }

}
