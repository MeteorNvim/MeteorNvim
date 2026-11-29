return {
    -- Autocomplete
    {
        "saghen/blink.cmp",
        version = "1.*", -- release tags download the prebuilt fuzzy matcher
        event = { "InsertEnter", "CmdlineEnter" },
        dependencies = {
            "rafamadriz/friendly-snippets"
        },
        config = function()
            require("plugins.config.blink")
        end
    },

    -- Syntax hightlight
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        lazy = false,
        build = ":TSUpdate",
        config = function()
            require("plugins.config.treesitter")
        end
    },

    -- Closetag
    {
        "windwp/nvim-ts-autotag",
        event = { "BufReadPre", "BufNewFile" },
        opts = {}
    },

    -- Comments: native `gc` + context-aware commentstring (jsx, vue, html...)
    {
        "JoosepAlviste/nvim-ts-context-commentstring",
        lazy = true,
        opts = { enable_autocmd = false },
        init = function()
            local get_option = vim.filetype.get_option
            ---@diagnostic disable-next-line: duplicate-set-field
            vim.filetype.get_option = function(filetype, option)
                if option == "commentstring" then
                    return require("ts_context_commentstring.internal").calculate_commentstring()
                        or get_option(filetype, option)
                end
                return get_option(filetype, option)
            end
        end
    },

    -- Trim on save
    {
        "cappyzawa/trim.nvim",
        event = "BufWritePre",
        opts = {
            patterns = {
                [[%s/\s\+$//e]],
                [[%s/\($\n\s*\)\+\%$//]],
                [[%s/\%^\n\+//]],
            },
        }
    },

    -- Autopairs
    {
        "windwp/nvim-autopairs",
        event = "InsertEnter",
        opts = {}
    },
    {
        "tpope/vim-surround",
        event = "VeryLazy"
    },

    -- Identline
    {
        "lukas-reineke/indent-blankline.nvim",
        version = "^3",
        main = "ibl",
        event = { "BufReadPost", "BufNewFile" },
        config = function()
            require('plugins.config.identline')
        end
    },

    -- ToDo
    {
        "folke/todo-comments.nvim",
        event = { "BufReadPost", "BufNewFile" },
        cmd = { "TodoTelescope", "TodoQuickFix", "TodoLocList" },
        dependencies = { "nvim-lua/plenary.nvim" },
        config = function()
            require('plugins.config.todo')
        end
    },

    -- Fidget (LSP progress)
    {
        "j-hui/fidget.nvim",
        version = "*",
        event = "LspAttach",
        opts = {},
    },

    -- Color picker
    {
        "uga-rosa/ccc.nvim",
        -- main: v2.0.3 (the last tag) still calls the deprecated client.supports_method
        branch = "main",
        event = { "BufReadPost", "BufNewFile" },
        cmd = { "CccPick", "CccConvert", "CccHighlighterToggle", "CccHighlighterEnable" },
        config = function()
            require("plugins.config.color-picker")
        end
    },

    -- Formatter
    {
      "jay-babu/mason-null-ls.nvim",
      event = { "BufReadPre", "BufNewFile" },
      dependencies = {
        "mason-org/mason.nvim",
        "nvimtools/none-ls.nvim",
      },
      config = function()
        require("plugins.config.null_ls")
      end,
    },
    {
      "sbdchd/neoformat",
      cmd = "Neoformat"
    },

    -- Git
    {
      "tpope/vim-fugitive",
      cmd = { "G", "Git", "Gdiffsplit", "Gvdiffsplit", "Gread", "Gwrite", "GBrowse" }
    },
    {
      "tpope/vim-repeat",
      event = "VeryLazy"
    },
    {
      "lewis6991/gitsigns.nvim",
      event = { "BufReadPre", "BufNewFile" },
      opts = {}
    },

}
