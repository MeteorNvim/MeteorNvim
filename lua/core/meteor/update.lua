-- Checks for new MeteorNvim releases (git tags) and installs them.
--
-- The check runs in the background at most once an hour and only talks to GitHub through `git ls-remote`.
-- Turn it off with `vim.g.meteor_update_check = false` in lua/userconfig/init.lua.
local M = {}

M.repo = "https://github.com/MeteorNvim/MeteorNvim"
local changelog_url = "https://raw.githubusercontent.com/MeteorNvim/MeteorNvim/main/CHANGELOG.md"
local state_file = vim.fs.joinpath(vim.fn.stdpath("state"), "meteor-update.json")
local INTERVAL = 60 * 60 -- an hour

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

--- The newer release found by the last check, if any (for the start screen).
function M.available()
    local latest = read_state().latest
    return latest and M.newer(latest, M.current) and latest or nil
end

--- Redraw the start screen if it's showing, so its "Update" entry appears.
local function refresh_dashboard()
    if _G.Snacks and Snacks.dashboard and vim.bo.filetype == "snacks_dashboard" then
        pcall(Snacks.dashboard.update)
    end
end

local function announce(latest)
    refresh_dashboard()
    vim.notify(
        string.format("MeteorNvim %s is available (you have %s).\n:MeteorUpdate to install it, :MeteorChangelog to see what's new.", latest, M.current),
        vim.log.levels.INFO,
        { title = "MeteorNvim" }
    )
end

--- Background check, at most once an hour. `force` checks now and also reports "up to date".
function M.check(force)
    local state = read_state()
    if not force then
        if (os.time() - (state.last_check or 0)) < INTERVAL then
            -- Still remind about a release found by an earlier check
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

--- Quote for sh (the scripts below run with sh -c; shellescape() follows 'shell', which may be fish)
local function sh(s)
    if vim.fn.executable("sh") == 0 then return vim.fn.shellescape(s) end
    return "'" .. tostring(s):gsub("'", "'\\''") .. "'"
end

--- How this install can be updated:
---   "git"    the config is a clone of MeteorNvim: fast-forward it to the release tag, so the clone stays clean
---   "script" download the release and run its update.sh (copies the core files, keeps lua/userconfig/)
---   "lua"    the same as "script", done from Lua, where there's no sh (Windows)
function M.method(config)
    config = config or vim.fn.stdpath("config")
    local git = vim.system({ "git", "-C", config, "remote", "get-url", "origin" }, { text = true }):wait()
    local toplevel = vim.system({ "git", "-C", config, "rev-parse", "--show-toplevel" }, { text = true }):wait()
    if git.code == 0 and git.stdout:lower():find("meteornvim/meteornvim", 1, true) and toplevel.code == 0
        and vim.fs.normalize(vim.uv.fs_realpath(vim.trim(toplevel.stdout)) or "") == vim.fs.normalize(vim.uv.fs_realpath(config) or config) then
        return "git"
    end
    return vim.fn.executable("sh") == 1 and "script" or "lua"
end

--- Copy a folder's contents into another (for the "lua" method).
local function copy_tree(from, to)
    vim.fn.mkdir(to, "p")
    for name, type in vim.fs.dir(from) do
        local a, b = vim.fs.joinpath(from, name), vim.fs.joinpath(to, name)
        if type == "directory" then copy_tree(a, b) else assert(vim.uv.fs_copyfile(a, b)) end
    end
end

--- Install the release cloned in src into config without a shell (what update.sh does).
local function install_lua(src, config)
    local backup = vim.fs.joinpath(config, ".meteor-backup", os.date("%Y%m%d-%H%M%S"))
    vim.fn.mkdir(vim.fs.joinpath(backup, "lua"), "p")
    for _, f in ipairs({ "init.lua", "update.sh", "CHANGELOG.md" }) do
        local p = vim.fs.joinpath(config, f)
        if vim.uv.fs_stat(p) then vim.uv.fs_copyfile(p, vim.fs.joinpath(backup, f)) end
    end
    for _, d in ipairs({ "core", "plugins", "meteor" }) do
        local p = vim.fs.joinpath(config, "lua", d)
        if vim.uv.fs_stat(p) then copy_tree(p, vim.fs.joinpath(backup, "lua", d)) end
    end
    for _, f in ipairs({ "init.lua", "CHANGELOG.md", "update.sh" }) do
        local p = vim.fs.joinpath(src, f)
        if vim.uv.fs_stat(p) then assert(vim.uv.fs_copyfile(p, vim.fs.joinpath(config, f))) end
    end
    for _, d in ipairs({ "core", "plugins", "meteor" }) do
        vim.fn.delete(vim.fs.joinpath(config, "lua", d), "rf")
        local p = vim.fs.joinpath(src, "lua", d)
        if vim.uv.fs_stat(p) then copy_tree(p, vim.fs.joinpath(config, "lua", d)) end
    end
    if not vim.uv.fs_stat(vim.fs.joinpath(config, "settings.json")) then
        vim.uv.fs_copyfile(vim.fs.joinpath(src, "settings.json"), vim.fs.joinpath(config, "settings.json"))
    end
    return backup
end
M.install_files = install_lua

--- :MeteorUpdate (and "u" on the start screen): install the newest release into this config, wherever it is.
function M.update()
    if vim.fn.executable("git") == 0 then
        return vim.notify(":MeteorUpdate needs git", vim.log.levels.ERROR, { title = "MeteorNvim" })
    end
    local config = vim.fn.stdpath("config")
    if vim.fn.filewritable(config) ~= 2 then
        return vim.notify("Can't write to " .. config .. ": update it the way you installed it", vim.log.levels.ERROR, { title = "MeteorNvim" })
    end
    M.latest(function(latest, err)
        if not latest then
            return vim.notify("Couldn't find the latest release: " .. (err or "?"), vim.log.levels.ERROR, { title = "MeteorNvim" })
        end
        if not M.newer(latest, M.current) then
            return vim.notify("MeteorNvim " .. M.current .. " is up to date.", vim.log.levels.INFO, { title = "MeteorNvim" })
        end
        local title = "Updating MeteorNvim to " .. latest
        local method = M.method(config)
        -- The child Neovim that syncs plugins must open this same config
        local sync = string.format("nvim --headless %s +qa", sh("+Lazy! sync"))
        local done = { "echo", "echo " .. sh("Restart Neovim to finish the update.") }
        -- Toggleterm runs commands with 'shell' (zsh, fish...), which would parse the script its own way:
        -- write it to a file and run it with sh, so that shell only sees "sh <file>"
        local function run(script)
            if vim.fn.executable("sh") == 1 then
                local file = vim.fn.tempname() .. ".sh"
                vim.fn.writefile({ "rm -f " .. sh(file), script }, file)
                script = "sh " .. vim.fn.shellescape(file)
            end
            return require("core.meteor.terminal").float(script, { title = title })
        end

        if method == "git" then
            local script = table.concat(vim.list_extend({
                "cd " .. sh(config),
                "git fetch --quiet --tags origin",
                -- Local changes that already match the release (files copied in by hand) would stop the merge,
                -- which brings back that same content: drop them
                "git diff --name-only HEAD | while IFS= read -r f; do if git diff --quiet v" .. latest
                    .. " -- \"$f\"; then git checkout --quiet HEAD -- \"$f\"; fi; done",
                -- Fast-forward to the release, not to whatever main has since
                "git merge --ff-only --quiet v" .. latest,
                sync,
            }, done), " && ")
            script = script .. " || { echo; echo " .. sh("Couldn't fast-forward to the release (local commits or changes in MeteorNvim files?). Commit or stash them and run :MeteorUpdate again.") .. "; }"
            return run(script)
        end

        local tmp = vim.fn.tempname()
        if method == "script" then
            local script = table.concat(vim.list_extend({
                "set -e",
                string.format("git -c advice.detachedHead=false clone --quiet --depth 1 --branch v%s %s %s", latest, M.repo, sh(tmp)),
                string.format("sh %s/update.sh --from %s -y %s", sh(tmp), sh(tmp), sh(config)),
                "rm -rf " .. sh(tmp),
            }, done), " && ")
            return run(script)
        end

        -- No sh: clone, copy from Lua, then sync plugins here
        vim.notify(title .. "…", vim.log.levels.INFO, { title = "MeteorNvim" })
        vim.system({ "git", "-c", "advice.detachedHead=false", "clone", "--quiet", "--depth", "1", "--branch", "v" .. latest, M.repo, tmp }, { text = true }, function(res)
            vim.schedule(function()
                if res.code ~= 0 then
                    return vim.notify("Download failed: " .. (res.stderr or ""), vim.log.levels.ERROR, { title = "MeteorNvim" })
                end
                local ok, backup = pcall(install_lua, tmp, config)
                vim.fn.delete(tmp, "rf")
                if not ok then
                    return vim.notify("Update failed: " .. tostring(backup), vim.log.levels.ERROR, { title = "MeteorNvim" })
                end
                vim.notify("Installed MeteorNvim " .. latest .. " (backup in " .. backup .. "). Syncing plugins; restart Neovim when it's done.", vim.log.levels.INFO, { title = "MeteorNvim" })
                require("lazy").sync({ wait = false })
            end)
        end)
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
