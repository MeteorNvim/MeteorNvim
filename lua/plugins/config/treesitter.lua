-- Treesitter (rama `main`, requiere Neovim >= 0.12 y `tree-sitter-cli` instalado)
local ts = require("nvim-treesitter")

-- Añade el directorio de parsers (stdpath("data")/site) al runtimepath
ts.setup()

local ensure_installed = { "html", "css", "javascript", "typescript", "c", "cpp", "rust", "vue", "tsx", "go", "python" }

if vim.fn.executable("tree-sitter") == 1 then
    ts.install(ensure_installed)
else
    vim.schedule(function()
        vim.notify(
            "nvim-treesitter necesita `tree-sitter-cli` para instalar parsers (Arch: sudo pacman -S tree-sitter-cli)",
            vim.log.levels.WARN
        )
    end)
end

-- Highlighting / folds para cualquier filetype que tenga parser disponible
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("MeteorTreesitter", { clear = true }),
    callback = function(args)
        if pcall(vim.treesitter.start, args.buf) then
            vim.wo[0][0].foldmethod = "expr"
            vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
        end
    end,
})
