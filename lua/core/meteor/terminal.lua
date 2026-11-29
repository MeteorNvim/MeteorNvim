-- Terminals on top of toggleterm.nvim: the Ctrl+T float, lazygit, and one terminal per project task.
local M = {}

local function Terminal()
    return require("toggleterm.terminal").Terminal
end

local main, lazygit
local tasks = {}

--- The Ctrl+T terminal: a float that keeps its shell when hidden.
function M.toggle()
    main = main or Terminal():new({ direction = "float", hidden = true })
    main:toggle()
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

--- Run a project task in a bottom split, replacing the previous run of the same task.
--- @param name string
--- @param task { cmd: string, cwd: string, env?: table<string,string> }
function M.task(name, task)
    if tasks[name] then tasks[name]:shutdown() end
    tasks[name] = Terminal():new({
        cmd = task.cmd,
        dir = task.cwd,
        env = task.env,
        direction = "horizontal",
        close_on_exit = false,
        display_name = name,
        on_open = function() vim.cmd("stopinsert") end,
    })
    tasks[name]:open(math.floor(vim.o.lines * 0.3))
end

return M
