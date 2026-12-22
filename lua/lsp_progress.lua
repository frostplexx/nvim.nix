local M = {}

function M.setup()
  local frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
  local frame = 0
  local active = {}
  local seq = 0
  local message_id = "lsp-progress"
  local timer = vim.uv.new_timer()

  local function current()
    local best
    for _, item in pairs(active) do
      if not best or item.seq > best.seq then
        best = item
      end
    end
    return best
  end

  local function render()
    local item = current()
    if not item then
      return
    end

    frame = (frame % #frames) + 1
    vim.api.nvim_echo({ { item.title } }, false, {
      id = message_id,
      kind = "progress",
      status = "running",
      percent = item.percent,
      title = frames[frame] .. " LSP",
      source = "lsp-progress",
    })
  end

  local function ensure_timer()
    if not timer:is_active() then
      timer:start(0, 80, vim.schedule_wrap(render))
    end
  end

  vim.api.nvim_create_autocmd("LspProgress", {
    callback = function(event)
      local data = event.data
      local params = data.params
      local value = params.value
      if value == nil then
        return
      end

      local id = ("%s:%s"):format(data.client_id, tostring(params.token))
      local item = active[id]

      if value.kind == "end" then
        active[id] = nil
      else
        seq = seq + 1
        active[id] = {
          title = value.title or (item and item.title) or "LSP",
          percent = value.percentage or (item and item.percent),
          seq = seq,
        }
      end

      if next(active) then
        ensure_timer()
        render()
      else
        timer:stop()
        pcall(function()
          require("vim._core.ui2.messages").msg:clear()
        end)
      end
    end,
  })
end

return M
