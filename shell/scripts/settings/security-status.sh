#!/usr/bin/env bash
# Read-only security status for the Security & privacy page (no root needed). key=value lines.
#   encryption=yes|no   is / or /home on a LUKS (crypt) device
#   secureboot=on|off|unsupported
#   firewall=ufw|firewalld|none
export LC_ALL=C

enc=no
for mp in / /home; do
    src="$(findmnt -no SOURCE "$mp" 2>/dev/null | head -1)"
    src="${src%%\[*}" # btrfs subvolumes show as /dev/x[/@]
    [ -b "$src" ] || continue
    lsblk -s -n -o TYPE "$src" 2>/dev/null | grep -qx crypt && enc=yes
done
echo "encryption=$enc"

var=/sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c
if [ -r "$var" ]; then
    [ "$(tail -c1 "$var" | od -An -tu1 | tr -d ' ')" = 1 ] && echo secureboot=on || echo secureboot=off
else
    echo secureboot=unsupported
fi

fw=none
for unit in ufw firewalld; do
    systemctl is-active --quiet "$unit" 2>/dev/null && { fw=$unit; break; }
done
echo "firewall=$fw"
