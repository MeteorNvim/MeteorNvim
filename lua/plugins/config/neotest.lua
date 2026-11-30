-- neotest: test runner (Space T t/f/a/d/s/o, ]t [t). Adapters load only for the tools you have.
local function has(bin) return vim.fn.executable(bin) == 1 end

local adapters = {
    -- pytest or unittest, from the project's virtualenv when there is one
    require("neotest-python")({ dap = { justMyCode = false } }),
    require("neotest-vitest"),
    require("neotest-jest")({}),
}

if has("go") then
    adapters[#adapters + 1] = require("neotest-golang")({ runner = has("gotestsum") and "gotestsum" or "go" })
end
-- neotest-rust runs the tests with cargo-nextest
if has("cargo-nextest") then
    adapters[#adapters + 1] = require("neotest-rust")({ dap_adapter = "codelldb" })
end
if has("zig") then
    adapters[#adapters + 1] = require("neotest-zig")({ dap = { adapter = "codelldb" } })
end

require("neotest").setup({
    adapters = adapters,
    -- Failures as diagnostics on the failing line, and a short output popup
    diagnostic = { enabled = true, severity = vim.diagnostic.severity.ERROR },
    status = { virtual_text = true, signs = true },
    output = { open_on_run = false },
    quickfix = { enabled = false },
    floating = { border = "rounded" },
    icons = {
        passed = "\u{f00c}",  -- check
        failed = "\u{f00d}",  -- times
        running = "\u{f110}", -- spinner
        skipped = "\u{f05e}", -- ban
        unknown = "\u{f128}", -- question
        watching = "\u{f06e}", -- eye
    },
})
