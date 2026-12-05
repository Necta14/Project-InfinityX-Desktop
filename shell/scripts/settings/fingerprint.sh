#!/usr/bin/env bash
# Fingerprint helper for the Settings app (fprintd). Parsed by modules/settings/FingerprintConfig.qml.
#   info                 sensor, enrolled fingers and where fingerprint auth is used (key=value lines)
#   enroll <finger>      streams fprintd-enroll output, line by line
#   verify <finger|any>  streams fprintd-verify output, line by line
#   delete <finger>      deletes one fingerprint
#   delete-all           deletes every fingerprint of the current user
#   pam-polkit on|off    fingerprint in authentication dialogs (/etc/pam.d/polkit-1, uses sudo; run in a terminal)
# Enrolling and deleting need the polkit "enroll" permission (password once, kept a few minutes).
export LC_ALL=C
user="$(id -un)"
fingers="left-thumb left-index-finger left-middle-finger left-ring-finger left-little-finger right-thumb right-index-finger right-middle-finger right-ring-finger right-little-finger"

valid_finger() {
    local f
    for f in $fingers; do [ "$f" = "$1" ] && return 0; done
    return 1
}

# Does PAM service $1 use pam_fprintd (directly or through include/substack)? /etc overrides /usr/lib.
pam_uses_fprintd() {
    local svc="$1" depth="${2:-0}" file inc
    [ "$depth" -gt 4 ] && return 1
    if [ -f "/etc/pam.d/$svc" ]; then file="/etc/pam.d/$svc"
    elif [ -f "/usr/lib/pam.d/$svc" ]; then file="/usr/lib/pam.d/$svc"
    else return 2; fi
    grep -qE '^[[:space:]]*-?auth[[:space:]].*pam_fprintd\.so' "$file" && return 0
    for inc in $(grep -E '^[[:space:]]*-?auth[[:space:]]+(include|substack)[[:space:]]' "$file" | awk '{print $3}'); do
        pam_uses_fprintd "$inc" $((depth + 1)) && return 0
    done
    return 1
}

pam_state() {
    pam_uses_fprintd "$1"
    case $? in 0) echo on ;; 2) echo missing ;; *) echo off ;; esac
}

case "$1" in
info)
    list="$(fprintd-list "$user" 2>&1)"
    path="$(sed -n 's/^Device at //p' <<<"$list" | head -1)"
    if [ -z "$path" ]; then
        echo "available=0"
        grep -qi "No devices" <<<"$list" && echo "reason=nodevice" || echo "reason=noservice"
    else
        echo "available=1"
        echo "path=$path"
        # "Fingerprints for user U on NAME (TYPE):" or "User U has no fingers enrolled for NAME."
        header="$(grep -m1 -E '^Fingerprints for user ' <<<"$list")"
        if [ -n "$header" ]; then
            name="$(sed -E 's/^Fingerprints for user .* on (.*) \(([a-z]+)\):$/\1/' <<<"$header")"
            scan="$(sed -E 's/^Fingerprints for user .* on (.*) \(([a-z]+)\):$/\2/' <<<"$header")"
        else
            name="$(sed -nE 's/^User .* has no fingers enrolled for (.*)\.$/\1/p' <<<"$list" | head -1)"
            scan="$(busctl --system get-property net.reactivated.Fprint "$path" net.reactivated.Fprint.Device scan-type 2>/dev/null | sed -E 's/^s "(.*)"$/\1/')"
        fi
        echo "name=$name"
        echo "scanType=$scan"
        sed -nE 's/^ - #[0-9]+: ([a-z-]+)$/finger=\1/p' <<<"$list"
        stages="$(busctl --system get-property net.reactivated.Fprint "$path" net.reactivated.Fprint.Device num-enroll-stages 2>/dev/null | awk '{print $2}')"
        echo "stages=${stages:-0}"
        # The USB sensor, matched by the vendor in the device name (fallback: known sensor vendors)
        vendor="${name%% *}"
        usb="$(lsusb 2>/dev/null | grep -i -m1 -- "$vendor")"
        [ -z "$usb" ] && usb="$(lsusb 2>/dev/null | grep -iE -m1 'fingerprint|goodix|elan|validity|egis|upek|authentec|focal|synaptics')"
        [ -n "$usb" ] && echo "usb=$(sed -E 's/^Bus [0-9]+ Device [0-9]+: ID //' <<<"$usb")"
    fi
    echo "fprintd=$(pacman -Q fprintd 2>/dev/null | awk '{print $2}')"
    echo "libfprint=$(pacman -Q libfprint 2>/dev/null | awk '{print $2}')"
    echo "service=$(systemctl is-active fprintd 2>/dev/null)"
    echo "pam.sudo=$(pam_state sudo)"
    echo "pam.polkit=$(pam_state polkit-1)"
    echo "pam.login=$(pam_state plasmalogin)"
    echo "pam.su=$(pam_state su)"
    ;;
enroll)
    valid_finger "$2" || { echo "Invalid finger: $2"; exit 2; }
    exec stdbuf -oL -eL fprintd-enroll -f "$2" "$user" 2>&1
    ;;
verify)
    [ "$2" = any ] || valid_finger "$2" || { echo "Invalid finger: $2"; exit 2; }
    exec stdbuf -oL -eL fprintd-verify -f "$2" "$user" 2>&1
    ;;
delete)
    valid_finger "$2" || { echo "Invalid finger: $2"; exit 2; }
    exec fprintd-delete "$user" -f "$2" 2>&1
    ;;
delete-all)
    exec fprintd-delete "$user" 2>&1
    ;;
pam-polkit)
    etc=/etc/pam.d/polkit-1
    vendor=/usr/lib/pam.d/polkit-1
    # Fingerprint first; after 10 s or 3 failed tries PAM moves on to the password
    line='auth       sufficient   pam_fprintd.so max-tries=3 timeout=10'
    tmp=$(mktemp)
    if [ -f "$etc" ]; then cp "$etc" "$tmp"
    elif [ -f "$vendor" ]; then cp "$vendor" "$tmp"
    else echo "No polkit-1 PAM file found."; exit 1
    fi
    case "$2" in
    on)
        if grep -qE '^[[:space:]]*-?auth[[:space:]].*pam_fprintd\.so' "$tmp"; then echo "Already on."; rm -f "$tmp"; exit 0; fi
        awk -v l="$line" '!done && /^[[:space:]]*-?auth[[:space:]]/ { print l; done = 1 } { print }' "$tmp" > "$tmp.new"
        ;;
    off)
        grep -vE '^[[:space:]]*-?auth[[:space:]].*pam_fprintd\.so' "$tmp" > "$tmp.new"
        ;;
    *)
        echo "Usage: $0 pam-polkit on|off"; rm -f "$tmp"; exit 2
        ;;
    esac
    echo "New $etc:"
    echo
    sed 's/^/    /' "$tmp.new"
    echo
    [ -f "$etc" ] && { sudo cp -a "$etc" "$etc.bak-ii" || { rm -f "$tmp" "$tmp.new"; exit 1; }; }
    if [ "$2" = off ] && [ -f "$vendor" ] && cmp -s "$tmp.new" "$vendor"; then
        # Same as the distribution's file again: drop the override
        sudo rm -f "$etc"
    else
        sudo install -m 644 "$tmp.new" "$etc"
    fi
    rc=$?
    rm -f "$tmp" "$tmp.new"
    exit $rc
    ;;
*)
    echo "Usage: $0 info | enroll <finger> | verify <finger|any> | delete <finger> | delete-all | pam-polkit on|off" >&2
    exit 2
    ;;
esac
