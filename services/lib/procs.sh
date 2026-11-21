#!/bin/sh
# The system monitor's process table, in one go (services/Processes.qml):
# `self <pid>` (the shell's own pid: whoever started this sh), `up <seconds
# since boot> <clock ticks per second>`, /proc/stat's `cpu ` line, then the
# stat line of every process the user owns.
# A process that exits mid-read is simply missing.
echo "self $PPID"
echo "up $(cut -d' ' -f1 /proc/uptime) $(getconf CLK_TCK)"
head -1 /proc/stat
find /proc -maxdepth 1 -regex '/proc/[0-9]+' -user "$(id -u)" -printf '%p/stat\0' 2>/dev/null \
    | xargs -0 awk 'FNR==1' 2>/dev/null
exit 0
