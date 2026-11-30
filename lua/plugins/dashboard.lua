-- Start screen: snacks.nvim's dashboard (only that module of snacks is enabled)
-- Every header line has the same width: snacks centres each line on its own
local header = [[
█▀▄▀█ ▄███▄     ▄▄▄▄▀ ▄███▄   ████▄ █▄▄▄▄
█ █ █ █▀   ▀ ▀▀▀ █    █▀   ▀  █   █ █  ▄▀
█ ▄ █ ██▄▄       █    ██▄▄    █   █ █▀▀▌ 
█   █ █▄   ▄▀   █     █▄   ▄▀ ▀████ █  █ 
   █  ▀███▀    ▀      ▀███▀           █  
 ▀                                  ▀    ]]

return {
    {
        "folke/snacks.nvim",
        priority = 1000,
        lazy = false,
        opts = {
            dashboard = {
                enabled = true,
                width = 56,
                preset = {
                    header = header,
                    -- Pickers go through Telescope
                    pick = "telescope.nvim",
                    keys = {
                        { icon = "\u{f15b} ", key = "n", desc = "New File", action = ":ene | startinsert" },
                        { icon = "\u{f0257} ", key = "p", desc = "New Project", action = ":MeteorSetupProject" },
                        { icon = "\u{f15c} ", key = "f", desc = "Find File", action = ":Telescope find_files" },
                        { icon = "\u{f002} ", key = "g", desc = "Find Text", action = ":Telescope live_grep" },
                        { icon = "\u{f1da} ", key = "r", desc = "Recent Files", action = ":Telescope oldfiles" },
                        { icon = "\u{f07c} ", key = "o", desc = "Open Project", action = ":Telescope projects" },
                        { icon = "\u{f0c7} ", key = "s", desc = "Restore Session", section = "session" },
                        { icon = "\u{f53f} ", key = "t", desc = "Change Theme", action = ":Telescope theme_switcher" },
                        { icon = "\u{f121} ", key = "l", desc = "Languages", action = ":MeteorLanguages" },
                        { icon = "\u{f0e7} ", key = "L", desc = "Plugins", action = ":Lazy" },
                        { icon = "\u{f011} ", key = "q", desc = "Quit", action = ":qa" },
                    },
                },
                sections = {
                    { section = "header" },
                    -- Only when a newer release is out (found by the daily check)
                    function()
                        local latest = require("core.meteor.update").available()
                        if not latest then return {} end
                        return {
                            icon = "\u{f0e7b} ",
                            key = "u",
                            desc = "Update MeteorNvim to " .. latest,
                            action = ":MeteorUpdate",
                            padding = 1,
                        }
                    end,
                    { section = "keys", gap = 1, padding = 1 },
                    { section = "startup" },
                    -- Second column, on wide windows
                    { pane = 2, icon = "\u{f1da} ", title = "Recent Files", section = "recent_files", indent = 2, padding = { 2, 2 } },
                    { pane = 2, icon = "\u{f07c} ", title = "Projects", section = "projects", indent = 2, padding = 2 },
                    function()
                        local in_git = Snacks.git.get_root() ~= nil
                        return {
                            pane = 2,
                            icon = "\u{e702} ",
                            title = "Git Status",
                            section = "terminal",
                            enabled = in_git,
                            cmd = "git status --short --branch --renames",
                            height = 5,
                            padding = 1,
                            ttl = 5 * 60,
                            indent = 3,
                        }
                    end,
                },
            },
        },
    },
}
