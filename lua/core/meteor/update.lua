-- Checks for new MeteorNvim releases (git tags) and installs them.
--
-- The check runs in the background at most once a day and only talks to GitHub through `git ls-remote`.
-- Turn it off with `vim.g.meteor_update_check = false` in lua/userconfig/init.lua.
local M = {}

M.repo = "https://github.com/MeteorNvim/MeteorNvim"
local changelog_url = "https://raw.githubusercontent.com/MeteorNvim/MeteorNvim/main/CHANGELOG.md"
local state_file = vim.fs.joinpath(vim.fn.stdpath("state"), "meteor-update.json")
local DAY = 24 * 60 * 60

M.current = require("core.meteor.version")

--- "v2.1.0" / "2.1.0" -> { 2, 1, 0 }
local function parse(v)
    local a, b, c = tostring(v):match("^v?(%d+)%.(%d+)%.(%d+)$")
    if a then return { tonumber(a), tonumber(b), tonumber(c) } end
end

--- true when version a is newer than b
function M.newer(a, b)
    local x, y = parse(a), parse(b)
    if not x or not y then return false end
    for i = 1, 3 do
        if x[i] ~= y[i] then return x[i] > y[i] end
    end
    return false
end

local function read_state()
    local ok, data = pcall(function()
        return vim.json.decode(table.concat(vim.fn.readfile(state_file), "\n"))
    end)
    return ok and type(data) == "table" and data or {}
end

local function write_state(data)
    vim.fn.mkdir(vim.fs.dirname(state_file), "p")
    pcall(vim.fn.writefile, { vim.json.encode(data) }, state_file)
end

--- Fetch the newest release tag. on_done(version|nil, err|nil) runs on the main loop.
function M.latest(on_done)
    vim.system({ "git", "ls-remote", "--tags", "--refs", M.repo }, { text = true, timeout = 15000 }, function(res)
        vim.schedule(function()
            if res.code ~= 0 then
                return on_done(nil, vim.trim(res.stderr or "git ls-remote failed"))
            end
            local best
            for tag in (res.stdout or ""):gmatch("refs/tags/(v?%d+%.%d+%.%d+)%s") do
                if not best or M.newer(tag, best) then best = tag end
            end
            on_done(best and (best:gsub("^v", "")) or nil)
        end)
    end)
end

local function announce(latest)
    vim.notify(
        string.format("MeteorNvim %s is available (you have %s).\n:MeteorUpdate to install it, :MeteorChangelog to see what's new.", latest, M.current),
        vim.log.levels.INFO,
        { title = "MeteorNvim" }
    )
end

--- Background check, at most once a day. `force` checks now and also reports "up to date".
function M.check(force)
    local state = read_state()
    if not force then
        if (os.time() - (state.last_check or 0)) < DAY then
            -- Still remind about a release found earlier today
            if state.latest and M.newer(state.latest, M.current) then announce(state.latest) end
            return
        end
    end
    M.latest(function(latest, err)
        if not latest then
            if force then
                vim.notify("Couldn't check for updates: " .. (err or "no releases found"), vim.log.levels.WARN, { title = "MeteorNvim" })
            end
            return
        end
        write_state({ last_check = os.time(), latest = latest })
        if M.newer(latest, M.current) then
            announce(latest)
        elseif force then
            vim.notify("MeteorNvim " .. M.current .. " is up to date.", vim.log.levels.INFO, { title = "MeteorNvim" })
        end
    end)
end

--- Download the newest release and run *its* update.sh in a terminal, so the script is always current.
function M.update()
    if vim.fn.executable("git") == 0 then
        return vim.notify(":MeteorUpdate needs git", vim.log.levels.ERROR, { title = "MeteorNvim" })
    end
    M.latest(function(latest, err)
        if not latest then
            return vim.notify("Couldn't find the latest release: " .. (err or "?"), vim.log.levels.ERROR, { title = "MeteorNvim" })
        end
        if not M.newer(latest, M.current) then
            return vim.notify("MeteorNvim " .. M.current .. " is up to date.", vim.log.levels.INFO, { title = "MeteorNvim" })
        end
        local tmp = vim.fn.tempname()
        local config = vim.fn.stdpath("config")
        local script = table.concat({
            "set -e",
            string.format("git clone --quiet --depth 1 --branch v%s %s %s", latest, M.repo, vim.fn.shellescape(tmp)),
            string.format("sh %s/update.sh --from %s -y %s", vim.fn.shellescape(tmp), vim.fn.shellescape(tmp), vim.fn.shellescape(config)),
            string.format("rm -rf %s", vim.fn.shellescape(tmp)),
            "echo", "echo 'Restart Neovim to finish the update.'",
        }, " && ")
        require("core.meteor.terminal").float(script, { title = "Updating MeteorNvim to " .. latest })
    end)
end

--- Show CHANGELOG.md (the published one, or the installed copy when offline) in a floating window.
function M.changelog()
    local function show(lines)
        local buf = vim.api.nvim_create_buf(false, true)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
        vim.bo[buf].filetype = "markdown"
        vim.bo[buf].modifiable = false
        vim.bo[buf].bufhidden = "wipe"
        local width = math.min(100, math.floor(vim.o.columns * 0.8))
        local height = math.floor(vim.o.lines * 0.8)
        vim.api.nvim_open_win(buf, true, {
            relative = "editor", width = width, height = height,
            row = math.floor((vim.o.lines - height) / 2), col = math.floor((vim.o.columns - width) / 2),
            title = " MeteorNvim changelog ", title_pos = "center",
        })
        vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, silent = true })
        vim.keymap.set("n", "<Esc>", "<cmd>close<CR>", { buffer = buf, silent = true })
    end
    vim.system({ "curl", "-fsSL", "--max-time", "10", changelog_url }, { text = true }, function(res)
        vim.schedule(function()
            if res.code == 0 and res.stdout ~= "" then
                return show(vim.split(res.stdout, "\n"))
            end
            local path = vim.fs.joinpath(vim.fn.stdpath("config"), "CHANGELOG.md")
            if vim.uv.fs_stat(path) then return show(vim.fn.readfile(path)) end
            vim.notify("Couldn't load the changelog", vim.log.levels.WARN, { title = "MeteorNvim" })
        end)
    end)
end

return M
