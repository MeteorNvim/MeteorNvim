-- Breakpoints survive restarts: they're saved when Neovim exits and put back when you open the file again.
-- Saved in stdpath("state")/meteor/breakpoints.json, by file path.
local M = {}

local path = vim.fs.joinpath(vim.fn.stdpath("state"), "meteor", "breakpoints.json")

local function read()
    local ok, data = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(path), "\n")) end)
    return ok and type(data) == "table" and data or {}
end

local saved -- file -> { { line, condition?, logMessage?, hitCondition? } }

local function get_saved()
    saved = saved or read()
    return saved
end

local function file_of(buf)
    local name = vim.api.nvim_buf_get_name(buf)
    return name ~= "" and vim.bo[buf].buftype == "" and vim.fs.normalize(name) or nil
end

--- Files that have saved breakpoints (to load the debugger only when one is opened)
function M.has(buf)
    local file = file_of(buf)
    return file ~= nil and get_saved()[file] ~= nil
end

--- Put the saved breakpoints back in buf.
function M.restore(buf)
    local file = file_of(buf)
    local list = file and get_saved()[file]
    if not list then return end
    local bps = require("dap.breakpoints")
    local lines = vim.api.nvim_buf_line_count(buf)
    for _, bp in ipairs(list) do
        if bp.line <= lines then
            bps.set({ condition = bp.condition, log_message = bp.logMessage, hit_condition = bp.hitCondition }, buf, bp.line)
        end
    end
end

--- Save the breakpoints of the loaded files (files that aren't loaded keep what was saved).
function M.save()
    if not package.loaded["dap"] then return end
    local data = get_saved()
    local current = require("dap.breakpoints").get()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local file = vim.api.nvim_buf_is_loaded(buf) and file_of(buf)
        if file then
            local list = {}
            for _, bp in ipairs(current[buf] or {}) do
                list[#list + 1] = { line = bp.line, condition = bp.condition, logMessage = bp.logMessage, hitCondition = bp.hitCondition }
            end
            data[file] = #list > 0 and list or nil
        end
    end
    vim.fn.mkdir(vim.fs.dirname(path), "p")
    vim.fn.writefile({ vim.json.encode(data) }, path)
end

--- Called from init.lua: restore on open, save on exit.
function M.setup()
    if vim.g.meteor_save_breakpoints == false then return end
    local group = vim.api.nvim_create_augroup("MeteorBreakpoints", { clear = true })
    vim.api.nvim_create_autocmd("BufReadPost", {
        group = group,
        callback = function(ev)
            if not M.has(ev.buf) then return end
            -- Loads nvim-dap (and its config, which restores every open buffer) the first time
            if package.loaded["dap"] then M.restore(ev.buf) else vim.schedule(function() require("dap") end) end
        end,
    })
    vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = M.save })
end

return M
