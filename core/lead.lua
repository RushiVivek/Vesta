-- Reroutes the user's workspace binds through the shell, so a mode can play
-- its switch animation first (ModeDef.workspaceSwitch). Run inside Hyprland
-- with `hyprctl eval` (see leadLua in core/lib/lead.js), after
-- VESTA_LEAD = { call = "<qs ... ipc call workspace go>" }.
--
-- Why it reads the config itself: Hyprland's dispatchers are opaque, and
-- `hyprctl binds` only says "HL.Dispatcher(focus)", not where to. So the
-- user's own config is run again here in a sandbox, against a fake `hl` that
-- only writes down the binds; nothing in it can touch Hyprland. Then each
-- key with a workspace bind is unbound and bound again, the workspace bind
-- now asking the shell (or, if the shell isn't running, Hyprland directly).
-- The config files are only read, never written; a reload brings the
-- user's binds back.

local call = VESTA_LEAD and VESTA_LEAD.call
if type(call) ~= "string" then
    print("vesta lead: VESTA_LEAD.call missing, nothing rerouted")
    return
end

-- Hyprland puts the config directory first in package.path.
local dir = (package.path:match("^([^;]-)/%?%.lua") or "")
if dir == "" then
    print("vesta lead: config directory not found in package.path")
    return
end

-- ── Reading the config in a sandbox ──

local records = {} -- { norm, keys, d, opts, submap }
local inSubmap = false

-- "SUPER+ctrl + down" and "CTRL + SUPER + down" are the same key.
local function norm(keys)
    local parts = {}
    for p in tostring(keys):gmatch("[^+]+") do
        parts[#parts + 1] = p:match("^%s*(.-)%s*$"):upper()
    end
    local key = table.remove(parts)
    table.sort(parts)
    parts[#parts + 1] = key or ""
    return table.concat(parts, "+")
end

-- A config can loop on what the fake hl answers (waiting for a monitor that
-- never comes). Hyprland's Lua has no debug.sethook to stop a runaway loop,
-- so every call into the fake counts, and reading stops after too many.
-- (A loop that never calls hl would hang Hyprland's own load just the same.)
local calls = 0
-- A unique error, re-raised through the config's own pcall (see env below),
-- so a config retrying under pcall can't swallow it and loop on.
local GUARD = setmetatable({}, { __tostring = function() return "reading the config took too long" end })
local function count()
    calls = calls + 1
    if calls > 100000 then
        error(GUARD, 0)
    end
end
local function passGuard(ok, err, ...)
    if not ok and err == GUARD then
        error(GUARD, 0)
    end
    return ok, err, ...
end
local function safePcall(f, ...)
    return passGuard(pcall(f, ...))
end
local function safeXpcall(f, handler, ...)
    return passGuard(xpcall(f, function(e)
        if e == GUARD then return GUARD end
        return handler(e)
    end, ...))
end

-- hl.dsp.window.move(args) -> { path = "window.move", args = args }
local DSP = {}
local function dsp(path)
    return setmetatable({}, {
        __index = function(_, k) count(); return dsp(path == "" and k or path .. "." .. k) end,
        __call = function(_, args) count(); return { [DSP] = true, path = path, args = args } end,
    })
end

-- Anything else the config calls does nothing and returns nothing. Number
-- keys are nil, so ipairs over it ends at once.
local noop
noop = setmetatable({}, {
    __index = function(_, k)
        if type(k) == "number" then return nil end
        count()
        return noop
    end,
    __call = function() count(); return nil end,
})

local fake = setmetatable({
    dsp = dsp(""),
    bind = function(keys, d, opts)
        count()
        records[#records + 1] = { norm = norm(keys), keys = keys, d = d, opts = opts, submap = inSubmap }
    end,
    unbind = function(keys)
        local n = norm(keys)
        for i = #records, 1, -1 do
            if records[i].norm == n and not records[i].submap then
                table.remove(records, i)
            end
        end
    end,
    -- Binds made inside a submap belong to it; they're written down only so
    -- their keys are left alone.
    define_submap = function(...)
        for _, a in ipairs({ ... }) do
            if type(a) == "function" then
                inSubmap = true
                local ok, err = pcall(a)
                inSubmap = false
                if not ok and err == GUARD then
                    error(GUARD, 0)
                end
            end
        end
    end,
}, { __index = function() count(); return noop end })

local env = {
    string = string, table = table, math = math, utf8 = utf8,
    pairs = pairs, ipairs = ipairs, next = next, select = select, type = type,
    tostring = tostring, tonumber = tonumber, pcall = safePcall, xpcall = safeXpcall,
    error = error, assert = assert, unpack = table.unpack,
    setmetatable = setmetatable, getmetatable = getmetatable,
    rawget = rawget, rawset = rawset, rawequal = rawequal, rawlen = rawlen,
    print = function() end,
    os = { getenv = os.getenv, time = os.time, date = os.date, clock = os.clock },
    hl = fake,
}
env._G = env

local loaded = {}
local function shq(s)
    return "'" .. (s:gsub("'", "'\\''")) .. "'"
end

-- Hyprland's require: "a.b" is <dir>/a/b.lua or <dir>/a/b/init.lua, a
-- leading "./" is the config dir, and "./a/*" loads every .lua in a/ in
-- name order.
env.require = function(name)
    count()
    name = tostring(name):gsub("^%./", "")
    if loaded[name] ~= nil then
        return loaded[name]
    end
    local folder = name:match("^(.-)/%*$")
    if folder then
        local list = io.popen("ls -1 " .. shq(dir .. "/" .. folder) .. " 2>/dev/null")
        local files = {}
        for line in (list and list:read("a") or ""):gmatch("[^\n]+") do
            if line:match("%.lua$") then files[#files + 1] = line end
        end
        if list then list:close() end
        table.sort(files)
        for _, f in ipairs(files) do
            env.require(folder .. "/" .. f:gsub("%.lua$", ""))
        end
        loaded[name] = true
        return true
    end
    local base = dir .. "/" .. (name:find("/", 1, true) and name or name:gsub("%.", "/"))
    for _, path in ipairs({ base .. ".lua", base .. "/init.lua" }) do
        local f = io.open(path, "r")
        if f then
            f:close()
            local chunk = assert(loadfile(path, "t", env))
            local result = chunk()
            loaded[name] = result == nil and true or result
            return loaded[name]
        end
    end
    error("module '" .. name .. "' not found under " .. dir)
end

-- Whatever was written down before an error or the stop is still used.
local ok, err = pcall(function()
    local chunk = assert(loadfile(dir .. "/hyprland.lua", "t", env))
    chunk()
end)
if not ok then
    print("vesta lead: stopped reading the config early: " .. tostring(err))
end

-- ── Deciding what to reroute ──

local function plain(v)
    local t = type(v)
    return t == "string" or t == "number" or t == "boolean" or v == nil
end

local function plainArgs(args)
    if type(args) ~= "table" then
        return plain(args)
    end
    for k, v in pairs(args) do
        if type(k) ~= "string" or not plain(v) then
            return false
        end
    end
    return true
end

local function wsText(ws)
    if math.type(ws) == "integer" or (type(ws) == "number" and ws == math.floor(ws)) then
        return string.format("%d", ws)
    end
    return tostring(ws)
end

-- "focus" / "move" for a workspace switch, nil for anything else.
local function switchKind(r)
    local d, a = r.d, r.d.args
    if type(a) ~= "table" or (type(a.workspace) ~= "string" and type(a.workspace) ~= "number") then
        return nil
    end
    if wsText(a.workspace):match("^special") then
        return nil
    end
    local extra = {}
    for k in pairs(a) do
        if k ~= "workspace" then extra[k] = true end
    end
    if d.path == "focus" and next(extra) == nil then
        return "focus"
    end
    -- Taking the window along and following it: the view travels too. A
    -- move with follow = false only sends the window away.
    if d.path == "window.move" and a.window == nil and a.follow ~= false then
        extra.follow = nil
        if next(extra) == nil then
            return "move"
        end
    end
    return nil
end

-- Leave the key alone if we can't bind its other binds again exactly.
local function replayable(r)
    if type(r.d) ~= "table" or not r.d[DSP] or not plainArgs(r.d.args) then
        return false
    end
    local mouse = r.norm:find("MOUSE", 1, true) or (type(r.opts) == "table" and r.opts.mouse)
    return not mouse and (r.opts == nil or plainArgs(r.opts))
end

local groups, order = {}, {}
for _, r in ipairs(records) do
    local g = groups[r.norm]
    if not g then
        g = { list = {}, keep = false, switches = 0 }
        groups[r.norm] = g
        order[#order + 1] = r.norm
    end
    if r.submap or not replayable(r) then
        g.keep = true
    else
        r.kind = switchKind(r)
        if r.kind then g.switches = g.switches + 1 end
    end
    g.list[#g.list + 1] = r
end

local function luaString(s)
    return '"' .. (s:gsub("\\", "\\\\"):gsub('"', '\\"')) .. '"'
end

local function command(r)
    local ws = wsText(r.d.args.workspace)
    local dispatch = (r.kind == "focus" and "hl.dsp.focus" or "hl.dsp.window.move")
        .. "({ workspace = " .. luaString(ws) .. " })"
    -- qs exits 0 even when Vesta runs without the handler, so the answer
    -- decides: anything but "ok" switches through Hyprland directly.
    -- `test`, not `[ … ]`: Hyprland's exec reads a leading [ … ] as window
    -- rules and drops it.
    return 'test "$(' .. call .. " " .. r.kind .. " " .. shq(ws) .. ')" = ok || hyprctl dispatch ' .. shq(dispatch)
end

-- ── Rerouting ──

local rerouted = 0
for _, n in ipairs(order) do
    local g = groups[n]
    if not g.keep and g.switches > 0 then
        local done, why = pcall(function()
            hl.unbind(g.list[1].keys)
            for _, r in ipairs(g.list) do
                if r.kind then
                    hl.bind(r.keys, hl.dsp.exec_cmd(command(r)), r.opts)
                else
                    local f = hl.dsp
                    for part in r.d.path:gmatch("[^.]+") do f = f[part] end
                    hl.bind(r.keys, f(r.d.args), r.opts)
                end
            end
        end)
        if done then
            rerouted = rerouted + 1
        else
            print("vesta lead: couldn't reroute " .. tostring(g.list[1].keys) .. ": " .. tostring(why))
        end
    end
end
print("vesta lead: rerouted " .. rerouted .. " keys")
