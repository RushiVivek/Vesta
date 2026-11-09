-- Retrying an hl call under pcall: the sandbox's guard must still stop it.
hl.bind("SUPER + 1", hl.dsp.focus({ workspace = "1" }))
local ok
repeat ok = pcall(function() return hl.get_active_monitor().name end) until ok
