-- Neovim-side `rex` table, backed by the `rex` CLI.
-- Rex injects `rex` only into its own Lua VM, so calls here spawn a process.
local M = {}

local bin = vim.env.REX_BIN or "rex"
local block_id = vim.env.REX_BLOCK

local cached_session_id

-- Rex stopped setting REX_SESSION, so ask the CLI which session holds our block.
local function session_id()
    if cached_session_id then
        return cached_session_id
    end
    local env = vim.env.REX_SESSION
    if env and env:find("^session:") then
        cached_session_id = env
        return cached_session_id
    end
    if not block_id or block_id == "" then
        return nil
    end
    local ok, proc = pcall(vim.system, { bin, "block", "inspect", block_id, "--json" }, { text = true })
    if not ok then
        return nil
    end
    local res = proc:wait(10000)
    if res.code ~= 0 then
        return nil
    end
    local good, decoded = pcall(vim.json.decode, res.stdout or "")
    if not good or type(decoded) ~= "table" or type(decoded.session_id) ~= "string" then
        return nil
    end
    cached_session_id = decoded.session_id
    return cached_session_id
end

local function invoke(method, args)
    local cmd = { bin, "api", "call" }
    local sid = session_id()
    if sid then
        vim.list_extend(cmd, { "-s", sid })
    end
    vim.list_extend(cmd, { method, vim.json.encode(args or {}) })

    local ok, proc = pcall(vim.system, cmd, { text = true })
    if not ok then
        return nil, "vim.system failed"
    end
    local res = proc:wait(10000)
    if res.code ~= 0 then
        return nil, vim.trim(res.stderr)
    end
    local good, decoded = pcall(vim.json.decode, res.stdout)
    if not good then
        return nil, "bad JSON: " .. res.stdout
    end
    return decoded
end

function M.call(method, args)
    return invoke(method, args)
end

M.session = setmetatable({}, {
    __index = function(_, name)
        return function(args)
            local a = vim.deepcopy(args or {})
            if a.session_id == nil then
                a.session_id = session_id()
            end
            return invoke("session." .. name, a)
        end
    end,
})

M.block = {
    call = function(creator, method, args)
        local a = vim.deepcopy(args or {})
        local id = a.block_id or block_id
        a.block_id = nil
        -- An empty Lua table encodes as [], which the server rejects.
        if next(a) == nil then
            a = vim.empty_dict()
        end
        return invoke(creator .. "." .. method, { block_id = id, args = a })
    end,
}

return M
