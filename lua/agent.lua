local rex = require("rex")

local M = {}

local terminal_app_id = "com.superlogical.terminal"

local agents = { "pi", "opencode" }

local function basename(path)
    if type(path) ~= "string" then
        return nil
    end
    return path:match("([^/\\]+)$")
end

local function agent_name(proc)
    if not proc then
        return nil
    end
    for _, name in ipairs(agents) do
        if proc.name == name or basename(proc.argv0) == name or basename(proc.script) == name then
            return name
        end
    end
end

-- Returns the block running pi or opencode, skipping the one Neovim runs in.
local function find_agent()
    local listing = rex.session.list_blocks {}
    local blocks = (listing and listing.blocks) or {}
    for _, b in ipairs(blocks) do
        if b.creator_name == terminal_app_id and b.block_id ~= vim.env.REX_BLOCK then
            local p = rex.block.call(terminal_app_id, "process", { block_id = b.block_id })
            local fg = p and p.foreground
            if agent_name(fg) then
                return b.block_id
            end
        end
    end
end

local function send_text(text)
    local agent_block = find_agent()
    if not agent_block then
        return vim.notify("Pi or opencode is not running", vim.log.levels.WARN)
    end
    return rex.block.call(terminal_app_id, "write", { block_id = agent_block, data = text })
end

local function prompt()
    return require("mini.input").get({
        prompt = "Prompt  <C-s> send  <Esc> cancel ",
    })
end

local function submit(prefix)
    local answer = prompt()
    if answer == nil then
        return
    end
    local text = answer
    if prefix and prefix ~= "" then
        text = prefix .. "\n\nPrompt: " .. answer
    end
    -- "\r" is Enter and submits the message.
    send_text(text .. "\r")
end

-- Returns the current or last visual mode: "v", "V", or blockwise.
local function visual_kind()
    local m = vim.fn.mode()
    if m == "s" then
        return "v"
    elseif m == "S" then
        return "V"
    elseif m == "\19" then
        return "\22"
    elseif m == "v" or m == "V" or m == "\22" then
        return m
    end
    return vim.fn.visualmode()
end

-- Returns the selected text. Leaves visual mode so '< and '> are set.
local function get_selection()
    local kind = visual_kind()
    local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
    vim.api.nvim_feedkeys(esc, "nx", false)
    if kind == "" or vim.fn.line("'<") == 0 or vim.fn.line("'>") == 0 then
        return nil
    end
    local region = vim.fn.getregion(vim.fn.getpos("'<"), vim.fn.getpos("'>"), { type = kind })
    return table.concat(region, "\n")
end

function M.send_selected_text()
    local selection = get_selection()
    if selection == nil or selection == "" then
        return vim.notify("No selection", vim.log.levels.WARN)
    end
    submit(selection .. "\n\n in @" .. vim.fn.expand('%:p'))
end

function M.send_buffer()
    submit("@" .. vim.fn.expand('%:p'))
end

function M.talk_to_agent()
    submit(nil)
end

return M
