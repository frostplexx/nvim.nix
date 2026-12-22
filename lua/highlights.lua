local function apply()
  vim.api.nvim_set_hl(0, "MiniIndentscopeSymbol", { fg = "#585b70" })
  vim.api.nvim_set_hl(0, "MiniIndentscopeSymbolOff", { fg = "#313244" })
  vim.api.nvim_set_hl(0, "MiniStatuslineFilename", { bg = "NONE" })
  local inactive = vim.api.nvim_get_hl(0, { name = "MiniStatuslineInactive" })
  vim.api.nvim_set_hl(0, "MiniStatuslineInactive", { fg = inactive.fg, bg = "NONE" })
end

apply()
vim.api.nvim_create_autocmd("ColorScheme", { callback = apply })
