return function()
    require("mini.notify").setup({
        content = {
            format = function(notif)
                if notif.data.source == "lsp_progress" then
                    return notif.msg
                end
                return MiniNotify.default_format(notif)
            end,
        },
        lsp_progress = { enable = false },
    })
    require("lsp_progress").setup()
end
