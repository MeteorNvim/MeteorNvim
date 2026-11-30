-- :checkhealth meteor (through lua/meteor/health.lua)
local M = {}

local h = vim.health

local function version_of(cmd, pattern)
    local ok, res = pcall(function() return vim.system(cmd, { text = true }):wait(3000) end)
    if not ok or res.code ~= 0 then return nil end
    return (res.stdout .. (res.stderr or "")):match(pattern or "(%d+%.%d+%.?%d*)")
end

local function at_least(v, min)
    local a = vim.tbl_map(tonumber, vim.split(v, ".", { plain = true }))
    local b = vim.tbl_map(tonumber, vim.split(min, ".", { plain = true }))
    for i = 1, #b do
        if (a[i] or 0) ~= b[i] then return (a[i] or 0) > b[i] end
    end
    return true
end

local function need(bin, why, advice)
    if vim.fn.executable(bin) == 1 then
        h.ok(string.format("`%s` found (%s)", bin, why))
    else
        h.error(string.format("`%s` not found: %s", bin, why), advice)
    end
end

local function want(bin, why, advice)
    if vim.fn.executable(bin) == 1 then
        h.ok(string.format("`%s` found (%s)", bin, why))
    else
        h.warn(string.format("`%s` not found: %s", bin, why), advice)
    end
end

function M.check()
    h.start("MeteorNvim " .. require("core.meteor.version"))

    if vim.fn.has("nvim-0.12") == 1 then
        h.ok("Neovim " .. tostring(vim.version()))
    else
        h.error("Neovim " .. tostring(vim.version()) .. " is too old", "MeteorNvim needs Neovim 0.12 or later")
    end

    need("git", "plugins and updates", "Install git from your package manager")
    need("curl", "Mason downloads", "Install curl")
    need("tar", "Mason downloads", "Install tar")
    if vim.fn.executable("cc") == 1 or vim.fn.executable("gcc") == 1 or vim.fn.executable("clang") == 1 then
        h.ok("C compiler found (treesitter parsers)")
    else
        h.error("No C compiler (cc, gcc or clang): treesitter can't build parsers", "Install gcc or clang")
    end

    local ts = version_of({ "tree-sitter", "--version" })
    if not ts then
        h.error("`tree-sitter` (tree-sitter-cli) not found: no syntax parsers can be installed",
            { "Install tree-sitter-cli 0.26.1+ from your package manager, not npm", "Arch: sudo pacman -S tree-sitter-cli · macOS: brew install tree-sitter-cli" })
    elseif at_least(ts, "0.26.1") then
        h.ok("tree-sitter-cli " .. ts)
    else
        h.error("tree-sitter-cli " .. ts .. " is too old", "nvim-treesitter needs 0.26.1 or later")
    end

    need("rg", "Telescope live grep and TODO search", "Install ripgrep")
    want("node", "JavaScript-based language servers from Mason", "Install Node.js and npm")
    want("npm", "JavaScript-based language servers from Mason", "Install npm")

    h.start("Clipboard")
    if vim.fn.has("clipboard") == 1 then
        local tool = vim.fn["provider#clipboard#Executable"]()
        h.ok("System clipboard via " .. (tool ~= "" and tool or "the terminal (OSC 52)"))
    else
        h.warn("No clipboard tool: copy and paste stay inside Neovim", { "Wayland: install wl-clipboard", "X11: install xclip or xsel" })
    end

    h.start("Font")
    h.info("Icons need a Nerd Font in your terminal (https://www.nerdfonts.com). If you see boxes or question marks instead of icons, switch your terminal font to one.")

    h.start("Optional tools")
    want("lazygit", "Space g opens it in a float", "https://github.com/jesseduffield/lazygit")
    if vim.fn.executable("cargo") == 1 then
        want("cargo-nextest", "running Rust tests with Space T", "cargo install cargo-nextest --locked")
    end
    if vim.fn.executable("go") == 1 then
        want("gotestsum", "better Go test output with Space T (optional)", "go install gotest.tools/gotestsum@latest")
    end

    h.start("Tools outside Mason")
    if vim.g.meteor_system_tools == false then
        h.info("Detection turned off (vim.g.meteor_system_tools = false): only the paths you set with :MeteorTool are used")
    end
    do
        local system = require("core.meteor.system")
        local any = false
        for bin, path in pairs(system.settings()) do
            local found, source = system.find(bin)
            if source == "missing" then
                h.error(string.format("`%s` is set to %s, which isn't an executable", bin, path), "Fix it with :MeteorTool " .. bin .. " <path>, or forget it with :MeteorTool " .. bin .. " -")
            elseif found then
                h.ok(string.format("`%s` set to %s", bin, found)); any = true
            end
        end
        for name, path in pairs(system.lsp_found) do
            h.ok(string.format("Language server `%s`: %s", name, path)); any = true
        end
        if package.loaded["dap"] then
            for name, what in pairs(system.dap_found) do
                h.ok(string.format("Debug adapter `%s`: %s", name, what)); any = true
            end
        else
            h.info("Debug adapters are detected when the debugger first loads (F5)")
        end
        if not any then
            h.info("None in use. Language servers and debuggers in your PATH are used when Mason doesn't have them; :MeteorTool <name> <path> points to one elsewhere")
        end
    end

    h.start("Project")
    -- The health report is its own buffer: look at the file you came from
    local alt = vim.fn.bufnr("#")
    local project = require("core.meteor.project").get(vim.bo.buftype ~= "" and alt > 0 and alt or nil)
    h.info("Root: " .. project.root)
    if project.file then
        h.ok(project.file .. " with " .. #vim.tbl_keys(project.tasks) .. " tasks and " .. #project.debug .. " debug configs")
    elseif project.template then
        h.ok("Detected a " .. project.template.name .. " project (no .meteor.json, using the template's tasks; :MeteorInit writes one)")
    elseif project.single then
        h.ok("No project detected: F6 runs the current file (" .. project.single.name .. "). :MeteorInit creates a .meteor.json")
    else
        h.info("No project detected here. :MeteorInit creates a .meteor.json")
    end

    h.start("Updates")
    if vim.g.meteor_update_check == false then
        h.info("Update check turned off (vim.g.meteor_update_check = false)")
    else
        local latest, err
        local done = false
        require("core.meteor.update").latest(function(v, e) latest, err, done = v, e, true end)
        vim.wait(8000, function() return done end)
        local current = require("core.meteor.version")
        if err or not done then
            h.warn("Couldn't reach GitHub to check for updates: " .. (err or "timed out"))
        elseif not latest then
            h.info("No releases published yet")
        elseif require("core.meteor.update").newer(latest, current) then
            h.warn("MeteorNvim " .. latest .. " is available (you have " .. current .. ")", "Run :MeteorUpdate")
        else
            h.ok("Up to date")
        end
    end
end

return M
