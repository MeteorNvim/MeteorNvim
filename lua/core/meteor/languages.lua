-- :MeteorLanguages: pick your languages and install their language server, formatter, debugger and parsers.
local M = {}

--- mason = Mason package names, parsers = nvim-treesitter parsers
M.packs = {
    { id = "cpp", name = "C / C++", mason = { "clangd", "clang-format", "codelldb" }, parsers = { "c", "cpp", "cmake", "make" } },
    { id = "css", name = "CSS / SCSS", mason = { "css-lsp", "prettier" }, parsers = { "css", "scss" } },
    { id = "go", name = "Go", mason = { "gopls", "gofumpt", "delve" }, parsers = { "go", "gomod", "gosum" } },
    { id = "html", name = "HTML + Tailwind + Emmet", mason = { "html-lsp", "emmet-language-server", "tailwindcss-language-server", "prettier" }, parsers = { "html" } },
    { id = "java", name = "Java", mason = { "jdtls", "java-debug-adapter" }, parsers = { "java" } },
    { id = "javascript", name = "JavaScript / TypeScript", mason = { "vtsls", "eslint-lsp", "prettier", "js-debug-adapter" }, parsers = { "javascript", "typescript", "tsx", "jsdoc" } },
    { id = "json", name = "JSON / YAML", mason = { "json-lsp", "yaml-language-server", "prettier" }, parsers = { "json", "yaml" } },
    { id = "lua", name = "Lua", mason = { "lua-language-server", "stylua" }, parsers = { "lua", "luadoc" } },
    { id = "python", name = "Python", mason = { "pyright", "ruff", "debugpy" }, parsers = { "python" } },
    { id = "rust", name = "Rust", mason = { "rust-analyzer", "codelldb" }, parsers = { "rust", "toml" } },
    { id = "vue", name = "Vue", mason = { "vue-language-server", "vtsls", "prettier", "js-debug-adapter" }, parsers = { "vue", "typescript", "css" } },
    { id = "zig", name = "Zig", mason = { "zls", "codelldb" }, parsers = { "zig" } },
}

local function registry()
    require("lazy").load({ plugins = { "mason.nvim" } })
    return require("mason-registry")
end

local function installed(pack)
    local reg = registry()
    for _, name in ipairs(pack.mason) do
        if not reg.is_installed(name) then return false end
    end
    return true
end

--- Install the packs' Mason packages and treesitter parsers.
function M.install(packs)
    local reg = registry()
    reg.refresh(function()
        local names, seen = {}, {}
        for _, pack in ipairs(packs) do
            for _, name in ipairs(pack.mason) do
                if not seen[name] and not reg.is_installed(name) then
                    seen[name] = true
                    local ok, pkg = pcall(reg.get_package, name)
                    if ok then
                        pkg:install()
                        names[#names + 1] = name
                    else
                        vim.notify("Mason has no package " .. name, vim.log.levels.WARN, { title = "MeteorNvim" })
                    end
                end
            end
        end

        local parsers = {}
        for _, pack in ipairs(packs) do vim.list_extend(parsers, pack.parsers) end
        if vim.fn.executable("tree-sitter") == 1 then
            require("nvim-treesitter").install(parsers)
        end

        if #names > 0 then
            vim.notify("Installing " .. table.concat(names, ", ") .. "\nFollow it in :Mason. Servers start on the next file you open.", vim.log.levels.INFO, { title = "MeteorNvim" })
            require("mason.ui").open()
        else
            vim.notify("Everything for " .. table.concat(vim.tbl_map(function(p) return p.name end, packs), ", ") .. " is already installed.", vim.log.levels.INFO, { title = "MeteorNvim" })
        end
    end)
end

--- Telescope picker: Tab marks languages, Enter installs the marked ones (or the one under the cursor).
function M.pick()
    require("lazy").load({ plugins = { "telescope.nvim" } })
    local pickers = require("telescope.pickers")
    local finders = require("telescope.finders")
    local conf = require("telescope.config").values
    local actions = require("telescope.actions")
    local state = require("telescope.actions.state")

    pickers.new({}, {
        prompt_title = "Languages  (Tab: mark · Enter: install)",
        finder = finders.new_table({
            results = M.packs,
            entry_maker = function(pack)
                local done = installed(pack)
                return {
                    value = pack,
                    ordinal = pack.name,
                    display = string.format("%s %-26s %s", done and "✓" or " ", pack.name, table.concat(pack.mason, "  ")),
                }
            end,
        }),
        sorter = conf.generic_sorter({}),
        attach_mappings = function(prompt_bufnr)
            actions.select_default:replace(function()
                local picker = state.get_current_picker(prompt_bufnr)
                local selected = vim.tbl_map(function(e) return e.value end, picker:get_multi_selection())
                if #selected == 0 then
                    local entry = state.get_selected_entry()
                    if entry then selected = { entry.value } end
                end
                actions.close(prompt_bufnr)
                if #selected > 0 then M.install(selected) end
            end)
            return true
        end,
    }):find()
end

return M
