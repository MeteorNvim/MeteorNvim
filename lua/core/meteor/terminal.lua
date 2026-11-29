-- Terminals on top of toggleterm.nvim: the Ctrl+T float, lazygit, and one terminal per project task.
local M = {}

local function Terminal()
    return require("toggleterm.terminal").Terminal
end

local main, split, lazygit, last_task
local tasks = {}

--- The task terminal the cursor is in, if any
local function current_task()
    local buf = vim.api.nvim_get_current_buf()
    for _, t in pairs(tasks) do
        if t.bufnr == buf then return t end
    end
end

--- The Ctrl+T terminal: a float that keeps its shell when hidden. Inside a task's terminal, Ctrl+T hides that instead.
function M.toggle()
    local task = current_task()
    if task and task:is_open() then return task:close() end
    main = main or Terminal():new({ direction = "float", hidden = true })
    main:toggle()
end

--- A terminal in a split at the bottom (Space s T); like the float, it keeps its shell when hidden.
function M.toggle_split()
    split = split or Terminal():new({ direction = "horizontal", hidden = true })
    split:toggle(math.floor(vim.o.lines * 0.3))
end

--- Show or hide the last task's terminal, without running it again (Space o)
function M.toggle_last_task()
    if not last_task then
        return vim.notify("No task has run yet: F6, F7, F8 or Space p", vim.log.levels.INFO, { title = "MeteorNvim" })
    end
    last_task:toggle()
end

function M.lazygit()
    if vim.fn.executable("lazygit") == 0 then
        return vim.notify("lazygit isn't installed: https://github.com/jesseduffield/lazygit", vim.log.levels.WARN, { title = "MeteorNvim" })
    end
    lazygit = lazygit or Terminal():new({
        cmd = "lazygit",
        direction = "float",
        hidden = true,
        dir = "git_dir",
        float_opts = { width = math.floor(vim.o.columns * 0.9), height = math.floor(vim.o.lines * 0.9) },
    })
    lazygit:toggle()
end

--- Run a shell command in a float that stays open when it ends.
function M.float(cmd, opts)
    opts = opts or {}
    Terminal():new({
        cmd = cmd,
        direction = "float",
        close_on_exit = false,
        float_opts = { title_pos = "center" },
        display_name = opts.title,
    }):open()
end

local directions = { float = true, horizontal = true, vertical = true }

--- Run a project task, replacing the previous run of the same task.
--- Where it shows: the task's "terminal", else vim.g.meteor_task_terminal, else a float.
--- @param name string
--- @param task { cmd: string, cwd: string, env?: table<string,string>, terminal?: string }
function M.task(name, task)
    if tasks[name] then tasks[name]:shutdown() end
    local direction = task.terminal or vim.g.meteor_task_terminal or "float"
    if not directions[direction] then direction = "float" end
    tasks[name] = Terminal():new({
        cmd = task.cmd,
        dir = task.cwd,
        env = task.env,
        direction = direction,
        close_on_exit = false,
        hidden = true,
        display_name = string.format(" %s: %s ", name, task.cmd),
        float_opts = { title_pos = "center" },
        on_open = function() vim.cmd("stopinsert") end,
    })
    last_task = tasks[name]
    local size = direction == "horizontal" and math.floor(vim.o.lines * 0.3)
        or direction == "vertical" and math.floor(vim.o.columns * 0.4) or nil
    tasks[name]:open(size)
end

return M
