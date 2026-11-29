-- MeteorNvim's own features: project tasks, templates, language packs, terminals, health and updates.
local M = {}

local function cmd(name, fn, opts)
    vim.api.nvim_create_user_command(name, fn, opts or {})
end

local function lazy(mod, fn, ...)
    local args = { ... }
    return function() require(mod)[fn](unpack(args)) end
end

function M.setup()
    -- The leader has to be set before any <leader> mapping (lua/userconfig/mappings.lua may change it)
    vim.g.mapleader = vim.g.mapleader or " "

    -- Commands
    cmd("MeteorRun", function(o) require("core.meteor.project").run(o.args) end, {
        nargs = "?",
        desc = "Run a project task (build, run, test...)",
        complete = function()
            return require("core.meteor.project").task_names(require("core.meteor.project").get())
        end,
    })
    cmd("MeteorInit", function(o) require("core.meteor.project").init(o.args ~= "" and o.args or nil) end, {
        nargs = "?",
        desc = "Create a .meteor.json for this project",
        complete = function()
            return vim.tbl_map(function(t) return t.id end, require("core.meteor.templates").list)
        end,
    })
    cmd("MeteorSetupProject", lazy("core.meteor.scaffold", "setup_project"), { desc = "Create a new project" })
    cmd("MeteorLanguages", lazy("core.meteor.languages", "pick"), { desc = "Install language servers, formatters and debuggers" })
    cmd("MeteorUpdate", lazy("core.meteor.update", "update"), { desc = "Update MeteorNvim" })
    cmd("MeteorChangelog", lazy("core.meteor.update", "changelog"), { desc = "What's new in MeteorNvim" })
    cmd("MeteorVersion", function()
        require("core.meteor.update").check(true)
    end, { desc = "Show the MeteorNvim version and check for updates" })
    cmd("MeteorHealth", "checkhealth meteor", { desc = "Check MeteorNvim's requirements" })

    -- Keymaps (set before lua/userconfig/mappings.lua, which can override them)
    local map = function(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { silent = true, desc = desc })
    end
    local run = function(name) return function() require("core.meteor.project").run(name) end end
    map("n", "<F6>", run("run"), "Run the project")
    map("n", "<F7>", run("build"), "Build the project")
    map("n", "<F8>", run("test"), "Test the project")
    map("n", "<leader>p", run(nil), "Pick a project task")
    map("n", "<leader>o", lazy("core.meteor.terminal", "toggle_last_task"), "Show/hide the last task's output")
    map({ "n", "i", "t" }, "<C-t>", lazy("core.meteor.terminal", "toggle"), "Toggle the terminal")
    map("n", "<leader>sT", lazy("core.meteor.terminal", "toggle_here"), "Terminal in this window / back to the file")
    map("n", "<leader>g", lazy("core.meteor.terminal", "lazygit"), "lazygit")

    -- Update check, once Neovim is idle
    if vim.g.meteor_update_check ~= false then
        vim.api.nvim_create_autocmd("User", {
            pattern = "VeryLazy",
            once = true,
            callback = function()
                vim.defer_fn(function() require("core.meteor.update").check() end, 3000)
            end,
        })
    end
end

--- Project entries at the top of the right-click menu (after lua/userconfig/contextmenu.lua built it)
function M.context_menu()
    local items = {
        { "Run", "MeteorRun run" },
        { "Build", "MeteorRun build" },
        { "Test", "MeteorRun test" },
        { "Debug", "lua require('dap').continue()" },
        { "Tasks…", "MeteorRun" },
    }
    for i, item in ipairs(items) do
        vim.cmd(string.format([[silent! anoremenu 90.%d Meteor.%s <cmd>%s<CR>]], i, item[1]:gsub(" ", "\\ "), item[2]))
    end
    vim.cmd([[silent! anoremenu 90.9 Meteor.-project- *]])
end

return M
