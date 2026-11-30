-- :MeteorLanguages: pick your languages and install their language server, formatter, debugger and parsers.
local M = {}

--- mason = Mason package names, parsers = nvim-treesitter parsers
M.packs = {
    { id = "bash", name = "Bash / Shell", mason = { "bash-language-server", "shellcheck", "shfmt", "bash-debug-adapter" }, parsers = { "bash" } },
    { id = "cpp", name = "C / C++", mason = { "clangd", "clang-format", "codelldb" }, parsers = { "c", "cpp", "cmake", "make" } },
    { id = "csharp", name = "C#", mason = { "omnisharp", "csharpier", "netcoredbg" }, parsers = { "c_sharp" } },
    { id = "css", name = "CSS / SCSS", mason = { "css-lsp", "prettier" }, parsers = { "css", "scss" } },
    { id = "docker", name = "Docker", mason = { "dockerfile-language-server", "docker-compose-language-service", "hadolint" }, parsers = { "dockerfile", "yaml" } },
    { id = "go", name = "Go", mason = { "gopls", "gofumpt", "delve" }, parsers = { "go", "gomod", "gosum" } },
    { id = "html", name = "HTML + Tailwind + Emmet", mason = { "html-lsp", "emmet-language-server", "tailwindcss-language-server", "prettier" }, parsers = { "html" } },
    { id = "java", name = "Java", mason = { "jdtls", "java-debug-adapter", "google-java-format" }, parsers = { "java" } },
    { id = "javascript", name = "JavaScript / TypeScript", mason = { "vtsls", "eslint-lsp", "prettier", "js-debug-adapter" }, parsers = { "javascript", "typescript", "tsx", "jsdoc" } },
    { id = "json", name = "JSON / YAML", mason = { "json-lsp", "yaml-language-server", "prettier" }, parsers = { "json", "yaml" } },
    { id = "kotlin", name = "Kotlin", mason = { "kotlin-lsp", "ktlint" }, parsers = { "kotlin" } },
    { id = "latex", name = "LaTeX", mason = { "texlab" }, parsers = { "latex", "bibtex" } },
    { id = "lua", name = "Lua", mason = { "lua-language-server", "stylua" }, parsers = { "lua", "luadoc" } },
    { id = "markdown", name = "Markdown", mason = { "marksman", "prettier" }, parsers = { "markdown", "markdown_inline" } },
    { id = "nix", name = "Nix", mason = { "nil", "nixpkgs-fmt" }, parsers = { "nix" } },
    { id = "ocaml", name = "OCaml", mason = { "ocaml-lsp", "ocamlformat" }, parsers = { "ocaml" } },
    { id = "php", name = "PHP", mason = { "intelephense", "php-cs-fixer", "php-debug-adapter" }, parsers = { "php" } },
    { id = "python", name = "Python", mason = { "pyright", "ruff", "debugpy" }, parsers = { "python" } },
    { id = "ruby", name = "Ruby", mason = { "ruby-lsp", "rubocop" }, parsers = { "ruby" } },
    { id = "rust", name = "Rust", mason = { "rust-analyzer", "codelldb" }, parsers = { "rust", "toml" } },
    { id = "sql", name = "SQL", mason = { "sqls", "sql-formatter" }, parsers = { "sql" } },
    { id = "svelte", name = "Svelte", mason = { "svelte-language-server", "prettier" }, parsers = { "svelte", "typescript", "css" } },
    { id = "terraform", name = "Terraform", mason = { "terraform-ls", "tflint" }, parsers = { "terraform", "hcl" } },
    { id = "toml", name = "TOML", mason = { "taplo" }, parsers = { "toml" } },
    { id = "vue", name = "Vue", mason = { "vue-language-server", "vtsls", "prettier", "js-debug-adapter" }, parsers = { "vue", "typescript", "css" } },
    { id = "xml", name = "XML", mason = { "lemminx" }, parsers = { "xml" } },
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

--- Picker: arrows move, Tab marks languages, Enter installs the marked ones (or the one under the cursor).
function M.pick()
    local reg = registry()
    require("core.meteor.picker").pick(M.packs, {
        title = "Languages  (Tab: mark · Enter: install)",
        multi = true,
        format = function(pack)
            return string.format("%s  %s", installed(pack) and "✓" or " ", pack.name)
        end,
        preview = function(pack)
            local lines = { "# " .. pack.name, "", "## Mason packages", "" }
            for _, name in ipairs(pack.mason) do
                lines[#lines + 1] = string.format("- %s %s", reg.is_installed(name) and "✓" or "·", name)
            end
            vim.list_extend(lines, { "", "## Syntax parsers", "", "- " .. table.concat(pack.parsers, ", ") })
            return lines
        end,
    }, M.install)
end

return M
