-- Language servers and debuggers installed outside Mason (system package manager, rustup, pip, a manual download...).
-- If a tool MeteorNvim knows about is in your PATH, it's set up the same way as if Mason had installed it.
-- Turn it off with vim.g.meteor_system_tools = false in lua/userconfig/init.lua.
local M = {}

local function enabled()
    return vim.g.meteor_system_tools ~= false
end

local function has(bin)
    return vim.fn.executable(bin) == 1
end

local function in_mason(bin)
    local path = vim.fn.exepath(bin)
    local mason = vim.fs.joinpath(vim.fn.stdpath("data"), "mason")
    return path ~= "" and vim.startswith(vim.fs.normalize(path), vim.fs.normalize(mason))
end

local function run(cmd)
    local ok, res = pcall(function() return vim.system(cmd, { text = true }):wait(3000) end)
    if not ok or res.code ~= 0 then return nil end
    return (res.stdout or "") .. (res.stderr or "")
end

---------------------------------------------------------------------------
-- Language servers
---------------------------------------------------------------------------

-- lspconfig names of the servers in :MeteorLanguages. vue_ls is left out: its config points into Mason's folders.
-- Also servers that come with their language's toolchain rather than Mason (dartls, sourcekit, hls, ocamllsp...).
local servers = {
    "clangd", "cssls", "gopls", "html", "emmet_language_server", "tailwindcss", "jdtls", "vtsls", "eslint",
    "jsonls", "yamlls", "lua_ls", "pyright", "ruff", "rust_analyzer", "zls",
    "bashls", "omnisharp", "dockerls", "docker_compose_language_service", "kotlin_lsp", "texlab", "marksman",
    "nil_ls", "ocamllsp", "intelephense", "ruby_lsp", "sqls", "svelte", "terraformls", "taplo", "lemminx",
    "dartls", "sourcekit", "hls", "elixirls",
}

-- Servers whose cmd is a function (or has no default): the binary to look for
local bins = { ruby_lsp = "ruby-lsp", svelte = "svelteserver", elixirls = "elixir-ls", omnisharp = "OmniSharp" }

-- Changes when enabled from PATH: sourcekit-lsp ships with Xcode and would also attach to C/C++ next to clangd
local overrides = {
    sourcekit = { filetypes = { "swift" } },
    elixirls = { cmd = { "elixir-ls" } },
}

-- Binaries that may exist without working (rustup installs a rust-analyzer proxy even without the component)
local lsp_verify = { rust_analyzer = { "rust-analyzer", "--version" } }

local function server_bin(name)
    if bins[name] then
        -- OmniSharp is also installed lowercase
        if name == "omnisharp" and not has("OmniSharp") then return "omnisharp" end
        return bins[name]
    end
    local ok, config = pcall(function() return vim.lsp.config[name] end)
    if ok and config and type(config.cmd) == "table" then return config.cmd[1] end
end

M.lsp_found = {} -- name -> binary path, for :checkhealth meteor

--- vim.lsp.enable() the known servers found in PATH but not installed with Mason.
function M.setup_lsp()
    if not enabled() then return end
    for _, name in ipairs(servers) do
        local bin = server_bin(name)
        if bin and has(bin) and not in_mason(bin) then
            local function enable()
                M.lsp_found[name] = vim.fn.exepath(bin)
                if overrides[name] then vim.lsp.config(name, overrides[name]) end
                vim.lsp.enable(name)
            end
            if lsp_verify[name] then
                vim.system(lsp_verify[name], { text = true }, function(res)
                    if res.code == 0 then vim.schedule(enable) end
                end)
            else
                enable()
            end
        end
    end
end

---------------------------------------------------------------------------
-- Debug adapters
---------------------------------------------------------------------------

M.dap_found = {} -- adapter -> description, for :checkhealth meteor

local function mason_setup(name)
    require("mason-nvim-dap").default_setup({
        name = name,
        adapters = require("mason-nvim-dap.mappings.adapters")[name],
        configurations = require("mason-nvim-dap.mappings.configurations")[name],
        filetypes = require("mason-nvim-dap.mappings.filetypes")[name],
    })
end

local function python_with_debugpy()
    for _, py in ipairs({ "python3", "python" }) do
        if has(py) and run({ py, "-c", "import debugpy" }) then return vim.fn.exepath(py) end
    end
end

local function gdb_version()
    local out = has("gdb") and run({ "gdb", "--version" })
    if not out then return nil end
    local last
    for v in out:match("[^\n]*"):gmatch("(%d+)%.%d+") do last = tonumber(v) end
    return last
end

--- Native debugger to stand in for codelldb: lldb-dap (LLVM 18+), lldb-vscode (older LLVM) or gdb 14+.
local function native_debugger()
    for _, bin in ipairs({ "lldb-dap", "lldb-vscode" }) do
        if has(bin) then
            return "lldb", { type = "executable", command = vim.fn.exepath(bin), name = "lldb" }, bin
        end
    end
    local v = gdb_version()
    if v and v >= 14 then
        return "gdb", { type = "executable", command = vim.fn.exepath("gdb"), args = { "--interpreter=dap", "--eval-command", "set print pretty on" } }, "gdb " .. v
    end
end

--- Register the debug adapters found in PATH that Mason didn't set up. Runs after mason-nvim-dap.
function M.setup_dap()
    local dap = require("dap")

    -- JavaScript / TypeScript (the templates use "pwa-node"). mason-nvim-dap doesn't define it, so this also
    -- covers js-debug-adapter installed with Mason.
    if not dap.adapters["pwa-node"] and has("js-debug-adapter") and (enabled() or in_mason("js-debug-adapter")) then
        dap.adapters["pwa-node"] = {
            type = "server",
            host = "localhost",
            port = "${port}",
            executable = { command = vim.fn.exepath("js-debug-adapter"), args = { "${port}" } },
        }
        dap.adapters.node = dap.adapters["pwa-node"]
        for _, ft in ipairs({ "javascript", "typescript" }) do
            dap.configurations[ft] = vim.list_extend(dap.configurations[ft] or {}, {
                { name = "Node: Launch file", type = "pwa-node", request = "launch", program = "${file}", cwd = "${workspaceFolder}" },
            })
        end
        if not in_mason("js-debug-adapter") then M.dap_found["pwa-node"] = vim.fn.exepath("js-debug-adapter") end
    end

    if not enabled() then return end

    if not dap.adapters.codelldb and has("codelldb") then
        mason_setup("codelldb")
        M.dap_found.codelldb = vim.fn.exepath("codelldb")
    end

    if not dap.adapters.delve and has("dlv") then
        mason_setup("delve")
        M.dap_found.delve = vim.fn.exepath("dlv")
    end

    if not dap.adapters.python then
        if has("debugpy-adapter") then
            mason_setup("python")
            M.dap_found.python = vim.fn.exepath("debugpy-adapter")
        else
            local py = python_with_debugpy()
            if py then
                mason_setup("python")
                dap.adapters.python = { type = "executable", command = py, args = { "-m", "debugpy.adapter" } }
                M.dap_found.python = py .. " -m debugpy.adapter"
            end
        end
    end

    -- No codelldb: C, C++, Rust and Zig configs (yours, the templates' and the defaults) run on lldb-dap or gdb
    if not dap.adapters.codelldb then
        local name, adapter, what = native_debugger()
        if name then
            dap.adapters[name] = adapter
            M.dap_found[name] = what .. " (used for codelldb configs)"
            local configs = require("mason-nvim-dap.mappings.configurations").codelldb
            for _, ft in ipairs(require("mason-nvim-dap.mappings.filetypes").codelldb) do
                dap.configurations[ft] = vim.list_extend(dap.configurations[ft] or {}, vim.deepcopy(configs))
            end
            dap.listeners.on_config["meteor.native"] = function(config)
                if config.type ~= "codelldb" or dap.adapters.codelldb then return config end
                local c = vim.deepcopy(config)
                c.type = name
                if name == "gdb" then
                    c.stopAtBeginningOfMainSubprogram = c.stopOnEntry
                    c.stopOnEntry = nil
                end
                c.console = nil
                return c
            end
        end
    end
end

return M
