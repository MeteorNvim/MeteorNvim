-- :MeteorSetupProject: create a new project (files, git, .meteor.json) and open it.
local M = {}

local function notify(msg, level)
    vim.notify(msg, level or vim.log.levels.INFO, { title = "MeteorNvim" })
end

--- Write files relative to dir. Content is a string or a list of lines.
local function write_files(dir, files)
    for rel, content in pairs(files) do
        local path = vim.fs.joinpath(dir, rel)
        vim.fn.mkdir(vim.fs.dirname(path), "p")
        vim.fn.writefile(type(content) == "table" and content or vim.split(content, "\n"), path)
    end
end

--- Run a command in dir, synchronously. Returns true on success.
local function run(cmd, dir)
    local res = vim.system(cmd, { cwd = dir, text = true }):wait(120000)
    if res.code ~= 0 then
        notify(table.concat(cmd, " ") .. " failed:\n" .. vim.trim((res.stderr or "") .. (res.stdout or "")), vim.log.levels.ERROR)
        return false
    end
    return true
end

--- @class meteor.Kind
--- @field id string
--- @field name string
--- @field needs? string executable the project needs
--- @field main string file opened after creating it
--- @field files string[] what gets created, for the preview
--- @field create fun(dir: string, name: string): boolean

--- @type meteor.Kind[]
M.kinds = {
    {
        id = "rust", name = "Rust", needs = "cargo", main = "src/main.rs",
        files = { "Cargo.toml", "src/main.rs", ".gitignore" },
        create = function(dir, name)
            return run({ "cargo", "init", "--name", (name:gsub("[^%w_]", "_")) }, dir)
        end,
    },
    {
        id = "node", name = "JavaScript (Node.js)", needs = "node", main = "index.js",
        files = { "package.json", "index.js", ".gitignore" },
        create = function(dir, name)
            local pkg = {
                name = name:lower():gsub("[^%w%-_.]", "-"),
                version = "0.1.0",
                type = "module",
                scripts = { dev = "node --watch index.js", start = "node index.js", test = "node --test" },
            }
            write_files(dir, {
                ["package.json"] = vim.json.encode(pkg, { indent = "  " }),
                ["index.js"] = string.format('console.log("Hello from %s!");', name),
                [".gitignore"] = "node_modules/\ndist/",
            })
            return true
        end,
    },
    {
        -- Node 22.18+ runs .ts files as they are (type stripping): no build step, tsc only checks types
        id = "typescript", name = "TypeScript (Node.js)", needs = "node", main = "src/index.ts",
        files = { "package.json", "tsconfig.json", "src/index.ts", ".gitignore", "typescript and @types/node, installed with pnpm or npm" },
        create = function(dir, name)
            local pm = vim.fn.executable("pnpm") == 1 and "pnpm" or "npm"
            local pkg = {
                name = name:lower():gsub("[^%w%-_.]", "-"),
                version = "0.1.0",
                type = "module",
                scripts = {
                    dev = "node --watch src/index.ts",
                    start = "node src/index.ts",
                    test = "node --test",
                    -- F7: with noEmit, "building" means checking the types
                    build = "tsc",
                },
            }
            local tsconfig = {
                compilerOptions = {
                    target = "esnext",
                    module = "nodenext",
                    strict = true,
                    noEmit = true,
                    -- Only syntax Node can strip: no enums, namespaces or parameter properties
                    erasableSyntaxOnly = true,
                    verbatimModuleSyntax = true,
                    allowImportingTsExtensions = true,
                    types = { "node" },
                    skipLibCheck = true,
                },
                include = { "src" },
            }
            write_files(dir, {
                ["package.json"] = vim.json.encode(pkg, { indent = "  " }),
                ["tsconfig.json"] = vim.json.encode(tsconfig, { indent = "  " }),
                ["src/index.ts"] = {
                    "function greet(name: string): string {",
                    "  return `Hello from ${name}!`;",
                    "}",
                    "",
                    string.format('console.log(greet("%s"));', name),
                },
                [".gitignore"] = "node_modules/\ndist/",
            })
            notify("Installing typescript and @types/node with " .. pm .. "…")
            -- Not fatal: the project runs without them, only `build` (tsc) needs them
            run({ pm, pm == "pnpm" and "add" or "install", "-D", "typescript", "@types/node" }, dir)
            return true
        end,
    },
    {
        id = "python", name = "Python", needs = "python3", main = "main.py",
        files = { "pyproject.toml", "main.py", ".gitignore" },
        create = function(dir, name)
            write_files(dir, {
                ["pyproject.toml"] = {
                    "[project]",
                    string.format('name = "%s"', name:lower():gsub("[^%w%-_.]", "-")),
                    'version = "0.1.0"',
                    'requires-python = ">=3.10"',
                    "dependencies = []",
                },
                ["main.py"] = {
                    "def main():",
                    string.format('    print("Hello from %s!")', name),
                    "",
                    "",
                    'if __name__ == "__main__":',
                    "    main()",
                },
                [".gitignore"] = "__pycache__/\n.venv/\n*.pyc",
            })
            return true
        end,
    },
    {
        id = "go", name = "Go", needs = "go", main = "main.go",
        files = { "go.mod", "main.go" },
        create = function(dir, name)
            if not run({ "go", "mod", "init", (name:lower():gsub("[^%w%-_./]", "-")) }, dir) then return false end
            write_files(dir, {
                ["main.go"] = {
                    "package main",
                    "",
                    'import "fmt"',
                    "",
                    "func main() {",
                    string.format('\tfmt.Println("Hello from %s!")', name),
                    "}",
                },
            })
            return true
        end,
    },
    {
        id = "zig", name = "Zig", needs = "zig", main = "src/main.zig",
        files = { "build.zig", "build.zig.zon", "src/main.zig", "src/root.zig" },
        create = function(dir)
            return run({ "zig", "init" }, dir)
        end,
    },
    {
        id = "cpp", name = "C++ (CMake)", needs = "cmake", main = "src/main.cpp",
        files = { "CMakeLists.txt", "src/main.cpp", ".gitignore" },
        create = function(dir, name)
            local target = name:gsub("[^%w_]", "_")
            write_files(dir, {
                ["CMakeLists.txt"] = {
                    "cmake_minimum_required(VERSION 3.20)",
                    string.format("project(%s LANGUAGES CXX)", target),
                    "",
                    "set(CMAKE_CXX_STANDARD 20)",
                    "set(CMAKE_CXX_STANDARD_REQUIRED ON)",
                    "set(CMAKE_EXPORT_COMPILE_COMMANDS ON)",
                    "",
                    string.format("add_executable(%s src/main.cpp)", target),
                },
                ["src/main.cpp"] = {
                    "#include <iostream>",
                    "",
                    "int main() {",
                    string.format('    std::cout << "Hello from %s!" << std::endl;', name),
                    "    return 0;",
                    "}",
                },
                [".gitignore"] = "build/\n.cache/",
            })
            -- Configure once, so clangd finds compile_commands.json right away
            if vim.fn.executable("cmake") == 1 then
                run({ "cmake", "-B", "build", "-DCMAKE_BUILD_TYPE=Debug" }, dir)
                pcall(vim.uv.fs_symlink, "build/compile_commands.json", vim.fs.joinpath(dir, "compile_commands.json"))
            end
            return true
        end,
    },
    {
        id = "c", name = "C (Make)", needs = "make", main = "main.c",
        files = { "Makefile", "main.c", ".gitignore" },
        create = function(dir, name)
            local bin = name:gsub("[^%w_%-]", "_")
            write_files(dir, {
                ["Makefile"] = {
                    "CC ?= cc",
                    "CFLAGS ?= -Wall -Wextra -g",
                    "BIN = " .. bin,
                    "",
                    "$(BIN): main.c",
                    "\t$(CC) $(CFLAGS) -o $@ $^",
                    "",
                    ".PHONY: run test clean",
                    "run: $(BIN)",
                    "\t./$(BIN)",
                    "",
                    "test: $(BIN)",
                    "\t./$(BIN)",
                    "",
                    "clean:",
                    "\trm -f $(BIN)",
                },
                ["main.c"] = {
                    "#include <stdio.h>",
                    "",
                    "int main(void) {",
                    string.format('    printf("Hello from %s!\\n");', name),
                    "    return 0;",
                    "}",
                },
                [".gitignore"] = bin,
            })
            return true
        end,
    },
    {
        id = "empty", name = "Empty folder", main = ".meteor.json",
        files = { ".meteor.json (tasks to fill in)" },
        create = function() return true end,
    },
}

local function preview(kind)
    local lines = { "# " .. kind.name, "", "## Creates", "" }
    for _, f in ipairs(kind.files) do lines[#lines + 1] = "- " .. f end
    vim.list_extend(lines, { "- .meteor.json, with its build, run and test tasks", "- a git repository" })
    if kind.needs then
        local ok = vim.fn.executable(kind.needs) == 1
        vim.list_extend(lines, { "", "## Needs", "", string.format("- `%s` %s", kind.needs, ok and "✓ found" or "✗ not found: install it first") })
    end
    return lines
end

--- Create the project in parent/name and open it.
function M.create(kind, parent, name)
    local dir = vim.fs.normalize(vim.fs.joinpath(vim.fn.expand(parent), name))
    if vim.uv.fs_stat(dir) and #vim.fn.readdir(dir) > 0 then
        return notify(dir .. " already exists and isn't empty", vim.log.levels.ERROR)
    end
    if kind.needs and vim.fn.executable(kind.needs) == 0 then
        return notify(kind.name .. " projects need `" .. kind.needs .. "`, which isn't installed", vim.log.levels.ERROR)
    end
    vim.fn.mkdir(dir, "p")
    if not kind.create(dir, name) then return end

    if vim.fn.executable("git") == 1 and not vim.uv.fs_stat(vim.fs.joinpath(dir, ".git")) then
        run({ "git", "init", "--quiet" }, dir)
    end

    vim.cmd.cd(vim.fn.fnameescape(dir))
    local project = require("core.meteor.project")
    local template = kind.id ~= "empty" and require("core.meteor.templates").detect(dir) or nil
    project.write(dir, template)
    if kind.main ~= ".meteor.json" then
        vim.cmd.edit(vim.fn.fnameescape(vim.fs.joinpath(dir, kind.main)))
    end
    notify(string.format("Created %s in %s\nF6 runs it, F7 builds, F8 tests.", kind.name, vim.fn.fnamemodify(dir, ":~")))
end

--- :MeteorSetupProject: pick the kind, then the name and folder.
function M.setup_project()
    require("core.meteor.picker").pick(M.kinds, {
        title = "New project",
        format = function(k)
            local missing = k.needs and vim.fn.executable(k.needs) == 0
            return k.name .. (missing and ("  (needs " .. k.needs .. ")") or "")
        end,
        preview = preview,
    }, function(kind)
        vim.ui.input({ prompt = "Project name: " }, function(name)
            name = name and vim.trim(name) or ""
            if name == "" then return end
            local default = vim.g.meteor_projects_dir or vim.fn.getcwd()
            vim.ui.input({ prompt = "Create in: ", default = vim.fn.fnamemodify(default, ":~"), completion = "dir" }, function(parent)
                if parent and vim.trim(parent) ~= "" then
                    M.create(kind, vim.trim(parent), name)
                end
            end)
        end)
    end)
end

return M
