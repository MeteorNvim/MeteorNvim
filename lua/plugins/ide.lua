-- IDE features: terminals, tasks and the debugger (see lua/core/meteor/)
local function dap(fn)
    return function() require("dap")[fn]() end
end

return {
    {
        "akinsho/toggleterm.nvim",
        version = "*",
        cmd = { "ToggleTerm", "TermExec" },
        lazy = true,
        opts = {
            shade_terminals = false,
            float_opts = { border = "rounded" },
        },
    },

    {
        "mfussenegger/nvim-dap",
        lazy = true,
        dependencies = {
            "rcarriga/nvim-dap-ui",
            "theHamsta/nvim-dap-virtual-text",
            "nvim-neotest/nvim-nio",
            "jay-babu/mason-nvim-dap.nvim",
            "mason-org/mason.nvim",
        },
        keys = {
            { "<F5>", dap("continue"), desc = "Debug: start / continue" },
            { "<S-F5>", dap("terminate"), desc = "Debug: stop" },
            { "<F17>", dap("terminate"), desc = "Debug: stop" }, -- Shift+F5 in many terminals
            { "<F9>", dap("toggle_breakpoint"), desc = "Debug: toggle breakpoint" },
            { "<F10>", dap("step_over"), desc = "Debug: step over" },
            { "<F11>", dap("step_into"), desc = "Debug: step into" },
            { "<S-F11>", dap("step_out"), desc = "Debug: step out" },
            { "<F23>", dap("step_out"), desc = "Debug: step out" }, -- Shift+F11 in many terminals
            {
                "<leader>db",
                function() require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: ")) end,
                desc = "Debug: conditional breakpoint",
            },
            { "<leader>du", function() require("dapui").toggle() end, desc = "Debug: toggle UI" },
        },
        cmd = { "DapContinue", "DapToggleBreakpoint", "DapNew" },
        config = function()
            require("plugins.config.dap")
        end,
    },

    -- Sessions: each project's open files and splits are saved when you quit, and restored from the start
    -- screen ("s", or by picking the project under Projects)
    {
        "folke/persistence.nvim",
        event = "BufReadPre",
        init = function()
            vim.opt.sessionoptions = { "buffers", "curdir", "folds", "help", "tabpages", "winsize", "skiprtp" }
            -- Terminals, file trees and other panels don't restore well: close them before saving
            vim.api.nvim_create_autocmd("User", {
                pattern = "PersistenceSavePre",
                callback = function()
                    pcall(vim.cmd, "NvimTreeClose")
                    pcall(function() require("dapui").close() end)
                    for _, win in ipairs(vim.api.nvim_list_wins()) do
                        local buf = vim.api.nvim_win_get_buf(win)
                        local floating = vim.api.nvim_win_get_config(win).relative ~= ""
                        if floating or vim.bo[buf].buftype == "terminal" or vim.bo[buf].buftype == "quickfix" then
                            pcall(vim.api.nvim_win_close, win, true)
                        end
                    end
                end,
            })
        end,
        opts = {},
        keys = {
            { "<leader>ws", function() require("persistence").load() end, desc = "Session: restore this folder's" },
            { "<leader>wl", function() require("persistence").load({ last = true }) end, desc = "Session: restore the last one" },
            { "<leader>wp", function() require("persistence").select() end, desc = "Session: pick one" },
            { "<leader>wd", function() require("persistence").stop() end, desc = "Session: don't save this one" },
        },
    },
}
