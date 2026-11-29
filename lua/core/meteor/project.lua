-- Project file (.meteor.json): tasks to build, run and test, and debug configurations.
--
-- {
--   "$schema": "https://meteornvim.github.io/MeteorDocs/meteor.schema.json",
--   "tasks": { "build": "cargo build", "run": { "cmd": "cargo run", "env": { "RUST_LOG": "debug" } } },
--   "debug": [ { "name": "Debug app", "type": "codelldb", "program": "${workspaceFolder}/target/debug/app" } ]
-- }
--
-- Without the file, tasks come from the project's template (Cargo.toml, package.json...), see templates.lua.
-- Neovim asks once before trusting each .meteor.json (vim.secure), since its tasks run shell commands.
local M = {}

local templates = require("core.meteor.templates")

M.filename = ".meteor.json"
M.schema = "https://meteornvim.github.io/MeteorDocs/meteor.schema.json"

local root_markers = { M.filename, ".git" }
for _, t in ipairs(templates.list) do vim.list_extend(root_markers, t.markers) end

local function notify(msg, level)
    vim.notify(msg, level or vim.log.levels.INFO, { title = "MeteorNvim" })
end

--- The project root for the current buffer: the nearest folder with a .meteor.json, else a project marker.
function M.root(buf)
    buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
    -- Terminals, file trees and other special buffers: use the working directory
    local path = vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) or ""
    local start = path ~= "" and vim.fs.dirname(path) or vim.fn.getcwd()
    local file = vim.fs.find(M.filename, { path = start, upward = true, stop = vim.uv.os_homedir() })[1]
    if file then return vim.fs.dirname(file) end
    return vim.fs.root(start, root_markers) or vim.fn.getcwd()
end

--- Read and decode root/.meteor.json. Returns nil when absent, untrusted or invalid.
local function read_file(root)
    local path = vim.fs.joinpath(root, M.filename)
    if not vim.uv.fs_stat(path) then return nil end
    -- Prompts the first time (and whenever the file changes), like 'exrc'
    local content = vim.secure.read(path)
    if not content then
        notify(M.filename .. " isn't trusted: its tasks are disabled. Trust it with :trust " .. path, vim.log.levels.WARN)
        return nil
    end
    local ok, data = pcall(vim.json.decode, content, { luanil = { object = true, array = true } })
    if not ok or type(data) ~= "table" then
        notify("Invalid " .. path .. ": " .. tostring(data), vim.log.levels.ERROR)
        return nil
    end
    return data
end

--- @class meteor.Project
--- @field root string
--- @field file? string path of .meteor.json, nil when the tasks come from a template
--- @field template? meteor.Template
--- @field tasks table<string, string|{cmd:string, cwd?:string, env?:table<string,string>}>
--- @field debug table[]

--- @return meteor.Project
function M.get(buf)
    local root = M.root(buf)
    local data = read_file(root)
    if data then
        return {
            root = root,
            file = vim.fs.joinpath(root, M.filename),
            tasks = type(data.tasks) == "table" and data.tasks or {},
            debug = type(data.debug) == "table" and data.debug or {},
        }
    end
    local template = templates.detect(root)
    local built = template and template.build(root) or {}
    return { root = root, template = template, tasks = built.tasks or {}, debug = built.debug or {} }
end

--- Replace ${workspaceFolder}, ${file}… (the VS Code names) in a string.
function M.expand(s, root)
    if type(s) ~= "string" then return s end
    local file = vim.api.nvim_buf_get_name(0)
    local vars = {
        workspaceFolder = root,
        workspaceFolderBasename = vim.fs.basename(root),
        file = file,
        fileBasename = vim.fs.basename(file),
        fileBasenameNoExtension = vim.fn.fnamemodify(file, ":t:r"),
        fileDirname = vim.fs.dirname(file),
        relativeFile = vim.fs.relpath and vim.fs.relpath(root, file) or file,
        cwd = vim.fn.getcwd(),
    }
    return (s:gsub("%${(%w+)}", function(name) return vars[name] end))
end

--- A task as { cmd, cwd, env } with variables expanded.
function M.resolve(project, name)
    local task = project.tasks[name]
    if not task then return nil end
    if type(task) == "string" then task = { cmd = task } end
    local env
    if type(task.env) == "table" then
        env = {}
        for k, v in pairs(task.env) do env[k] = M.expand(v, project.root) end
    end
    return {
        cmd = M.expand(task.cmd, project.root),
        cwd = task.cwd and M.expand(task.cwd, project.root) or project.root,
        env = env,
    }
end

--- Sorted task names, the usual ones first.
function M.task_names(project)
    local order = { build = 1, run = 2, test = 3 }
    local names = vim.tbl_keys(project.tasks)
    table.sort(names, function(a, b)
        local x, y = order[a] or 99, order[b] or 99
        if x ~= y then return x < y end
        return a < b
    end)
    return names
end

--- Run a task by name, or pick one when name is nil.
function M.run(name)
    local project = M.get()
    if vim.tbl_isempty(project.tasks) then
        return notify("No tasks for this project. Create a " .. M.filename .. " with :MeteorInit", vim.log.levels.WARN)
    end
    if not name or name == "" then
        local names = M.task_names(project)
        return vim.ui.select(names, {
            prompt = "Run task",
            format_item = function(n)
                local t = M.resolve(project, n)
                return string.format("%-10s %s", n, t and t.cmd or "")
            end,
        }, function(choice)
            if choice then M.run(choice) end
        end)
    end
    local task = M.resolve(project, name)
    if not task then
        return notify(string.format('No "%s" task in %s', name, project.file or "this project") .. ". Add it with :MeteorInit", vim.log.levels.WARN)
    end
    vim.cmd("silent! wall")
    require("core.meteor.terminal").task(name, task)
end

--- Run a task and wait for it (used for a debug config's preLaunchTask). Returns true on success.
function M.run_sync(name, project)
    project = project or M.get()
    local task = M.resolve(project, name)
    if not task then
        notify('preLaunchTask "' .. name .. '" not found', vim.log.levels.ERROR)
        return false
    end
    vim.cmd("silent! wall")
    notify("Running " .. name .. ": " .. task.cmd)
    local res = vim.system({ vim.o.shell, vim.o.shellcmdflag, task.cmd }, { cwd = task.cwd, env = task.env, text = true }):wait()
    if res.code ~= 0 then
        -- Show what went wrong in the task's terminal
        require("core.meteor.terminal").task(name, task)
        notify(name .. " failed (exit " .. res.code .. "), debugging cancelled", vim.log.levels.ERROR)
        return false
    end
    return true
end

--- Debug configurations of the project, with variables expanded (for nvim-dap's config provider).
function M.debug_configs(buf)
    local project = M.get(buf)
    local configs = {}
    for _, c in ipairs(project.debug) do
        local config = vim.deepcopy(c)
        config.request = config.request or "launch"
        config.name = config.name or (config.type .. " " .. config.request)
        for k, v in pairs(config) do config[k] = M.expand(v, project.root) end
        configs[#configs + 1] = config
    end
    return configs
end

--- Write a .meteor.json from a template (detected, or picked from the list) and open it.
function M.init(template_id)
    local root = M.root()
    local path = vim.fs.joinpath(root, M.filename)
    if vim.uv.fs_stat(path) then
        return vim.cmd.edit(vim.fn.fnameescape(path))
    end

    local function write(template)
        local built = template and template.build(root) or { tasks = { build = "", run = "", test = "" } }
        local data = { tasks = built.tasks }
        if built.debug and #built.debug > 0 then data.debug = built.debug end
        -- $schema first, for editor completion (vim.json.encode doesn't keep key order)
        local json = vim.json.encode(data, { indent = "  " })
        json = string.format('{\n  "$schema": "%s",\n', M.schema) .. json:sub(3)
        vim.fn.writefile(vim.split(json, "\n", { trimempty = true }), path)
        vim.cmd.edit(vim.fn.fnameescape(path))
        -- We wrote it ourselves, so trust it right away
        pcall(vim.secure.trust, { action = "allow", bufnr = 0 })
        notify("Created " .. path .. (template and (" from the " .. template.name .. " template") or ""))
    end

    local template = template_id and require("core.meteor.templates").get(template_id) or templates.detect(root)
    if template or template_id then return write(template) end

    local choices = vim.list_extend({}, templates.list)
    table.insert(choices, { id = "empty", name = "Empty" })
    vim.ui.select(choices, {
        prompt = "No project detected. Template for " .. M.filename,
        format_item = function(t) return t.name end,
    }, function(choice)
        if choice then write(choice.build and choice or nil) end
    end)
end

return M
