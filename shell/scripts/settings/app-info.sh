#!/usr/bin/env bash
# Prints JSON info about the package that provides a desktop entry, for the Settings app.
# Usage: app-info.sh <desktop-entry-id>
# Output: {"source":"pacman|aur|flatpak|local|unknown","package":"","version":"","size":"","path":""}
export LC_ALL=C
id="$1"
[ -z "$id" ] && exit 2

path=""
for dir in "$HOME/.local/share/applications" /usr/local/share/applications /usr/share/applications \
           /var/lib/flatpak/exports/share/applications "$HOME/.local/share/flatpak/exports/share/applications"; do
    if [ -f "$dir/$id.desktop" ]; then
        path="$dir/$id.desktop"
        break
    fi
done

json_escape() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }
emit() {
    printf '{"source":"%s","package":"%s","version":"%s","size":"%s","path":"%s"}\n' \
        "$1" "$(json_escape "$2")" "$(json_escape "$3")" "$(json_escape "$4")" "$(json_escape "$path")"
}

# Flatpak app (desktop id == app id)
if command -v flatpak >/dev/null && flatpak info "$id" >/dev/null 2>&1; then
    info=$(flatpak info "$id")
    version=$(awk -F': *' '/^ *Version:/{print $2; exit}' <<<"$info")
    size=$(awk -F': *' '/^ *Installed( Size)?:/{print $2; exit}' <<<"$info" | tr -d '\302\240' | sed 's/ MB$//; s/M$/ MB/')
    emit flatpak "$id" "$version" "$size"
    exit 0
fi

# Package from the repos or the AUR (a user override in ~/.local still belongs to the system package)
owner_path="$path"
if [[ "$path" == "$HOME"/* ]]; then
    for dir in /usr/local/share/applications /usr/share/applications; do
        [ -f "$dir/$id.desktop" ] && owner_path="$dir/$id.desktop" && break
    done
fi
if [ -n "$owner_path" ] && pkg=$(pacman -Qqo "$owner_path" 2>/dev/null); then
    version=$(pacman -Q "$pkg" | awk '{print $2}')
    size=$(pacman -Qi "$pkg" | awk -F': *' '/^Installed Size/{print $2; exit}')
    if pacman -Qqm "$pkg" >/dev/null 2>&1; then source=aur; else source=pacman; fi
    emit "$source" "$pkg" "$version" "$size"
    exit 0
fi

if [[ "$path" == "$HOME"/* ]]; then
    emit local "" "" ""
else
    emit unknown "" "" ""
fi
