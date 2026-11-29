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
}
