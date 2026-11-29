-- Telescope pickers for MeteorNvim's commands: arrows, j/k and Ctrl+N/P move, Enter picks.
local M = {}

--- @class meteor.PickOpts
--- @field title string
--- @field format? fun(item: any): string
--- @field multi? boolean Tab marks items; on_choice gets the marked ones (or the one under the cursor)
--- @field preview? fun(item: any): string[] lines shown beside the list

--- @param items any[]
--- @param opts meteor.PickOpts
--- @param on_choice fun(choice: any)
function M.pick(items, opts, on_choice)
    require("lazy").load({ plugins = { "telescope.nvim" } })
    local pickers = require("telescope.pickers")
    local finders = require("telescope.finders")
    local previewers = require("telescope.previewers")
    local conf = require("telescope.config").values
    local actions = require("telescope.actions")
    local state = require("telescope.actions.state")
    local format = opts.format or tostring

    local previewer
    if opts.preview then
        previewer = previewers.new_buffer_previewer({
            title = "Details",
            define_preview = function(self, entry)
                vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, opts.preview(entry.value))
                vim.bo[self.state.bufnr].filetype = "markdown"
            end,
        })
    end

    pickers.new({
        selection_caret = "❯ ",
        layout_config = opts.preview and { width = 0.8, height = 0.7 } or { width = 0.6, height = 0.6 },
    }, {
        prompt_title = opts.title,
        finder = finders.new_table({
            results = items,
            entry_maker = function(item)
                local text = format(item)
                return { value = item, display = text, ordinal = text }
            end,
        }),
        sorter = conf.generic_sorter({}),
        previewer = previewer,
        attach_mappings = function(prompt_bufnr, map)
            -- Movement, whatever the global Telescope or editor mappings say
            for _, mode in ipairs({ "i", "n" }) do
                map(mode, "<Down>", actions.move_selection_next)
                map(mode, "<Up>", actions.move_selection_previous)
                map(mode, "<C-n>", actions.move_selection_next)
                map(mode, "<C-p>", actions.move_selection_previous)
            end
            map("n", "j", actions.move_selection_next)
            map("n", "k", actions.move_selection_previous)

            actions.select_default:replace(function()
                local picker = state.get_current_picker(prompt_bufnr)
                local entry = state.get_selected_entry()
                local marked = opts.multi and picker:get_multi_selection() or {}
                actions.close(prompt_bufnr)
                if opts.multi then
                    local chosen = #marked > 0 and vim.tbl_map(function(e) return e.value end, marked)
                        or (entry and { entry.value } or {})
                    if #chosen > 0 then on_choice(chosen) end
                elseif entry then
                    on_choice(entry.value)
                end
            end)
            return true
        end,
    }):find()

    -- MeteorNvim's BufEnter autocmd leaves insert mode: start typing right away
    vim.schedule(function() vim.cmd("startinsert") end)
end

return M
