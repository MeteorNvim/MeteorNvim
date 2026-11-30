-- Single files: F6 runs (and F7 builds) the current file when it isn't part of a project MeteorNvim recognises,
-- so a lone main.c, script.py or exercise.rs works with no setup.
local M = {}

local function first(...)
    for _, bin in ipairs({ ... }) do
        if vim.fn.executable(bin) == 1 then return bin end
    end
end

-- Tasks run in the file's folder, so commands use plain file names (shorter commands and error messages)
local windows = vim.fn.has("win32") == 1
local exe = windows and '"${fileBasenameNoExtension}.exe"' or '"./${fileBasenameNoExtension}"'
local file = '"${fileBasename}"'

local function node_strips_types()
    if vim.fn.executable("node") == 0 then return false end
    local out = vim.system({ "node", "--version" }, { text = true }):wait(2000).stdout or ""
    local major, minor = out:match("v(%d+)%.(%d+)")
    major, minor = tonumber(major) or 0, tonumber(minor) or 0
    -- Type stripping is on by default from Node 22.18 and 23.6
    return major > 23 or (major == 23 and minor >= 6) or (major == 22 and minor >= 18)
end

--- Compiled languages: build to an executable next to the file, run it, debug it with codelldb (or lldb-dap / gdb).
local function compiled(build)
    return {
        tasks = { build = build, exec = exe, run = build .. " && " .. exe },
        debug = { {
            name = "Debug ${fileBasename}", type = "codelldb", request = "launch",
            program = "${fileDirname}/${fileBasenameNoExtension}" .. (windows and ".exe" or ""), cwd = "${fileDirname}", preLaunchTask = "build",
        } },
    }
end

local function interpreted(cmd, debug)
    return { tasks = { run = cmd .. " " .. file }, debug = debug }
end

--- @type table<string, fun(): { tasks: table<string,string>, debug?: table[] }?>
M.filetypes = {
    c = function()
        local cc = first("cc", "gcc", "clang")
        return cc and compiled(cc .. " -g -Wall -Wextra -o " .. exe .. " " .. file .. " -lm")
    end,
    cpp = function()
        local cxx = first("c++", "g++", "clang++")
        return cxx and compiled(cxx .. " -std=c++20 -g -Wall -Wextra -o " .. exe .. " " .. file)
    end,
    rust = function()
        return first("rustc") and compiled("rustc --edition 2021 -g -o " .. exe .. " " .. file)
    end,
    zig = function()
        if not first("zig") then return nil end
        local c = compiled("zig build-exe " .. file .. " -femit-bin=" .. exe)
        c.tasks.run = "zig run " .. file
        return c
    end,
    go = function()
        if not first("go") then return nil end
        return {
            tasks = { build = "go build -o " .. exe .. " " .. file, exec = exe, run = "go run " .. file },
            debug = { { name = "Debug ${fileBasename}", type = "delve", request = "launch", program = "${file}" } },
        }
    end,
    python = function()
        local py = first("python3", "python")
        return py and interpreted(py, { {
            name = "Debug ${fileBasename}", type = "python", request = "launch", program = "${file}",
            cwd = "${fileDirname}", console = "integratedTerminal",
        } })
    end,
    javascript = function()
        return first("node") and interpreted("node", { {
            name = "Debug ${fileBasename}", type = "pwa-node", request = "launch", program = "${file}", cwd = "${fileDirname}",
        } })
    end,
    typescript = function()
        local cmd = first("bun") and "bun run" or first("deno") and "deno run" or node_strips_types() and "node"
            or first("npx") and "npx --yes tsx"
        return cmd and interpreted(cmd)
    end,
    java = function()
        -- Java 11+ runs a single source file directly
        return first("java") and interpreted("java")
    end,
    lua = function()
        local lua = first("lua", "luajit")
        return interpreted(lua or "nvim -l")
    end,
    sh = function() return interpreted(first("bash", "sh") or "sh") end,
    bash = function() return interpreted("bash") end,
    zsh = function() return first("zsh") and interpreted("zsh") end,
    fish = function() return first("fish") and interpreted("fish") end,
    ruby = function() return first("ruby") and interpreted("ruby") end,
    php = function() return first("php") and interpreted("php") end,
    perl = function() return first("perl") and interpreted("perl") end,
    r = function() return first("Rscript") and interpreted("Rscript") end,
    julia = function() return first("julia") and interpreted("julia") end,
    haskell = function() return first("runghc") and interpreted("runghc") end,
    ocaml = function() return first("ocaml") and interpreted("ocaml") end,
    elixir = function() return first("elixir") and interpreted("elixir") end,
    kotlin = function()
        if not first("kotlinc") then return nil end
        if vim.api.nvim_buf_get_name(0):match("%.kts$") then return interpreted("kotlinc -script") end
        local jar = '"${fileBasenameNoExtension}.jar"'
        local build = "kotlinc " .. file .. " -include-runtime -d " .. jar
        return { tasks = { build = build, exec = "java -jar " .. jar, run = build .. " && java -jar " .. jar } }
    end,
    -- .NET 10+ runs a single .cs file directly
    cs = function() return first("dotnet") and interpreted("dotnet run") end,
    dart = function() return first("dart") and interpreted("dart run") end,
    swift = function() return first("swift") and interpreted("swift") end,
}

--- Tasks and debug configs for the file in buf, or nil when its filetype isn't supported.
--- Tasks run in the file's folder, so the program finds files next to it.
function M.get(buf)
    buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
    if vim.bo[buf].buftype ~= "" or vim.api.nvim_buf_get_name(buf) == "" then return nil end
    local ft = vim.bo[buf].filetype
    local make = M.filetypes[ft]
    local built = make and make()
    if not built then return nil end
    local tasks = {}
    for name, cmd in pairs(built.tasks) do
        tasks[name] = { cmd = cmd, cwd = "${fileDirname}" }
    end
    return { name = "Single file (" .. ft .. ")", tasks = tasks, debug = built.debug or {} }
end

return M
