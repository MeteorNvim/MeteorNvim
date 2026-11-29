-- Project templates: how to recognise a project and its default tasks and debug configs.
-- Used when a project has no .meteor.json, and by :MeteorInit to write one.
local M = {}

local function exists(root, name)
    return vim.uv.fs_stat(vim.fs.joinpath(root, name)) ~= nil
end

local function read(root, name)
    local ok, lines = pcall(vim.fn.readfile, vim.fs.joinpath(root, name))
    return ok and table.concat(lines, "\n") or ""
end

--- @class meteor.Template
--- @field id string
--- @field name string
--- @field markers string[]
--- @field build fun(root: string): { tasks: table<string, string>, debug?: table[] }

--- @type meteor.Template[]
M.list = {
    {
        id = "rust",
        name = "Rust (Cargo)",
        markers = { "Cargo.toml" },
        build = function(root)
            local bin = read(root, "Cargo.toml"):match('%[package%][^%[]-name%s*=%s*"([^"]+)"') or "app"
            return {
                tasks = { build = "cargo build", run = "cargo run", test = "cargo test", check = "cargo clippy" },
                debug = { {
                    name = "Debug " .. bin, type = "codelldb", request = "launch",
                    program = "${workspaceFolder}/target/debug/" .. bin, cwd = "${workspaceFolder}",
                    preLaunchTask = "build",
                } },
            }
        end,
    },
    {
        id = "node",
        name = "JavaScript / TypeScript (package.json)",
        markers = { "package.json" },
        build = function(root)
            local pm = exists(root, "pnpm-lock.yaml") and "pnpm"
                or exists(root, "yarn.lock") and "yarn"
                or (exists(root, "bun.lock") or exists(root, "bun.lockb")) and "bun"
                or "npm"
            local ok, pkg = pcall(vim.json.decode, read(root, "package.json"))
            local tasks = {}
            for script in pairs(ok and type(pkg) == "table" and type(pkg.scripts) == "table" and pkg.scripts or {}) do
                tasks[script] = pm .. " run " .. script
            end
            -- "run" is what F6 starts: the dev server when there is one
            tasks.run = tasks.run or tasks.dev or tasks.start or (pm .. " start")
            tasks.install = pm .. " install"
            return {
                tasks = tasks,
                debug = { {
                    name = "Debug current file", type = "pwa-node", request = "launch",
                    program = "${file}", cwd = "${workspaceFolder}",
                } },
            }
        end,
    },
    {
        id = "python",
        name = "Python",
        markers = { "pyproject.toml", "requirements.txt", "setup.py" },
        build = function(root)
            local runner = exists(root, "uv.lock") and "uv run " or ""
            local main = exists(root, "main.py") and "main.py" or "${file}"
            return {
                tasks = { run = runner .. "python " .. main, test = runner .. "pytest" },
                debug = { {
                    name = "Debug " .. (main == "${file}" and "current file" or main), type = "python", request = "launch",
                    program = main == "${file}" and "${file}" or "${workspaceFolder}/" .. main, cwd = "${workspaceFolder}",
                } },
            }
        end,
    },
    {
        id = "go",
        name = "Go",
        markers = { "go.mod" },
        build = function()
            return {
                tasks = { build = "go build ./...", run = "go run .", test = "go test ./..." },
                debug = { { name = "Debug package", type = "delve", request = "launch", program = "${workspaceFolder}" } },
            }
        end,
    },
    {
        id = "zig",
        name = "Zig",
        markers = { "build.zig" },
        build = function()
            return {
                tasks = { build = "zig build", run = "zig build run", test = "zig build test" },
                debug = { {
                    name = "Debug", type = "codelldb", request = "launch",
                    program = "${workspaceFolder}/zig-out/bin/app", cwd = "${workspaceFolder}", preLaunchTask = "build",
                } },
            }
        end,
    },
    {
        id = "cmake",
        name = "C / C++ (CMake)",
        markers = { "CMakeLists.txt" },
        build = function(root)
            local target = read(root, "CMakeLists.txt"):match("add_executable%s*%(%s*([%w_%-]+)") or "app"
            return {
                tasks = {
                    configure = "cmake -B build -DCMAKE_BUILD_TYPE=Debug -DCMAKE_EXPORT_COMPILE_COMMANDS=ON",
                    build = "cmake --build build",
                    run = "cmake --build build && ./build/" .. target,
                    test = "ctest --test-dir build --output-on-failure",
                },
                debug = { {
                    name = "Debug " .. target, type = "codelldb", request = "launch",
                    program = "${workspaceFolder}/build/" .. target, cwd = "${workspaceFolder}", preLaunchTask = "build",
                } },
            }
        end,
    },
    {
        id = "make",
        name = "Make",
        markers = { "Makefile", "makefile" },
        build = function()
            return { tasks = { build = "make", run = "make run", test = "make test", clean = "make clean" } }
        end,
    },
    {
        id = "maven",
        name = "Java (Maven)",
        markers = { "pom.xml" },
        build = function(root)
            local mvn = exists(root, "mvnw") and "./mvnw" or "mvn"
            return { tasks = { build = mvn .. " package", run = mvn .. " exec:java", test = mvn .. " test" } }
        end,
    },
    {
        id = "gradle",
        name = "Java / Kotlin (Gradle)",
        markers = { "build.gradle", "build.gradle.kts" },
        build = function(root)
            local gradle = exists(root, "gradlew") and "./gradlew" or "gradle"
            return { tasks = { build = gradle .. " build", run = gradle .. " run", test = gradle .. " test" } }
        end,
    },
}

--- The first template whose marker file is in root.
function M.detect(root)
    for _, t in ipairs(M.list) do
        for _, marker in ipairs(t.markers) do
            if exists(root, marker) then return t end
        end
    end
end

function M.get(id)
    for _, t in ipairs(M.list) do
        if t.id == id then return t end
    end
end

return M
