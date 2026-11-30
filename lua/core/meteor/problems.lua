-- Problems: when a task fails, the errors in its output go to the quickfix list, like VS Code's problem matchers.
-- Space q shows the list, ]q / [q jump to the next / previous error.
local M = {}

-- Order matters: multi-line formats first, the catch-all file:line ones last.
M.errorformat = table.concat({
    -- rustc / cargo: "error[E0308]: msg" then " --> file:line:col"
    [[%Eerror[E%n]: %m]],
    [[%Eerror: %m]],
    [[%Wwarning: %m]],
    [[%C%*\s--> %f:%l:%c]],
    -- Rust panics
    [[%Ethread '%.%#' panicked at %f:%l:%c:]],
    -- Python tracebacks
    [[%A  File "%f"\, line %l\, in %o]],
    [[%A  File "%f"\, line %l]],
    -- TypeScript (tsc and its pretty output)
    [[%f(%l\,%c): %trror TS%n: %m]],
    [[%f(%l\,%c): %tarning TS%n: %m]],
    [[%f:%l:%c - %trror TS%n: %m]],
    [[%f:%l:%c - %tarning TS%n: %m]],
    -- gcc, clang, zig, go, javac, eslint unix, ruff, mypy...
    [[%f:%l:%c: %trror: %m]],
    [[%f:%l:%c: %tarning: %m]],
    [[%f:%l:%c: %tote: %m]],
    [[%f:%l:%c: fatal %trror: %m]],
    [[%f:%l: %trror: %m]],
    [[%f:%l: %tarning: %m]],
    [[%f:%l:%c: %m]],
    [[%f:%l: %m]],
    [[%-G%.%#]],
}, ",")

local ns_title = "MeteorNvim: "

--- Remove terminal escape sequences and carriage returns from raw terminal output.
local function clean(text)
    return (text:gsub("\27%[[%d;?]*[%a@]", ""):gsub("\27%][^\7\27]*[\7]", ""):gsub("\27%][^\27]*\27\\", "")
        :gsub("\27[%(%)][%w]", ""):gsub("\27[=>]", ""):gsub("\r", ""))
end

--- Parse output lines relative to cwd. Returns quickfix items for files that exist.
function M.parse(lines, cwd)
    local old = vim.fn.getcwd()
    local ok, res = pcall(function()
        vim.cmd("noautocmd call chdir(" .. vim.fn.string(cwd) .. ")")
        return vim.fn.getqflist({ lines = lines, efm = M.errorformat }).items
    end)
    vim.cmd("noautocmd call chdir(" .. vim.fn.string(old) .. ")")
    if not ok then return {} end

    -- Python tracebacks and Rust panics put the message on another line
    local message
    for i, line in ipairs(lines) do
        if line:find("panicked at", 1, true) and lines[i + 1] then message = lines[i + 1] end
        if line:match("^[%w_.]*%u[%w_.]*: .") or line:match("^[%w_.]*Error$") then message = line end
    end

    local items, seen, traceback = {}, {}, {}
    for _, item in ipairs(res) do
        if item.valid == 1 and item.bufnr > 0 then
            local name = vim.api.nvim_buf_get_name(item.bufnr)
            local key = string.format("%s:%d:%d:%s", name, item.lnum, item.col, item.text)
            if name ~= "" and vim.uv.fs_stat(name) and not name:find("/node_modules/", 1, true) and not seen[key] then
                seen[key] = true
                item.text = vim.trim(item.text)
                if item.text == "" then
                    item.text = message or ""
                    item.type = "E"
                    traceback[#traceback + 1] = item
                else
                    items[#items + 1] = item
                end
            end
        end
    end
    -- The innermost frame (the last one printed) first
    for i = #traceback, 1, -1 do items[#items + 1] = traceback[i] end
    -- Drop the buffers created for paths that don't exist
    for _, item in ipairs(res) do
        local b = item.bufnr
        if b > 0 and vim.api.nvim_buf_is_valid(b) and not vim.api.nvim_buf_is_loaded(b)
            and not vim.uv.fs_stat(vim.api.nvim_buf_get_name(b)) then
            pcall(vim.api.nvim_buf_delete, b, {})
        end
    end
    return items
end

--- Fill the quickfix list from a failed task's output and say how many problems it found.
--- @param name string task name
--- @param output string raw output
--- @param cwd string where the task ran
function M.report(name, output, cwd)
    local lines = vim.split(clean(output), "\n", { plain = true })
    local items = M.parse(lines, cwd)
    if #items == 0 then return 0 end
    vim.fn.setqflist({}, " ", { title = ns_title .. name, items = items })
    local errors = 0
    for _, i in ipairs(items) do
        if i.type == "" or i.type:lower() == "e" then errors = errors + 1 end
    end
    vim.notify(string.format("%s failed: %d problem%s (%d error%s)\nSpace q: list · ]q / [q: next / previous",
        name, #items, #items == 1 and "" or "s", errors, errors == 1 and "" or "s"),
        vim.log.levels.ERROR, { title = "MeteorNvim" })
    return #items
end

--- Empty the quickfix list if it holds this task's problems (the task now passes).
function M.clear(name)
    if vim.fn.getqflist({ title = 0 }).title == ns_title .. name then
        vim.fn.setqflist({}, " ", { title = ns_title .. name, items = {} })
        vim.cmd("silent! cclose")
    end
end

--- Space q: open or close the quickfix list.
function M.toggle()
    for _, win in ipairs(vim.fn.getwininfo()) do
        if win.quickfix == 1 and win.loclist == 0 then return vim.cmd("cclose") end
    end
    if #vim.fn.getqflist() == 0 then
        return vim.notify("No problems", vim.log.levels.INFO, { title = "MeteorNvim" })
    end
    vim.cmd("botright copen")
end

return M
