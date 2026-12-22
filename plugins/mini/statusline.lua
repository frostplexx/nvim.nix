return function()
    require("mini.statusline").setup({
        content = {
            active = function()
                local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = math.huge })

                local git           = MiniStatusline.section_git({ trunc_width = 40 })
                local diagnostics   = MiniStatusline.section_diagnostics({
                    trunc_width = 75,
                    icon = "",
                    signs = { ERROR = "󰅙", WARN = "", INFO = "", HINT = "󰌵" },
                })

                local lsp = MiniStatusline.section_lsp({ trunc_width = 75, icon = "" })

                local search        = MiniStatusline.section_searchcount({ trunc_width = 75 })

                local filetype_icon = require("mini.icons").get("filetype", vim.bo.filetype)
                local filename      = "%t%m%r"
                local location      = MiniStatusline.section_location({ trunc_width = 75 })

                local progress      = math.floor(vim.fn.line(".") / math.max(1, vim.fn.line("$")) * 100) .. "%%"

                return MiniStatusline.combine_groups({
                    { hl = mode_hl,                 strings = { mode } },
                    { hl = "MiniStatuslineDevinfo", strings = { git, filetype_icon, filename, } },
                    "%<",
                    { hl = "MiniStatuslineFilename", strings = { " " } },
                    "%=",
                    { hl = "MiniStatuslineFilename", strings = { search, diagnostics } },
                    "%=",
                    { hl = "MiniStatuslineDevinfo",  strings = { lsp } },
                    { hl = "MiniStatuslineFileinfo", strings = { progress, location } },
                })
            end,
        },
    })
end
