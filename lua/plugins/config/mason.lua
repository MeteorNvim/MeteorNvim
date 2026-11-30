local mason_lspconfig = require("mason-lspconfig")
local nlspsettings = require("nlspsettings")

-- nlspsettings
nlspsettings.setup(
    {
        config_home = vim.fn.stdpath("config") .. "/nlsp-settings",
        local_settings_dir = ".nlsp-settings",
        local_settings_root_markers_fallback = {".git"},
        append_default_schemas = true,
        loader = "json"
    }
)

-- on_attach
local function on_attach(client, bufnr)
    vim.bo[bufnr].omnifunc = "v:lua.vim.lsp.omnifunc"

    if client.server_capabilities.inlayHintProvider then
        local group = vim.api.nvim_create_augroup("InlayHints", {clear = true})

        local mode = vim.api.nvim_get_mode().mode
        vim.lsp.inlay_hint.enable(mode == "n" or mode == "v", {bufnr = bufnr})

        vim.api.nvim_create_autocmd(
            "InsertEnter",
            {
                group = group,
                buffer = bufnr,
                callback = function()
                    vim.lsp.inlay_hint.enable(true, {bufnr = bufnr})
                end
            }
        )
    end
end

-- Diagnostics (signs, virtual lines...)
require("plugins.config.lsp")

-- Capabilities (incluye las de blink.cmp: snippets, resolveSupport, etc.)
local caps = require("blink.cmp").get_lsp_capabilities()

-- Default config for all servers
vim.lsp.config(
    "*",
    {
        capabilities = caps,
        on_attach = on_attach
    }
)

-- === Modern Vue + TypeScript Integration ===
local vue_language_server_path =
    vim.fn.stdpath("data") .. "/mason/packages/vue-language-server/node_modules/@vue/language-server"

local inlay_hints = {
    enumMemberValues = {enabled = true},
    functionLikeReturnTypes = {enabled = true},
    parameterNames = {enabled = "all"}, -- "none" | "literals" | "all"
    parameterTypes = {enabled = true},
    propertyDeclarationTypes = {enabled = true},
    variableTypes = {enabled = true}
}

-- Overrides por server (se mezclan con los defaults de nvim-lspconfig y con "*")
vim.lsp.config(
    "vtsls",
    {
        settings = {
            vtsls = {
                tsserver = {
                    globalPlugins = {
                        {
                            name = "@vue/typescript-plugin",
                            location = vue_language_server_path,
                            languages = {"vue"},
                            configNamespace = "typescript"
                        }
                    }
                }
            },
            typescript = {inlayHints = inlay_hints},
            javascript = {inlayHints = inlay_hints}
        },
        filetypes = {"javascript", "javascriptreact", "typescript", "typescriptreact", "vue"}
    }
)

vim.lsp.config(
    "vue_ls",
    {
        init_options = {
            typescript = {
                tsdk = vue_language_server_path .. "/node_modules/typescript/lib"
            }
        },
        filetypes = {"vue"}
    }
)

-- mason-lspconfig (v2) hace vim.lsp.enable() de los servers instalados con Mason
-- (mason.setup() se llama desde su propio spec en lua/plugins/lsp.lua)
mason_lspconfig.setup({automatic_enable = true})

-- Servers installed outside Mason (system packages, rustup...) found in PATH
require("core.meteor.system").setup_lsp()
