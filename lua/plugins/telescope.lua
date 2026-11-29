return {
    {
        'nvim-telescope/telescope.nvim',
        tag = 'v0.2.2',
        cmd = "Telescope",
        dependencies = {
            "nvim-lua/plenary.nvim",
            "nvim-telescope/telescope-file-browser.nvim",
        },
        config = function()
            require("plugins.config.telescope")
        end
    },
    {
        -- Se carga solo cuando Telescope pide la extensión (`:Telescope theme_switcher`)
        "MeteorNvim/telescope-theme-switcher",
        lazy = true,
        dependencies = { 'nvim-telescope/telescope.nvim' },
        config = function()
            require('telescope').load_extension('theme_switcher')
        end
    },
    {
        -- Tiene que cargar pronto para detectar la raíz del proyecto
        "DrKJeff16/project.nvim",
        event = "VeryLazy",
        config = function()
            require("project").setup()
        end
    }
}
