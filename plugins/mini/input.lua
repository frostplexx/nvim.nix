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
            view = input.gen_view.floatwin({ style = "MM" }),
        },
    })
end
