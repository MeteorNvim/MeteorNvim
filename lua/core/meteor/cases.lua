-- Input / output test cases (Space i, :MeteorCases): run the program with each case's input and compare what it
-- prints with the expected output. Handy for exercises and competitive programming.
--
--   tests/1.in  tests/1.out      (or cases/, or next to the file: main.1.in main.1.out, sample.in sample.ans...)
--
-- The program is the project's "exec" task after "build" (single C/C++/Rust/Go/Zig files have both), else "run".
local M = {}

local project = require("core.meteor.project")

local expected_ext = { ".out", ".ans", ".expected", ".ok" }

local function notify(msg, level)
    vim.notify(msg, level or vim.log.levels.INFO, { title = "MeteorNvim" })
end

local function read(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s
end

--- Folders to look for cases in, closest first.
local function folders(root)
    local file = vim.api.nvim_buf_get_name(0)
    local here = file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
    local list, seen = {}, {}
    for _, dir in ipairs({ here .. "/tests", here .. "/cases", here, root .. "/tests", root .. "/cases" }) do
        dir = vim.fs.normalize(dir)
        if not seen[dir] and vim.fn.isdirectory(dir) == 1 then
            seen[dir] = true
            list[#list + 1] = dir
        end
    end
    return list
end

local function natural_less(a, b)
    local function key(s) return (s:gsub("%d+", function(d) return string.format("%012d", tonumber(d)) end)) end
    return key(a) < key(b)
end

--- The cases of the first folder that has any: { name, input, expected? }
function M.find(root)
    for _, dir in ipairs(folders(root)) do
        local cases = {}
        for name, type in vim.fs.dir(dir) do
            if type == "file" and name:match("%.in$") then
                local base = name:sub(1, -4)
                local case = { name = base, input = vim.fs.joinpath(dir, name) }
                for _, ext in ipairs(expected_ext) do
                    local p = vim.fs.joinpath(dir, base .. ext)
                    if vim.uv.fs_stat(p) then case.expected = p break end
                end
                cases[#cases + 1] = case
            end
        end
        if #cases > 0 then
            table.sort(cases, function(a, b) return natural_less(a.name, b.name) end)
            return cases, dir
        end
    end
    return {}, nil
end

--- Compare ignoring trailing spaces, \r and trailing blank lines.
local function normalize(s)
    local lines = vim.split((s or ""):gsub("\r", ""), "\n", { plain = true })
    for i, l in ipairs(lines) do lines[i] = l:gsub("%s+$", "") end
    while #lines > 0 and lines[#lines] == "" do lines[#lines] = nil end
    return table.concat(lines, "\n")
end

local function shell(cmd)
    return { vim.o.shell, vim.o.shellcmdflag, cmd }
end

---------------------------------------------------------------------------
-- Results window
---------------------------------------------------------------------------

local ns = vim.api.nvim_create_namespace("meteor_cases")

local function show(state)
    local lines, marks, at = { "" }, {}, {} -- marks: { 0-based row, highlight }; at: row (1-based) -> case
    local passed = 0
    for i, case in ipairs(state.cases) do
        local r = state.results[i]
        local icon, hl, detail
        if not r then
            icon, hl, detail = "\u{f110}", "Comment", "running…"
        elseif r.status == "pass" then
            passed = passed + 1
            icon, hl, detail = "\u{f00c}", "DiagnosticOk", string.format("%d ms", r.ms)
        elseif r.status == "timeout" then
            icon, hl, detail = "\u{f017}", "DiagnosticWarn", string.format("time limit (%d s)", r.limit / 1000)
        elseif r.status == "crash" then
            icon, hl, detail = "\u{f071}", "DiagnosticError", string.format("exit code %d, %d ms", r.code, r.ms)
        elseif r.status == "nocheck" then
            icon, hl, detail = "\u{f128}", "DiagnosticInfo", string.format("%d ms, no expected output to compare", r.ms)
        else
            icon, hl, detail = "\u{f00d}", "DiagnosticError", string.format("wrong answer, %d ms", r.ms)
        end
        at[#lines + 1] = i
        marks[#marks + 1] = { #lines, hl }
        lines[#lines + 1] = string.format(" %s  %-14s %s", icon, case.name, detail)

        if r and r.status ~= "pass" then
            local body = {}
            if r.status == "wrong" then
                local diff = vim.text.diff(normalize(read(case.expected)) .. "\n", normalize(r.stdout) .. "\n",
                    { result_type = "unified", ctxlen = 2 })
                for _, l in ipairs(vim.split(diff, "\n", { trimempty = true })) do
                    if not l:match("^@@") then body[#body + 1] = l end
                end
            elseif r.status == "nocheck" then
                body = vim.split(normalize(r.stdout), "\n")
            end
            if r.stderr and vim.trim(r.stderr) ~= "" and r.status ~= "pass" then
                vim.list_extend(body, vim.tbl_map(function(l) return "! " .. l end, vim.split(vim.trim(r.stderr), "\n")))
            end
            for j = 1, math.min(#body, 30) do
                local l = body[j]
                local h = l:sub(1, 1) == "-" and "Removed" or l:sub(1, 1) == "+" and "Added" or l:sub(1, 1) == "!" and "DiagnosticWarn" or "Normal"
                at[#lines + 1] = i
                marks[#marks + 1] = { #lines, h }
                lines[#lines + 1] = "      " .. l
            end
            if #body > 30 then lines[#lines + 1] = string.format("      … %d more lines", #body - 30) end
        end
    end
    local done = 0
    for _ in pairs(state.results) do done = done + 1 end
    lines[#lines + 1] = ""
    lines[#lines + 1] = string.format(" %d/%d passed  ·  - expected  + got  ·  r: again  e: edit case  q: close", passed, #state.cases)
    marks[#marks + 1] = { #lines - 1, "Comment" }

    if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then
        state.buf = vim.api.nvim_create_buf(false, true)
        vim.bo[state.buf].bufhidden = "wipe"
        local opts = { buffer = state.buf, nowait = true, silent = true }
        vim.keymap.set("n", "q", "<cmd>close<CR>", opts)
        vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", opts)
        vim.keymap.set("n", "r", function() vim.cmd("close") M.run() end, opts)
        vim.keymap.set("n", "e", function()
            local i = state.at[vim.api.nvim_win_get_cursor(0)[1]]
            if not i then return end
            local case = state.cases[i]
            vim.cmd("close")
            vim.cmd.edit(vim.fn.fnameescape(case.input))
            if case.expected then vim.cmd("vsplit " .. vim.fn.fnameescape(case.expected)) end
        end, opts)
    end
    state.at = at
    vim.bo[state.buf].modifiable = true
    vim.api.nvim_buf_set_lines(state.buf, 0, -1, false, lines)
    vim.bo[state.buf].modifiable = false
    vim.api.nvim_buf_clear_namespace(state.buf, ns, 0, -1)
    for _, m in ipairs(marks) do
        if m[2] ~= "Normal" then
            vim.api.nvim_buf_set_extmark(state.buf, ns, m[1], 0, { end_col = #lines[m[1] + 1], hl_group = m[2] })
        end
    end

    local width = math.min(math.max(60, unpack(vim.tbl_map(function(l) return vim.fn.strdisplaywidth(l) + 2 end, lines))), vim.o.columns - 8)
    local height = math.min(#lines, vim.o.lines - 8)
    local cfg = {
        relative = "editor", style = "minimal", border = "rounded",
        width = width, height = height,
        row = math.floor((vim.o.lines - height) / 2) - 1, col = math.floor((vim.o.columns - width) / 2),
        title = string.format(" Cases: %s (%d/%d) ", vim.fn.fnamemodify(state.dir, ":~:."), done, #state.cases), title_pos = "center",
    }
    if state.win and vim.api.nvim_win_is_valid(state.win) then
        vim.api.nvim_win_set_config(state.win, cfg)
    else
        state.win = vim.api.nvim_open_win(state.buf, true, cfg)
        vim.wo[state.win].cursorline = true
    end
end

---------------------------------------------------------------------------
-- Running
---------------------------------------------------------------------------

local function run_cases(state, task)
    local limit = vim.g.meteor_case_timeout or 5000
    for i, case in ipairs(state.cases) do
        local start = vim.uv.hrtime()
        local ok, err = pcall(vim.system, shell(task.cmd), {
            cwd = task.cwd, env = task.env, text = true, stdin = read(case.input) or "", timeout = limit,
        }, function(res)
            local ms = math.floor((vim.uv.hrtime() - start) / 1e6)
            local r = { stdout = res.stdout, stderr = res.stderr, code = res.code, ms = ms, limit = limit }
            if res.code == 124 or res.signal == 15 or res.signal == 9 then
                r.status = "timeout"
            elseif res.code ~= 0 then
                r.status = "crash"
            elseif not case.expected then
                r.status = "nocheck"
            else
                r.status = normalize(read(case.expected)) == normalize(res.stdout) and "pass" or "wrong"
            end
            vim.schedule(function()
                state.results[i] = r
                show(state)
            end)
        end)
        if not ok then
            state.results[i] = { status = "crash", code = -1, ms = 0, stderr = tostring(err) }
        end
    end
    show(state)
end

--- Space i / :MeteorCases: build once, then run every case.
function M.run()
    local p = project.get()
    local cases, dir = M.find(p.root)
    if #cases == 0 then
        return notify("No test cases: add tests/1.in and tests/1.out (:MeteorCases new creates them)", vim.log.levels.WARN)
    end
    local task = project.resolve(p, p.tasks.exec and "exec" or "run")
    if not task then
        return notify("No run task for this file or project", vim.log.levels.WARN)
    end
    vim.cmd("silent! wall")
    local state = { cases = cases, results = {}, dir = dir }

    if p.tasks.exec and p.tasks.build then
        local build = project.resolve(p, "build")
        notify("Building: " .. build.cmd)
        vim.system(shell(build.cmd), { cwd = build.cwd, env = build.env, text = true }, function(res)
            vim.schedule(function()
                if res.code ~= 0 then
                    require("core.meteor.problems").report("build", (res.stdout or "") .. "\n" .. (res.stderr or ""), build.cwd)
                    return notify("Build failed, cases not run", vim.log.levels.ERROR)
                end
                require("core.meteor.problems").clear("build")
                run_cases(state, task)
            end)
        end)
    else
        run_cases(state, task)
    end
end

--- :MeteorCases new: create the next tests/N.in and N.out and open them side by side.
function M.new()
    local p = project.get()
    local _, dir = M.find(p.root)
    if not dir then
        local file = vim.api.nvim_buf_get_name(0)
        dir = vim.fs.joinpath(file ~= "" and vim.fs.dirname(file) or p.root, "tests")
    end
    vim.fn.mkdir(dir, "p")
    local n = 1
    while vim.uv.fs_stat(vim.fs.joinpath(dir, n .. ".in")) do n = n + 1 end
    vim.cmd.edit(vim.fn.fnameescape(vim.fs.joinpath(dir, n .. ".in")))
    vim.cmd("vsplit " .. vim.fn.fnameescape(vim.fs.joinpath(dir, n .. ".out")))
    vim.cmd("wincmd h")
    notify("Case " .. n .. ": input on the left, expected output on the right. Save both, then Space i")
end

return M
