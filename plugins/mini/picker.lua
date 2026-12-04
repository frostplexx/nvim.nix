return function()
    local pick = require("mini.pick")
    pick.setup({
        mappings = {
            -- Mark items with <C-x>, then send them to the quickfix list.
            choose_marked = "<C-q>",
        },
        window = {
            config = function()
                local width = math.min(100, math.floor(0.618 * vim.o.columns))
                return { width = width, col = math.floor(0.5 * (vim.o.columns - width)) }
            end,
        },
    })
    vim.ui.select = pick.ui_select


    local map = vim.keymap.set
    map("n", "<leader>f", function()
        pick.builtin.files({ cwd = vim.fn.getcwd() })
    end, { desc = "Find files" })
    map("n", "<leader>F", function() pick.builtin.grep_live() end, { desc = "Live grep" })
    map("n", "<leader>pb", function() pick.builtin.buffers() end, { desc = "Open buffers" })
    map("n", "<leader>ph", function() pick.builtin.help() end, { desc = "Help tags" })
    map("n", "<leader>pk", function() require("mini.extra").pickers.keymaps() end, { desc = "Keymaps" })
    map("n", "<leader>pd", function() require("mini.extra").pickers.diagnostic() end, { desc = "Diagnostics" })
    map("n", "<leader>ps", function() require("mini.extra").pickers.lsp({scope = "workspace_symbol_live"}) end, { desc = "Workspace symbols (live)" })
end
