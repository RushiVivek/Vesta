#!/bin/sh
# The Hardware page's sensor readings, one per line (parsed by
# lib/hardware.js). Never runs nvidia-smi: it only reports whether the
# NVIDIA card is asleep, which reading sysfs doesn't change.
for d in /sys/class/hwmon/hwmon*; do
    name=$(cat "$d/name" 2>/dev/null) || continue
    for f in "$d"/temp*_input "$d"/fan*_input; do
        [ -r "$f" ] || continue
        v=$(cat "$f" 2>/dev/null) && echo "hwmon $name ${f##*/} $v"
    done
done
gpu=none
for d in /sys/bus/pci/devices/*; do
    [ "$(cat "$d/vendor" 2>/dev/null)" = 0x10de ] || continue
    case "$(cat "$d/class" 2>/dev/null)" in
        0x03*) gpu=$(cat "$d/power/runtime_status" 2>/dev/null || echo active); break ;;
    esac
done
echo "gpu $gpu"
df -k --output=source,target,used,size -t ext4 -t btrfs -t xfs -t f2fs -t bcachefs 2>/dev/null \
    | tail -n +2 | while read -r src mnt used size; do echo "df $src $mnt $used $size"; done
exit 0
