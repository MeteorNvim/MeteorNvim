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

-- Inlay hints (types, parameter names...) for every server that has them, unless
-- vim.g.meteor_inlay_hints = false. Space H turns them on and off in the current buffer.
-- An LspAttach autocmd and not on_attach in vim.lsp.config("*"): nvim-lspconfig gives some servers (clangd,
-- rust_analyzer, pyright, eslint...) their own on_attach, which replaces the "*" one.
local group = vim.api.nvim_create_augroup("MeteorInlayHints", {clear = true})

local function supports_hints(client, buf)
    return client and client:supports_method("textDocument/inlayHint", buf)
end

vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(ev)
        local client = vim.lsp.get_client_by_id(ev.data.client_id)
        -- In .vue files vtsls (with @vue/typescript-plugin) and vue_ls both send hints. Neovim keeps one
        -- buffer version for all clients, so vue_ls's (usually empty) answer marks vtsls's older hints as
        -- current, and after an edit they land past the end of a line: "Invalid 'col': out of range".
        -- vtsls already gives the TypeScript hints, so vue_ls doesn't send any.
        if client and client.name == "vue_ls" then
            client.server_capabilities.inlayHintProvider = nil
            return
        end
        if vim.g.meteor_inlay_hints ~= false and supports_hints(client, ev.buf) then
            vim.lsp.inlay_hint.enable(true, {bufnr = ev.buf})
        end
    end
})

-- Servers like rust-analyzer answer with no hints while they index, and don't always ask for them again
-- when they're done: ask again when a server finishes some work
local pending = {}
vim.api.nvim_create_autocmd("LspProgress", {
    group = group,
    pattern = "end",
    callback = function(ev)
        local id = ev.data.client_id
        if pending[id] then return end
        pending[id] = true
        vim.defer_fn(function()
            pending[id] = nil
            local client = vim.lsp.get_client_by_id(id)
            if not client then return end
            for buf in pairs(client.attached_buffers) do
                if vim.api.nvim_buf_is_loaded(buf) and vim.lsp.inlay_hint.is_enabled({bufnr = buf}) then
                    vim.lsp.inlay_hint.enable(false, {bufnr = buf})
                    vim.lsp.inlay_hint.enable(true, {bufnr = buf})
                end
            end
        end, 500)
    end
})

vim.keymap.set("n", "<leader>H", function()
    local on = not vim.lsp.inlay_hint.is_enabled({bufnr = 0})
    vim.lsp.inlay_hint.enable(on, {bufnr = 0})
    vim.notify("Inlay hints " .. (on and "on" or "off"), vim.log.levels.INFO, {title = "MeteorNvim"})
end, {desc = "Toggle inlay hints"})

-- Diagnostics (signs, virtual lines...)
require("plugins.config.lsp")

-- Capabilities (incluye las de blink.cmp: snippets, resolveSupport, etc.)
local caps = require("blink.cmp").get_lsp_capabilities()

-- Default config for all servers
vim.lsp.config(
    "*",
    {
        capabilities = caps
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

-- Hints these servers only send when their settings ask for them
vim.lsp.config("lua_ls", {settings = {Lua = {hint = {enable = true, arrayIndex = "Disable"}}}})
vim.lsp.config(
    "gopls",
    {
        settings = {
            gopls = {
                hints = {
                    assignVariableTypes = true,
                    compositeLiteralFields = true,
                    constantValues = true,
                    functionTypeParameters = true,
                    parameterNames = true,
                    rangeVariableTypes = true
                }
            }
        }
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
