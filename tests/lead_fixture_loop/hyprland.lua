-- Loops that only happen because the sandbox's hl answers nothing: waiting
-- for a monitor, and walking a stub as if it were a list.
hl.bind("SUPER + 1", hl.dsp.focus({ workspace = "1" }))
for _, n in ipairs(hl.notification) do end
while hl.get_active_monitor() == nil do end
