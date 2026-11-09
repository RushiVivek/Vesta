#!/usr/bin/env bash
# core/lead.lua against fake Hyprland configs, with a fake `hl` that prints
# what would be unbound and bound instead of doing it.
set -euo pipefail
cd "$(dirname "$0")/.."

run() { # fixture dir -> what lead.lua did
    timeout 10 lua5.5 -e '
        local function show(v)
            if type(v) ~= "table" then return tostring(v) end
            local keys = {}
            for k in pairs(v) do keys[#keys + 1] = tostring(k) end
            table.sort(keys)
            local out = {}
            for _, k in ipairs(keys) do out[#out + 1] = k .. "=" .. tostring(v[k]) end
            return table.concat(out, ",")
        end
        local function dsp(path)
            return setmetatable({}, {
                __index = function(_, k) return dsp(path == "" and k or path .. "." .. k) end,
                __call = function(_, args) return { path = path, args = args } end,
            })
        end
        hl = {
            dsp = dsp(""),
            unbind = function(keys) print("unbind " .. keys) end,
            bind = function(keys, d, opts)
                if d.path == "exec_cmd" then
                    print("bind " .. keys .. " exec " .. d.args .. (opts and " [" .. show(opts) .. "]" or ""))
                else
                    print("bind " .. keys .. " " .. d.path .. " " .. show(d.args))
                end
            end,
        }
        package.path = "'"$1"'/?.lua;'"$1"'/?/init.lua;/usr/share/lua/5.5/?.lua"
        VESTA_LEAD = { call = "CALL" }
        dofile("core/lead.lua")
    ' 2>&1
}

fail() { echo "lead_lua: FAIL: $1"; echo "$out"; exit 1; }
has() { grep -qF -- "$1" <<<"$out" || fail "missing: $1"; }
hasnt() { ! grep -qF -- "$1" <<<"$out" || fail "unexpected: $1"; }

out="$(run tests/lead_fixture)" || fail "lead.lua failed"
has "unbind SUPER + 1"
has "bind SUPER + 1 exec test \"\$(CALL focus '1')\" = ok || hyprctl dispatch 'hl.dsp.focus({ workspace = \"1\" })'"
has "bind SUPER + U exec test \"\$(CALL focus 'e+1')\" = ok || hyprctl dispatch 'hl.dsp.focus({ workspace = \"e+1\" })' [repeating=true]"
has "bind SUPER + SHIFT + 1 exec test \"\$(CALL move '1')\" = ok || hyprctl dispatch 'hl.dsp.window.move({ workspace = \"1\" })'"
hasnt "SUPER + SHIFT + 2"
hasnt "SUPER + S "
hasnt "mouse_down"
hasnt "F1"
hasnt "F2"
[[ "$(grep -c "^unbind SUPER + CTRL + down" <<<"$out")" == 1 ]] || fail "SUPER + CTRL + down unbound once"
has "bind SUPER + CTRL + down focus monitor=d"
has "bind SUPER + CTRL + down exec test \"\$(CALL move 'e+1')\" = ok"
has "bind SUPER + N exec test \"\$(CALL focus 'it'\''s mine')\" = ok || hyprctl dispatch 'hl.dsp.focus({ workspace = \"it'\''s mine\" })'"
# Hyprland's exec reads a leading [ … ] as window rules and drops it.
hasnt " exec ["
hasnt "SUPER + Q"
hasnt "SUPER + 3"
hasnt "SUPER + 4"
has "bind SUPER + 5 exec test \"\$(CALL focus '5')\" = ok"
has "bind SUPER + 6 exec test \"\$(CALL focus '6')\" = ok"

out="$(run tests/lead_fixture_error)" || fail "lead.lua failed on a config error"
has "bind SUPER + 1 exec test \"\$(CALL focus '1')\" = ok"
hasnt "SUPER + 2"

out="$(run tests/lead_fixture_loop)" || fail "loop fixture didn't return"
has "bind SUPER + 1 exec test \"\$(CALL focus '1')\" = ok"

out="$(run tests/lead_fixture_retry)" || fail "retry fixture didn't return"
has "bind SUPER + 1 exec"

echo "lead_lua: ok"
