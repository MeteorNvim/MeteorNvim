return {
    -- Language server protocol configuration
    {
        "neovim/nvim-lspconfig",
    },
    -- Configure lsp with json
    {
        "tamago324/nlsp-settings.nvim",
        lazy = true,
        config = function ()
            require('plugins.config.lsp')
        end
    },
    -- Install lsp servers
    {
        "mason-org/mason-lspconfig.nvim",
        dependencies = {
            "mason-org/mason.nvim",
            "neovim/nvim-lspconfig",
            "tamago324/nlsp-settings.nvim",
            "hrsh7th/cmp-nvim-lsp",
        },
        config = function ()
            require('plugins.config.mason')
        end
    },
    -- Notification plugin
    {
        'rcarriga/nvim-notify',
        config = function ()
            vim.notify = require("notify")
        end
    }

}
