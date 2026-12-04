return function()
    require('mini.git').setup()
    require('mini.diff').setup({
        view = {

            style = 'sign',
            signs = { add = '┃', change = '┃', delete = '_' },
        },
    })

    local align_blame = function(au_data)
        if au_data.data.git_subcommand ~= 'blame' then return end

        -- Align blame output with source
        local win_src = au_data.data.win_source
        vim.wo.wrap = false
        vim.fn.winrestview({ topline = vim.fn.line('w0', win_src) })
        vim.api.nvim_win_set_cursor(0, { vim.fn.line('.', win_src), 0 })

        -- Bind both windows so that they scroll together
        vim.wo[win_src].scrollbind, vim.wo.scrollbind = true, true
    end

    local au_opts = { pattern = 'MiniGitCommandSplit', callback = align_blame }
    vim.api.nvim_create_autocmd('User', au_opts)

    -- Git keymaps
    vim.keymap.set('n', '<leader>gb', "<cmd>vertical Git blame -- %<cr>", { desc = 'Blame current file' })
    vim.keymap.set('n', '<leader>gv', "<cmd>Git diff<cr>", { desc = 'View diff' })
    vim.keymap.set('n', '<leader>gh', "<Cmd>lua MiniGit.show_at_cursor()<CR>", { desc = 'Show history of cursor line' })
    vim.keymap.set('n', '<leader>gl', "<Cmd>Git log --oneline<CR>", { desc = 'Log (oneline)' })
end
