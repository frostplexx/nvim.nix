return function()
    local input = require("mini.input")
    input.setup({
        handlers = {
            key = function(state, key)
                if key == vim.keycode("<C-s>") then
                    state.status = "accept"
                    return
                end
                return input.default_key(state, key)
            end,
            view = input.gen_view.floatwin({
                style = "MM",
                adjust_config = function(_, config)
                    local width = math.max(40, math.floor(vim.o.columns * 0.6))
                    local height = math.max(5, math.floor(vim.o.lines * 0.25))
                    config.width = width
                    config.height = height
                    config.row = math.floor((vim.o.lines - height) / 2)
                    config.col = math.floor((vim.o.columns - width) / 2)
                    return config
                end,
            }),
        },
    })
end
