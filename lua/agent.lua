local rex = require("rex")

local M = {}

local t = "com.superlogical.terminal"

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
        if b.creator_name == t and b.block_id ~= vim.env.REX_BLOCK then
            local p = rex.block.call(t, "process", { block_id = b.block_id })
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
    return rex.block.call(t, "write", { block_id = agent_block, data = text })
end

-- Opens a float.
local function prompt_buffer(on_confirm)
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"

    local width = math.max(40, math.floor(vim.o.columns * 0.6))
    local height = math.max(5, math.floor(vim.o.lines * 0.25))
    local win = vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = math.floor((vim.o.lines - height) / 2),
        col = math.floor((vim.o.columns - width) / 2),
        style = "minimal",
        border = "rounded",
        title = " Prompt  <C-s> send  <Esc> cancel ",
        title_pos = "center",
    })

    local answered = false

    local function finish(value)
        if answered then
            return
        end
        answered = true
        if vim.api.nvim_win_is_valid(win) then
            vim.api.nvim_win_close(win, true)
        end
        if vim.api.nvim_buf_is_valid(buf) then
            vim.api.nvim_buf_delete(buf, { force = true })
        end
        on_confirm(value)
    end

    vim.keymap.set({ "n", "i" }, "<C-s>", function()
        local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        finish(table.concat(lines, "\n"))
    end, { buffer = buf, desc = "Send prompt to agent" })

    vim.keymap.set({ "n", "i" }, "<Esc>", function()
        finish(nil)
    end, { buffer = buf, desc = "Cancel prompt" })

    vim.cmd("startinsert")
end

-- on_confirm gets nil when the user cancels.
local function ask_prompt(on_confirm)
    return prompt_buffer(on_confirm)
end

-- Sends prefix, then the prompt. A cancelled prompt sends nothing.
local function submit(prefix)
    ask_prompt(function(prompt)
        if prompt == nil then
            return
        end
        local text = prompt
        if prefix and prefix ~= "" then
            text = prefix .. "\n\nPrompt: " .. prompt
        end
        -- "\r" is Enter and submits the message.
        send_text(text .. "\r")
    end)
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

M.talk_to_pi = M.talk_to_agent

return M
