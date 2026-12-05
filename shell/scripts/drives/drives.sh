#!/usr/bin/env bash
# Helper for the Drives quick settings tile. Everything goes through udisks2 (udisksctl),
# so removable drives need no root; polkit asks when something else does.
#
#   drives.sh list              lsblk JSON, "@@@", findmnt JSON (read-only mounts), "@@@",
#                               kernel names of NTFS volumes the kernel found "dirty" this boot
#   drives.sh mount <dev>       "mounted <target>" | "mounted-ro <target>" (NTFS that needs repair)
#   drives.sh unmount <dev>
#   drives.sh eject <disk>      unmount everything, lock LUKS, power off: "poweredoff" | "unmounted"
#   drives.sh unlock <dev>      interactive (terminal): unlock LUKS and mount the cleartext device
#   drives.sh repair <dev>      interactive (terminal): ntfsfix -d (needs sudo), then mount
#
# Errors are printed as "error: <Code> <message>" and "busy: app1, app2".
export LC_ALL=C

cols=NAME,KNAME,PATH,PKNAME,TYPE,SIZE,FSTYPE,FSVER,LABEL,PARTLABEL,UUID,MOUNTPOINTS,MODEL,VENDOR,TRAN,RM,HOTPLUG,RO,ROTA,FSAVAIL,FSSIZE,FSUSED

# Mount points that must never be ejected from here
system_mounts='^(/|/boot|/boot/efi|/efi|/home|/usr|/var|\[SWAP\])$'

err() { # $1 = udisksctl output
    local code msg
    code=$(grep -o 'UDisks2\.Error\.[A-Za-z]*' <<<"$1" | head -1)
    [ -z "$code" ] && code=$(grep -o 'DBus\.Error\.[A-Za-z]*' <<<"$1" | head -1)
    code=${code##*.}
    msg=$(head -1 <<<"$1" | sed 's/.*: //')
    echo "error: ${code:-Failed} $msg"
}

busy_report() { # $1 = device: which apps keep its file system busy
    local target pids names
    target=$(findmnt -n -o TARGET -S "$1" 2>/dev/null | head -1)
    [ -n "$target" ] || return 0
    pids=$(fuser -m "$target" 2>/dev/null | xargs)
    [ -n "$pids" ] || return 0
    names=$(ps -o comm= -p "${pids// /,}" 2>/dev/null | sort -u | paste -sd, | sed 's/,/, /g')
    [ -n "$names" ] && echo "busy: $names"
}

unmount_dev() {
    local out
    findmnt -n -S "$1" >/dev/null 2>&1 || return 0
    sync
    if ! out=$(udisksctl unmount -b "$1" 2>&1); then
        err "$out"
        busy_report "$1"
        return 1
    fi
}

mount_dev() {
    local out fstype
    if out=$(udisksctl mount -b "$1" 2>&1); then
        echo "mounted $(findmnt -n -o TARGET -S "$1" | head -1)"
        return 0
    fi
    # A "dirty" NTFS volume (unplugged without ejecting, or Windows fast startup) refuses rw mounts.
    # Read-only still works, and the tile offers a repair.
    fstype=$(lsblk -no FSTYPE "$1" 2>/dev/null)
    if [ "$fstype" = ntfs ] && udisksctl mount -b "$1" -o ro >/dev/null 2>&1; then
        echo "mounted-ro $(findmnt -n -o TARGET -S "$1" | head -1)"
        return 0
    fi
    err "$out"
    return 1
}

eject_disk() {
    local disk=$1 failed=0 dev type pk out
    [ -b "$disk" ] || { echo "error: NotFound $disk is gone"; return 1; }
    if lsblk -nrpo MOUNTPOINTS "$disk" | grep -qE "$system_mounts"; then
        echo "error: SystemDisk this drive holds the running system"
        return 1
    fi
    # Children first: cleartext (LUKS) devices, then partitions, then a file system on the bare disk
    while read -r dev type; do
        unmount_dev "$dev" || failed=1
    done < <(lsblk -nrpo PATH,TYPE "$disk" | tac)
    [ $failed = 0 ] || return 1
    # Lock unlocked LUKS containers (their cleartext child is a "crypt" device)
    while read -r dev type pk; do
        [ "$type" = crypt ] || continue
        if ! out=$(udisksctl lock -b "$pk" 2>&1); then
            err "$out"
            return 1
        fi
    done < <(lsblk -nrpo PATH,TYPE,PKNAME "$disk")
    sync
    if udisksctl power-off -b "$disk" >/dev/null 2>&1; then
        echo "poweredoff"
    else
        # Card readers and some bridges can't be powered off; unmounted is safe to remove anyway
        echo "unmounted"
    fi
}

unlock_dev() {
    local clear
    echo "Unlocking $1"
    udisksctl unlock -b "$1" || return 1
    clear=$(lsblk -nrpo PATH,TYPE "$1" | awk '$2 == "crypt" { print $1; exit }')
    [ -n "$clear" ] && udisksctl mount -b "$clear"
}

repair_dev() {
    if ! command -v ntfsfix >/dev/null; then
        echo "ntfsfix is missing (package ntfs-3g)."
        return 1
    fi
    echo "Repairing $1: clears the NTFS \"dirty\" flag and resets the journal."
    echo "A full check (bad sectors, lost files) still needs chkdsk /f on Windows."
    echo
    unmount_dev "$1" || return 1
    sudo ntfsfix -d "$1" && udisksctl mount -b "$1"
}

case "$1" in
    list)
        lsblk -J -b -o "$cols"
        echo "@@@"
        findmnt -J -l -o SOURCE,TARGET,OPTIONS
        echo "@@@"
        journalctl -k -b -o cat --no-pager -g 'volume is dirty' 2>/dev/null | grep -o 'ntfs3([a-z0-9]*)' | sed 's/ntfs3(\(.*\))/\1/' | sort -u
        ;;
    mount) mount_dev "$2" ;;
    unmount) unmount_dev "$2" && echo "unmounted" ;;
    eject) eject_disk "$2" ;;
    unlock) unlock_dev "$2" ;;
    repair) repair_dev "$2" ;;
    *)
        echo "usage: $0 list|mount|unmount|eject|unlock|repair [device]" >&2
        exit 2
        ;;
esac
