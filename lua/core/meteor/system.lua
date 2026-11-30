-- Language servers and debuggers installed outside Mason (system package manager, ports, rustup, pip, a download...).
-- A tool MeteorNvim knows about is set up the same way as if Mason had installed it, when it's found:
--   1. where you said it is: :MeteorTool clangd /usr/local/bin/clangd19 (saved in settings.json), or
--      vim.g.meteor_tools = { clangd = "..." } in lua/userconfig/init.lua (wins over settings.json)
--   2. in your PATH
--   3. with a version in its name, in PATH: clangd19, clangd-19 (FreeBSD ports, Debian)
--   4. in LLVM's usual folders: /usr/local/llvm*/bin, /usr/lib/llvm-*/bin, Homebrew's llvm
-- Turn off 2-4 with vim.g.meteor_system_tools = false (what you set with :MeteorTool still applies).
local M = {}

local function enabled()
    return vim.g.meteor_system_tools ~= false
end

local sep = vim.fn.has("win32") == 1 and ";" or ":"

local function is_exe(path)
    return path and path ~= "" and vim.fn.executable(path) == 1
end

local function mason_dir()
    return vim.fs.normalize(vim.fs.joinpath(vim.fn.stdpath("data"), "mason"))
end

local function in_mason(path)
    return path ~= nil and vim.startswith(vim.fs.normalize(path), mason_dir())
end

local function run(cmd)
    local ok, res = pcall(function() return vim.system(cmd, { text = true }):wait(3000) end)
    if not ok or res.code ~= 0 then return nil end
    return (res.stdout or "") .. (res.stderr or "")
end

---------------------------------------------------------------------------
-- Finding tools
---------------------------------------------------------------------------

--- Paths you set: settings.json "tools", then vim.g.meteor_tools on top.
function M.settings()
    local ok, saved = pcall(require("core.utils.json").getValue, "tools")
    local tools = vim.deepcopy(ok and type(saved) == "table" and saved or {})
    for k, v in pairs(type(vim.g.meteor_tools) == "table" and vim.g.meteor_tools or {}) do tools[k] = v end
    return tools
end

local extra_dirs = { "/usr/local/llvm*/bin", "/usr/lib/llvm-*/bin", "/opt/homebrew/opt/llvm/bin", "/usr/local/opt/llvm/bin" }

local function search_dirs()
    local dirs = vim.split(vim.env.PATH or "", sep, { trimempty = true })
    local llvm = {}
    for _, pattern in ipairs(extra_dirs) do vim.list_extend(llvm, vim.fn.glob(pattern, false, true)) end
    -- Newest LLVM first
    table.sort(llvm, function(a, b) return (tonumber(a:match("(%d+)")) or 0) > (tonumber(b:match("(%d+)")) or 0) end)
    return dirs, llvm
end

local cache = {}
local versioned_index

--- Binaries in PATH with a version at the end of their name, by name without it: { clangd = { path, v } }.
--- Built once: one look at each PATH folder.
function M.versioned()
    if versioned_index then return versioned_index end
    versioned_index = {}
    local dirs = search_dirs()
    for _, dir in ipairs(dirs) do
        pcall(function()
            for name, type in vim.fs.dir(dir) do
                local base, v = name:match("^(.-)%-?(%d+)$")
                v = tonumber(v)
                if base and base ~= "" and v and type ~= "directory" then
                    local cur = versioned_index[base]
                    if not cur or v > cur.v then
                        local path = vim.fs.joinpath(dir, name)
                        if is_exe(path) then versioned_index[base] = { path = path, v = v } end
                    end
                end
            end
        end)
    end
    return versioned_index
end

--- Where a tool is: path and how it was found ("setting", "PATH", "versioned"), or nil.
--- A setting that doesn't point to an executable returns nil, "missing".
function M.find(bin)
    if cache[bin] then return cache[bin][1], cache[bin][2] end
    local function done(path, source)
        cache[bin] = { path, source }
        return path, source
    end

    local set = M.settings()[bin]
    if set then
        local path = vim.fn.expand(set)
        if is_exe(path) then return done(vim.fn.exepath(path) ~= "" and vim.fn.exepath(path) or path, "setting") end
        return done(nil, "missing")
    end

    local path = vim.fn.exepath(bin)
    if path ~= "" then return done(path, "PATH") end
    if not enabled() then return done(nil) end

    -- clangd19, clangd-19, lldb-dap18...: the highest version
    local best = M.versioned()[bin]
    best = best and best.path
    if best then return done(best, "versioned") end
    local _, llvm = search_dirs()
    for _, dir in ipairs(llvm) do
        local p = vim.fs.joinpath(dir, bin)
        if is_exe(p) then return done(p, "versioned") end
    end
    return done(nil)
end

--- Forget what was found (after :MeteorTool changes a path).
function M.reset() cache, versioned_index = {}, nil end

--- Whether MeteorNvim may use this tool: always when you set it or Mason installed it, else unless
--- vim.g.meteor_system_tools = false.
local function allowed(path, source)
    return path ~= nil and (source == "setting" or enabled() or in_mason(path))
end

local function has(bin) return M.find(bin) ~= nil end

--- find() limited to what MeteorNvim may use
local function usable(bin)
    local path, source = M.find(bin)
    if allowed(path, source) then return path, source end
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

-- Changes when enabled from outside Mason: sourcekit-lsp ships with Xcode and would also attach to C/C++ next to clangd
local lsp_overrides = {
    sourcekit = { filetypes = { "swift" } },
    elixirls = { cmd = { "elixir-ls" } },
}

-- Binaries that may exist without working (rustup installs a rust-analyzer proxy even without the component)
local lsp_verify = { rust_analyzer = { "--version" } }

local function server_cmd(name)
    local ok, config = pcall(function() return vim.lsp.config[name] end)
    return ok and config and type(config.cmd) == "table" and config.cmd or nil
end

local function server_bin(name)
    if bins[name] then
        -- OmniSharp is also installed lowercase
        if name == "omnisharp" and not has("OmniSharp") and has("omnisharp") then return "omnisharp" end
        return bins[name]
    end
    local cmd = server_cmd(name)
    return cmd and cmd[1]
end

M.lsp_found = {} -- name -> description, for :checkhealth meteor

--- vim.lsp.enable() the known servers found outside Mason (or pointed to with :MeteorTool).
function M.setup_lsp()
    for _, name in ipairs(servers) do
        local bin = server_bin(name)
        local path, source
        if bin then path, source = usable(bin) end
        -- Mason's own copy is in PATH too: mason-lspconfig already enables it
        if path and not in_mason(path) then
            local function enable()
                M.lsp_found[name] = path .. (source == "PATH" and "" or " (" .. source .. ")")
                local config = vim.deepcopy(lsp_overrides[name] or {})
                if source ~= "PATH" then
                    local cmd = config.cmd or server_cmd(name)
                    if cmd then
                        config.cmd = vim.list_extend({ path }, vim.list_slice(cmd, 2))
                    else
                        -- cmd is a function that runs the binary by name: let it find this one
                        vim.env.PATH = vim.fs.dirname(path) .. sep .. vim.env.PATH
                    end
                end
                if next(config) then vim.lsp.config(name, config) end
                vim.lsp.enable(name)
            end
            if lsp_verify[name] then
                vim.system(vim.list_extend({ path }, lsp_verify[name]), { text = true }, function(res)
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

--- Point an adapter at a binary (mason-nvim-dap's look the binary up by name in PATH).
local function set_command(adapter, path)
    if adapter.executable then adapter.executable.command = path else adapter.command = path end
end

local function python_with_debugpy()
    for _, py in ipairs({ "python3", "python" }) do
        local path = usable(py)
        if path and run({ path, "-c", "import debugpy" }) then return path end
    end
end

local function gdb_version(path)
    local out = path and run({ path, "--version" })
    if not out then return nil end
    local last
    for v in out:match("[^\n]*"):gmatch("(%d+)%.%d+") do last = tonumber(v) end
    return last
end

--- Native debugger to stand in for codelldb: lldb-dap (LLVM 18+), lldb-vscode (older LLVM) or gdb 14+.
local function native_debugger()
    for _, bin in ipairs({ "lldb-dap", "lldb-vscode" }) do
        local path = usable(bin)
        if path then
            return "lldb", { type = "executable", command = path, name = "lldb" }, path
        end
    end
    local gdb = usable("gdb")
    local v = gdb_version(gdb)
    if v and v >= 14 then
        return "gdb", { type = "executable", command = gdb, args = { "--interpreter=dap", "--eval-command", "set print pretty on" } }, gdb .. " (" .. v .. ")"
    end
end

-- adapter -> binary, for the ones set up by name
local adapter_bins = { codelldb = "codelldb", delve = "dlv", ["pwa-node"] = "js-debug-adapter", python = "debugpy-adapter" }

--- Register the debug adapters found outside Mason. Runs after mason-nvim-dap.
function M.setup_dap()
    local dap = require("dap")

    -- JavaScript / TypeScript (the templates use "pwa-node"). mason-nvim-dap doesn't define it, so this also
    -- covers js-debug-adapter installed with Mason.
    local js = usable("js-debug-adapter")
    if not dap.adapters["pwa-node"] and js then
        dap.adapters["pwa-node"] = {
            type = "server",
            host = "localhost",
            port = "${port}",
            executable = { command = js, args = { "${port}" } },
        }
        dap.adapters.node = dap.adapters["pwa-node"]
        for _, ft in ipairs({ "javascript", "typescript" }) do
            dap.configurations[ft] = vim.list_extend(dap.configurations[ft] or {}, {
                { name = "Node: Launch file", type = "pwa-node", request = "launch", program = "${file}", cwd = "${workspaceFolder}" },
            })
        end
        if not in_mason(js) then M.dap_found["pwa-node"] = js end
    end

    for _, pair in ipairs({ { "codelldb", "codelldb" }, { "delve", "dlv" } }) do
        local name, bin = pair[1], pair[2]
        local path = not dap.adapters[name] and usable(bin)
        if path then
            mason_setup(name)
            if dap.adapters[name] then set_command(dap.adapters[name], path) end
            M.dap_found[name] = path
        end
    end

    if not dap.adapters.python then
        local adapter = usable("debugpy-adapter")
        local py = not adapter and python_with_debugpy()
        if adapter or py then
            mason_setup("python")
            dap.adapters.python = adapter and { type = "executable", command = adapter }
                or { type = "executable", command = py, args = { "-m", "debugpy.adapter" } }
            M.dap_found.python = adapter or (py .. " -m debugpy.adapter")
        end
    end

    -- What you set with :MeteorTool wins over Mason's copy too
    local settings = M.settings()
    for name, bin in pairs(adapter_bins) do
        local path, source = M.find(bin)
        if settings[bin] and source == "setting" and dap.adapters[name] then
            set_command(dap.adapters[name], path)
            M.dap_found[name] = path .. " (setting)"
        end
    end

    -- No codelldb: C, C++, Rust and Zig configs (yours, the templates' and the defaults) run on lldb-dap or gdb
    if not dap.adapters.codelldb then
        local name, adapter, what = native_debugger()
        if name then
            dap.adapters[name] = adapter
            M.dap_found[name] = what .. ", used for codelldb configs"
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

---------------------------------------------------------------------------
-- :MeteorTool
---------------------------------------------------------------------------

local debug_bins = { "codelldb", "lldb-dap", "gdb", "dlv", "debugpy-adapter", "python3", "js-debug-adapter" }

--- Every tool name :MeteorTool knows (for completion and the list).
function M.tool_names()
    local names, seen = {}, {}
    local function add(n) if n and not seen[n] then seen[n] = true names[#names + 1] = n end end
    for _, s in ipairs(servers) do add(server_bin(s)) end
    for _, b in ipairs(debug_bins) do add(b) end
    for b in pairs(M.settings()) do add(b) end
    table.sort(names)
    return names
end

local function notify(msg, level)
    vim.notify(msg, level or vim.log.levels.INFO, { title = "MeteorNvim" })
end

--- :MeteorTool [name [path]]
---   no arguments: what was found for each tool, and where
---   name path: use this binary for the tool (saved in settings.json)
---   name -: forget the path you set
function M.command(args)
    local name, path = args[1], args[2]
    local json = require("core.utils.json")
    if not name then
        local lines = { "Tool                          Path" }
        for _, bin in ipairs(M.tool_names()) do
            local p, source = M.find(bin)
            if p or source then
                local where = p and (in_mason(p) and "Mason" or source == "setting" and "set by you" or source == "versioned" and "found with a version in its name" or "PATH")
                    or "set by you, but not found"
                lines[#lines + 1] = string.format("%-29s %s  (%s)", bin, p or M.settings()[bin], where)
            end
        end
        vim.list_extend(lines, { "", "Not listed? It wasn't found. Set it with :MeteorTool <name> <path>" })
        return notify(table.concat(lines, "\n"))
    end

    local ok, saved = pcall(json.getValue, "tools")
    local tools = ok and type(saved) == "table" and saved or {}
    if path == nil or path == "-" then
        if tools[name] == nil then return notify("No path set for " .. name) end
        tools[name] = nil
        json.setValue("tools", next(tools) and tools or nil)
        M.reset()
        return notify("Forgot the path for " .. name .. ". Restart Neovim to use the one in your PATH or Mason's.")
    end
    path = vim.fn.fnamemodify(vim.fn.expand(path), ":p")
    if not is_exe(path) then
        return notify(path .. " isn't an executable file", vim.log.levels.ERROR)
    end
    tools[name] = path
    json.setValue("tools", tools)
    M.reset()
    notify(string.format("%s: %s\nSaved in settings.json. Restart Neovim to use it.", name, path))
end

return M
