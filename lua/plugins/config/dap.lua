-- Debugger: nvim-dap + dap-ui. Adapters are installed with Mason (:MeteorLanguages or :MasonInstall codelldb...)
-- and set up by mason-nvim-dap, which also adds default configurations per language.
-- Debuggers installed outside Mason (codelldb, dlv, debugpy, lldb-dap, gdb 14+) are picked up from PATH
-- by core.meteor.system.
local dap = require("dap")
local dapui = require("dapui")
local project = require("core.meteor.project")

require("mason-nvim-dap").setup({
    automatic_installation = false,
    handlers = {}, -- default setup for every installed adapter
})
require("core.meteor.system").setup_dap()

dapui.setup()

-- Variable values next to the code while stepping
require("nvim-dap-virtual-text").setup({ commented = false, virt_text_pos = "eol" })

-- Breakpoints saved from the last session (see core.meteor.breakpoints)
local breakpoints = require("core.meteor.breakpoints")
for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then breakpoints.restore(buf) end
end

-- Open the UI while debugging
dap.listeners.after.event_initialized["meteor"] = function() dapui.open() end
dap.listeners.before.event_terminated["meteor"] = function() dapui.close() end
dap.listeners.before.event_exited["meteor"] = function() dapui.close() end

-- Debug configs from .meteor.json (or the project's template) show up first when you press F5
dap.providers.configs["meteor"] = function(bufnr)
    return project.debug_configs(bufnr)
end

-- "preLaunchTask": build before launching, like VS Code
dap.listeners.on_config["meteor"] = function(config)
    if config.preLaunchTask then
        local c = vim.deepcopy(config)
        local task = c.preLaunchTask
        c.preLaunchTask = nil
        if not project.run_sync(task) then
            error("preLaunchTask " .. task .. " failed", 0)
        end
        return c
    end
    return config
end

-- Gutter signs (Nerd Font icons)
local sign = vim.fn.sign_define
sign("DapBreakpoint", { text = "\u{f111}", texthl = "DiagnosticError" })          -- circle
sign("DapBreakpointCondition", { text = "\u{f059}", texthl = "DiagnosticWarn" })  -- question circle
sign("DapBreakpointRejected", { text = "\u{f05e}", texthl = "DiagnosticHint" })   -- ban
sign("DapLogPoint", { text = "\u{f075}", texthl = "DiagnosticInfo" })             -- comment
sign("DapStopped", { text = "\u{f061}", texthl = "DiagnosticOk", linehl = "Visual" }) -- arrow
