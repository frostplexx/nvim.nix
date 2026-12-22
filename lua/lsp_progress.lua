local M = {}

local frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }

function M.setup()
  local notify = require("mini.notify")
  local active = {}
  local frame = 1
  local timer = vim.uv.new_timer()

  local function display(item)
    local text = item.title
    if item.message ~= "" then
      text = text .. ": " .. item.message
    end
    local percent = item.percent and (" (" .. item.percent .. "%)") or ""
    return string.format("%s %s: %s%s", frames[frame], item.client_name, text, percent)
  end

  local function refresh(item)
    local msg = display(item)
    local ok = pcall(notify.update, item.notif_id, { msg = msg, data = item.data })
    if not ok then
      item.notif_id = notify.add(msg, "INFO", "MiniNotifyLspProgress", item.data)
    end
  end

  local function tick()
    frame = (frame % #frames) + 1
    for _, item in pairs(active) do
      refresh(item)
    end
  end

  local function remove_progress(id)
    local item = active[id]
    if not item then
      return
    end
    active[id] = nil
    pcall(notify.remove, item.notif_id)
    if next(active) == nil then
      timer:stop()
    end
  end

  vim.api.nvim_create_autocmd("LspProgress", {
    callback = function(event)
      local data = event.data
      local value = data and data.params and data.params.value
      if value == nil then
        return
      end

      local id = ("%s:%s"):format(data.client_id, tostring(data.params.token))
      if value.kind == "end" then
        remove_progress(id)
        return
      end

      local item = active[id]
      if item == nil then
        local client = vim.lsp.get_client_by_id(data.client_id)
        local client_name = client and client.name or "LSP"
        item = {
          client_name = client_name,
          title = value.title or "LSP",
          message = value.message or "",
          percent = value.percentage,
          data = { source = "lsp_progress", client_name = client_name },
        }
        active[id] = item
        item.notif_id = notify.add(display(item), "INFO", "MiniNotifyLspProgress", item.data)
      else
        item.title = value.title or item.title
        item.message = value.message or item.message
        item.percent = value.percentage or item.percent
        refresh(item)
      end

      if not timer:is_active() then
        timer:start(0, 80, vim.schedule_wrap(tick))
      end
    end,
  })

  vim.api.nvim_create_autocmd("LspDetach", {
    callback = function(event)
      local client_id = event.data and event.data.client_id
      if client_id == nil then
        return
      end
      local prefix = tostring(client_id) .. ":"
      local stale = {}
      for id in pairs(active) do
        if id:sub(1, #prefix) == prefix then
          table.insert(stale, id)
        end
      end
      for _, id in ipairs(stale) do
        remove_progress(id)
      end
    end,
  })
end

return M
