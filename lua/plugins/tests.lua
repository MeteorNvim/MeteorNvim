-- Tests with neotest: run the test under the cursor, a file or everything, and see ✓ / ✗ next to each test.
-- The first time, neotest still has to read the file: wait (up to 5 s) until it has, or the run finds no tests
local function nt(fn)
    return function()
        local first = not package.loaded["neotest"]
        local neotest = require("neotest")
        if not first then return fn(neotest) end
        local buf, waited = vim.api.nvim_get_current_buf(), 0
        local function try()
            for _, id in ipairs(neotest.state.adapter_ids()) do
                if neotest.state.positions(id, { buffer = buf }) then return fn(neotest) end
            end
            waited = waited + 100
            if waited >= 5000 then return fn(neotest) end
            vim.defer_fn(try, 100)
        end
        try()
    end
end

return {
    {
        "nvim-neotest/neotest",
        lazy = true,
        dependencies = {
            "nvim-neotest/nvim-nio",
            "nvim-lua/plenary.nvim",
            "nvim-treesitter/nvim-treesitter",
            -- Adapters
            "nvim-neotest/neotest-python",
            "nvim-neotest/neotest-jest",
            "marilari88/neotest-vitest",
            { "fredrikaverpil/neotest-golang", version = "*" },
            "rouge8/neotest-rust",
            "lawrence-laz/neotest-zig",
        },
        cmd = { "Neotest" },
        keys = {
            { "<leader>Tt", nt(function(n) n.run.run() end), desc = "Tests: run the nearest" },
            { "<leader>Tf", nt(function(n) n.run.run(vim.fn.expand("%")) end), desc = "Tests: run this file" },
            { "<leader>Ta", nt(function(n) n.run.run(vim.uv.cwd()) end), desc = "Tests: run all" },
            { "<leader>Tl", nt(function(n) n.run.run_last() end), desc = "Tests: run the last again" },
            { "<leader>Td", nt(function(n) n.run.run({ strategy = "dap" }) end), desc = "Tests: debug the nearest" },
            { "<leader>Tx", nt(function(n) n.run.stop() end), desc = "Tests: stop" },
            { "<leader>Ts", nt(function(n) n.summary.toggle() end), desc = "Tests: summary panel" },
            { "<leader>To", nt(function(n) n.output.open({ enter = true, auto_close = true }) end), desc = "Tests: output of the nearest" },
            { "<leader>TO", nt(function(n) n.output_panel.toggle() end), desc = "Tests: output panel" },
            { "<leader>Tw", nt(function(n) n.watch.toggle(vim.fn.expand("%")) end), desc = "Tests: rerun this file on save" },
            { "]t", nt(function(n) n.jump.next({ status = "failed" }) end), desc = "Next failed test" },
            { "[t", nt(function(n) n.jump.prev({ status = "failed" }) end), desc = "Previous failed test" },
        },
        config = function()
            require("plugins.config.neotest")
        end,
    },
}
