-- Terminals on top of toggleterm.nvim: the Ctrl+T float, lazygit, and one terminal per project task.
local M = {}

local function Terminal()
    return require("toggleterm.terminal").Terminal
end

local main, lazygit, last_task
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

--- A terminal in the current window (Space s T), and back to the file you were on with the same key.
--- One shell, reused from any window while it's running.
local here_buf

local function here_alive()
    if not (here_buf and vim.api.nvim_buf_is_valid(here_buf)) then return false end
    local job = vim.b[here_buf].terminal_job_id
    return job ~= nil and vim.fn.jobwait({ job }, 0)[1] == -1
end

function M.toggle_here()
    local win = vim.api.nvim_get_current_win()
    local cur = vim.api.nvim_get_current_buf()

    if cur == here_buf then
        local back = vim.w[win].meteor_term_back
        if back and vim.api.nvim_buf_is_valid(back) and back ~= here_buf then
            vim.api.nvim_win_set_buf(win, back)
        else
            vim.cmd("silent! bprevious")
        end
        return
    end

    vim.w[win].meteor_term_back = cur
    if here_alive() then
        vim.api.nvim_win_set_buf(win, here_buf)
    else
        vim.cmd("terminal")
        here_buf = vim.api.nvim_get_current_buf()
        vim.bo[here_buf].bufhidden = "hide"
    end
    vim.cmd("startinsert")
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
    local output = {}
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
        on_stdout = function(_, _, data)
            if #output < 20000 then output[#output + 1] = table.concat(data, "\n") end
        end,
        on_exit = function(term, _, code)
            vim.schedule(function()
                if tasks[name] ~= term then return end -- replaced by a new run
                local problems = require("core.meteor.problems")
                if code == 0 then problems.clear(name) else problems.report(name, table.concat(output), task.cwd) end
            end)
        end,
    })
    last_task = tasks[name]
    local size = direction == "horizontal" and math.floor(vim.o.lines * 0.3)
        or direction == "vertical" and math.floor(vim.o.columns * 0.4) or nil
    tasks[name]:open(size)
end

return M
