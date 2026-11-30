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
--- @field single? { name: string } set when the tasks are the current file's (see single.lua)
--- @field tasks table<string, string|{cmd:string, cwd?:string, env?:table<string,string>, terminal?:"float"|"horizontal"|"vertical"}>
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
    if template then
        local built = template.build(root)
        return { root = root, template = template, tasks = built.tasks or {}, debug = built.debug or {} }
    end
    -- Not a project MeteorNvim knows: run the current file on its own
    local single = require("core.meteor.single").get(buf)
    if single then
        return { root = root, single = single, tasks = single.tasks, debug = single.debug }
    end
    return { root = root, tasks = {}, debug = {} }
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
        terminal = task.terminal,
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
        return notify("No tasks for this project or file type. Create a " .. M.filename .. " with :MeteorInit", vim.log.levels.WARN)
    end
    if not name or name == "" then
        return require("core.meteor.picker").pick(M.task_names(project), {
            title = "Run task" .. (project.file and "" or (project.template and ("  (" .. project.template.name .. ")"))
                or (project.single and ("  (" .. project.single.name .. ")")) or ""),
            format = function(n)
                local t = M.resolve(project, n)
                return string.format("%-12s %s", n, t and t.cmd or "")
            end,
        }, function(choice) M.run(choice) end)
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
    local problems = require("core.meteor.problems")
    if res.code ~= 0 then
        -- Show what went wrong in the task's terminal (which also fills the problems list)
        require("core.meteor.terminal").task(name, task)
        notify(name .. " failed (exit " .. res.code .. "), debugging cancelled", vim.log.levels.ERROR)
        return false
    end
    problems.clear(name)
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

--- Write root/.meteor.json from a template (nil = empty tasks), trust it and open it.
function M.write(root, template)
    local path = vim.fs.joinpath(root, M.filename)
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
    return path
end

--- The templates for a picker, the one detected in root first.
function M.template_choices(root)
    local detected = templates.detect(root)
    local choices = {}
    if detected then choices[1] = { template = detected, detected = true } end
    for _, t in ipairs(templates.list) do
        if t ~= detected then choices[#choices + 1] = { template = t } end
    end
    choices[#choices + 1] = { template = nil, name = "Empty" }
    return choices
end

--- Preview of the tasks a template gives a project in root.
function M.template_preview(root, template)
    if not template then
        return { "# Empty", "", "A .meteor.json with empty build, run and test tasks to fill in." }
    end
    local built = template.build(root)
    local lines = { "# " .. template.name, "", "Detected by: " .. table.concat(template.markers, ", "), "", "## Tasks", "" }
    for _, name in ipairs(M.task_names({ tasks = built.tasks })) do
        lines[#lines + 1] = string.format("- **%s**: `%s`", name, built.tasks[name])
    end
    if built.debug and #built.debug > 0 then
        vim.list_extend(lines, { "", "## Debug", "" })
        for _, d in ipairs(built.debug) do
            lines[#lines + 1] = string.format("- %s (`%s`)", d.name, d.type)
        end
    end
    return lines
end

--- :MeteorInit: pick a template (the detected one first) and write the project's .meteor.json.
function M.init(template_id)
    local root = M.root()
    local path = vim.fs.joinpath(root, M.filename)
    if vim.uv.fs_stat(path) then
        return vim.cmd.edit(vim.fn.fnameescape(path))
    end
    if template_id then
        local template = templates.get(template_id)
        M.write(root, template)
        return notify("Created " .. path .. (template and (" from the " .. template.name .. " template") or ""))
    end
    require("core.meteor.picker").pick(M.template_choices(root), {
        title = ".meteor.json for " .. vim.fn.fnamemodify(root, ":~"),
        format = function(c)
            return (c.template and c.template.name or c.name) .. (c.detected and "  (detected)" or "")
        end,
        preview = function(c) return M.template_preview(root, c.template) end,
    }, function(c)
        M.write(root, c.template)
        notify("Created " .. path .. (c.template and (" from the " .. c.template.name .. " template") or ""))
    end)
end

return M
