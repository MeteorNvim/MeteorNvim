vim.diagnostic.config({
    virtual_lines = true,
    underline = true,
    severity_sort = true,
    update_in_insert = true,
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = "\u{f057}",
            [vim.diagnostic.severity.WARN] = "\u{f071}",
            [vim.diagnostic.severity.HINT] = "\u{f0335}",
            [vim.diagnostic.severity.INFO] = "\u{f05a}",
        },
    },
})
