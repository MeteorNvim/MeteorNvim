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
                    -- Only when a newer release is out (found by the update check)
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
                    { pane = 2, icon = "\u{f1da} ", title = "Recent Files", section = "recent_files", indent = 2, padding = 2 },
                    { pane = 2, icon = "\u{f07c} ", title = "Projects", section = "projects", indent = 2, padding = 2 },
                    -- git status as text (a terminal section prints "[Process exited 0]" on Neovim 0.12)
                    function()
                        local root = Snacks.git.get_root()
                        if not root then return {} end
                        local res = vim.system({ "git", "-C", root, "status", "--short", "--branch", "--renames" }, { text = true }):wait(2000)
                        if res.code ~= 0 then return {} end
                        local items = { { pane = 2, icon = "\u{e702} ", title = "Git Status" } }
                        local lines = vim.split(vim.trim(res.stdout), "\n")
                        for i, line in ipairs(lines) do
                            if i > 6 then
                                items[#items + 1] = { pane = 2, indent = 3, text = { { string.format("… %d more", #lines - 6), hl = "Comment" } } }
                                break
                            end
                            local text
                            if i == 1 then
                                local branch, rest = line:match("^## (%S+)(.*)$")
                                text = { { "\u{e725} ", hl = "Special" }, { branch or line, hl = "Function" }, { rest or "", hl = "Comment" } }
                            else
                                local code, file = line:sub(1, 2), line:sub(4)
                                local hl = code:find("?") and "Comment" or code:find("D") and "Removed" or code:find("A") and "Added" or "Changed"
                                text = { { code .. " ", hl = hl }, { file, hl = "Normal" } }
                            end
                            items[#items + 1] = { pane = 2, indent = 3, text = text }
                        end
                        items[#items].padding = 1
                        return items
                    end,
                },
            },
        },
    },
}
