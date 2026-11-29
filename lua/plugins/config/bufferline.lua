-- Si el foco está en el árbol o en una terminal, vuelve a la ventana de edición
local function focus_editor_window()
    if vim.bo.filetype == "NvimTree" or vim.bo.buftype == "terminal" then
        vim.cmd("wincmd p")
    end
end

local function close_buffer(bufnr)
    if vim.bo[bufnr].modified then
        local choice = vim.fn.confirm(
            string.format("Save changes to %q?", vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t")),
            "&Yes\n&No\n&Cancel"
        )
        if choice == 1 then
            vim.api.nvim_buf_call(bufnr, function() vim.cmd("write") end)
        elseif choice ~= 2 then
            return
        end
    end

    focus_editor_window()
    -- Evita que se cierre la ventana (y quede solo el árbol) al borrar el buffer visible
    if bufnr == vim.api.nvim_get_current_buf() then
        require("bufferline").cycle(-1)
    end
    vim.cmd("bdelete! " .. bufnr)
end

local function open_buffer(bufnr)
    focus_editor_window()
    vim.cmd("buffer " .. bufnr)
end

require('bufferline').setup {
    options = {
        close_command = close_buffer,
        right_mouse_command = close_buffer,
        left_mouse_command = open_buffer,
        middle_mouse_command = nil,
        indicator = {
            style = 'icon',
            icon = '',
        },
        buffer_close_icon = '',
        modified_icon = '●',
        close_icon = '',
        left_trunc_marker = '',
        right_trunc_marker = '',
        name_formatter = function(buf)
            if buf.name:match('%.md') then
                return vim.fn.fnamemodify(buf.name, ':t:r')
            end
        end,
        max_name_length = 18,
        max_prefix_length = 15,
        tab_size = 18,
        diagnostics = "nvim_lsp",
        diagnostics_indicator = function(count, level, diagnostics_dict, context)
            local s = " "
            for e, n in pairs(diagnostics_dict) do
                local sym = e == "error" and " "
                    or (e == "warning" and " " or " ")
                s = s .. n .. sym
            end
            return s
        end,
        offsets = {
            {
                filetype = "NvimTree",
                text = function()
                    return vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
                end,
                -- highlight = "Directory",
                text_align = "center"
            }
        },
        show_buffer_icons = true,
        show_buffer_close_icons = true,
        show_close_icon = true,
        show_tab_indicators = true,
        persist_buffer_sort = true,
        separator_style = "thin",
        enforce_regular_tabs = true,
        always_show_bufferline = true,
    },
}
