#!/usr/bin/env bash
# Shared helpers for install.sh and uninstall.sh. Source it, do not run it.
#
# The caller must set before sourcing:  DRY_RUN (0/1)  ASSUME_YES (0/1)  HOME_DIR (absolute path)
#
# Manifest (tab separated, one record per line, "-" for an empty field):
#   run          <id>      <date>
#   placed       <path>    <sha256>          a file the installer wrote
#   placed-dir   <path>    <tree-hash>       a directory tree the installer copied
#   created-dir  <path>    -                 a directory the installer created
#   backup       <orig>    <backup>   <kind> state before the first install (kind: file|dir|link)
#   replaced     <orig>    <backup>   <kind> an earlier version of a file the installer placed itself
#   venv         <path>    -
#   service      <name>    -                 a systemd user service that was enabled
#   system       <note>    -                 a system change the installer cannot undo by itself
#   sysfile      <path>    <sha256>          a file outside the home that was installed with sudo (session entry)
#   decision     <key>     <value>           a choice made for this system (hypr-mode, profile-dir, ...)

# shellcheck disable=SC2034  # variables are used by the scripts that source this file

CONFIG_HOME="$HOME_DIR/.config"
DATA_HOME="$HOME_DIR/.local/share"
STATE_HOME="$HOME_DIR/.local/state"
STATE_DIR="$STATE_HOME/infinityx-desktop"
MANIFEST="$STATE_DIR/manifest"
BACKUP_ROOT="$STATE_DIR/backups"
RUN_ID="$(date +%Y%m%d-%H%M%S)-$$"
BACKUP_DIR="$BACKUP_ROOT/$RUN_ID"

declare -A PLACED=()          # path -> sha of what an earlier run placed
declare -A BACKED_THIS_RUN=() # path -> 1 once backed up during this run
BACKUP_USED=0
COUNT_PLACED=0
COUNT_UNCHANGED=0
COUNT_KEPT=0
COUNT_BACKED=0

if [ -t 1 ]; then
    C_BOLD=$'\033[1m'; C_YEL=$'\033[33m'; C_RED=$'\033[31m'; C_GRN=$'\033[32m'; C_DIM=$'\033[2m'; C_OFF=$'\033[0m'
else
    C_BOLD=""; C_YEL=""; C_RED=""; C_GRN=""; C_DIM=""; C_OFF=""
fi

info()  { printf '%s\n' "$*"; }
note()  { printf '%s  %s%s\n' "$C_DIM" "$*" "$C_OFF"; }
ok()    { printf '%s  ok%s %s\n' "$C_GRN" "$C_OFF" "$*"; }
warn()  { printf '%swarning:%s %s\n' "$C_YEL" "$C_OFF" "$*" >&2; }
err()   { printf '%serror:%s %s\n' "$C_RED" "$C_OFF" "$*" >&2; }
die()   { err "$*"; exit 1; }
step()  { printf '\n%s== %s ==%s\n' "$C_BOLD" "$*" "$C_OFF"; }
dry()   { printf '  [dry-run] %s\n' "$*"; }

# ask "question" default(y|n)  ->  returns 0 for yes. With --yes the default is taken.
ask() {
    local q=$1 def=${2:-n} hint ans
    if [ "$def" = y ]; then hint="[Y/n]"; else hint="[y/N]"; fi
    if [ "$ASSUME_YES" -eq 1 ]; then
        printf '%s %s -> %s (--yes)\n' "$q" "$hint" "$([ "$def" = y ] && echo yes || echo no)"
        [ "$def" = y ]
        return
    fi
    printf '%s %s ' "$q" "$hint"
    ans=""
    read -r ans || ans=""
    [ -z "$ans" ] && ans=$def
    case "$ans" in [yY]|[yY][eE][sS]) return 0 ;; *) return 1 ;; esac
}

# ask_choice <question> <default-letter> <letter:label>...  -> sets CHOICE to the chosen letter.
# With --yes the default is taken. Anything that is not one of the letters asks again (EOF = default).
ask_choice() {
    local q=$1 def=$2 opt ans letters="" ; shift 2
    CHOICE=""
    printf '%s\n' "$q"
    for opt in "$@"; do
        printf '   %s) %s\n' "${opt%%:*}" "${opt#*:}"
        letters+="${opt%%:*}"
    done
    if [ "$ASSUME_YES" -eq 1 ]; then
        printf '   -> %s (--yes, the default)\n' "$def"
        CHOICE=$def
        return 0
    fi
    while :; do
        printf 'Your choice [%s] (default %s): ' "$letters" "$def"
        ans=""
        read -r ans || ans=""
        [ -z "$ans" ] && ans=$def
        ans=$(printf '%s' "$ans" | tr 'A-Z' 'a-z')
        case "$letters" in *"$ans"*) if [ "${#ans}" -eq 1 ]; then CHOICE=$ans; return 0; fi ;; esac
        echo "   please type one of: $letters"
    done
}

# Show a command (shell-quoted) exactly as it will run.
show_cmd() {
    local a out=""
    for a in "$@"; do out+=" $(printf '%q' "$a")"; done
    printf '  $%s\n' "$out"
}

sha_of() { sha256sum -- "$1" | cut -d' ' -f1; }

tree_hash() {
    # hash of names + contents of every regular file under $1
    ( cd -- "$1" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum | sha256sum | cut -d' ' -f1 )
}

rel_to_home() {
    case "$1" in
        "$HOME_DIR"/*) printf '%s' "${1#"$HOME_DIR"/}" ;;
        *) printf '%s' "${1#/}" ;;
    esac
}

manifest_add() {
    # manifest_add type f1 [f2] [f3]
    [ "$DRY_RUN" -eq 1 ] && return 0
    mkdir -p -- "$STATE_DIR"
    printf '%s\t%s\t%s\t%s\n' "$1" "${2:--}" "${3:--}" "${4:--}" >> "$MANIFEST"
}

load_manifest() {
    PLACED=()
    [ -f "$MANIFEST" ] || return 0
    local t a b c
    while IFS=$'\t' read -r t a b c; do
        case "$t" in
            placed|placed-dir) PLACED["$a"]=$b ;;
            *) : ;;
        esac
    done < "$MANIFEST"
}

# make_dir <dir>: mkdir -p, recording every directory that did not exist before.
make_dir() {
    local d=$1 missing=() p
    [ -d "$d" ] && return 0
    p=$d
    while [ -n "$p" ] && [ "$p" != "/" ] && [ ! -e "$p" ]; do
        missing+=("$p")
        p=$(dirname -- "$p")
    done
    if [ "$DRY_RUN" -eq 1 ]; then
        return 0
    fi
    mkdir -p -- "$d"
    local i
    for (( i=${#missing[@]}-1; i>=0; i-- )); do
        manifest_add created-dir "${missing[$i]}"
    done
}

# backup_item <path>: save what is there before it is overwritten or moved away.
#   files are copied (the caller then overwrites them); directories and symlinks are moved.
# Returns 0 when something was saved or nothing existed.
backup_item() {
    local orig=$1 rel dest kind tag
    if [ ! -e "$orig" ] && [ ! -L "$orig" ]; then return 0; fi
    if [ -n "${BACKED_THIS_RUN[$orig]:-}" ]; then return 0; fi
    rel=$(rel_to_home "$orig")
    dest="$BACKUP_DIR/$rel"
    if [ -L "$orig" ]; then kind=link
    elif [ -d "$orig" ]; then kind=dir
    else kind=file; fi
    if [ -n "${PLACED[$orig]:-}" ]; then tag=replaced; else tag=backup; fi
    if [ "$DRY_RUN" -eq 1 ]; then
        dry "back up ($kind) $orig -> $dest"
        BACKED_THIS_RUN["$orig"]=1
        return 0
    fi
    mkdir -p -- "$(dirname -- "$dest")"
    if [ "$kind" = file ]; then
        cp -a -- "$orig" "$dest"
    else
        mv -- "$orig" "$dest"
    fi
    manifest_add "$tag" "$orig" "$dest" "$kind"
    BACKED_THIS_RUN["$orig"]=1
    BACKUP_USED=1
    COUNT_BACKED=$((COUNT_BACKED + 1))
    note "backup: $orig -> $dest"
}

# place_file <src> <dst> [keep]
#   keep: do not touch an existing destination (user-owned or generated files).
place_file() {
    local src=$1 dst=$2 policy=${3:-always}
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        if [ "$policy" = keep ]; then
            COUNT_KEPT=$((COUNT_KEPT + 1))
            note "kept existing: $dst"
            return 0
        fi
        if [ ! -L "$dst" ] && [ -f "$dst" ] && cmp -s -- "$src" "$dst" && [ -n "${PLACED[$dst]:-}" ]; then
            COUNT_UNCHANGED=$((COUNT_UNCHANGED + 1))
            return 0
        fi
        backup_item "$dst"
    fi
    if [ "$DRY_RUN" -eq 1 ]; then
        dry "copy $src -> $dst"
        return 0
    fi
    make_dir "$(dirname -- "$dst")"
    # A symlink left at the destination (only possible for files we are about to replace) is removed first
    # so the copy does not write through it; its target was saved by backup_item above.
    [ -L "$dst" ] && rm -f -- "$dst"
    cp --preserve=mode -- "$src" "$dst"
    manifest_add placed "$dst" "$(sha_of "$dst")"
    PLACED["$dst"]=$(sha_of "$dst")
    BACKED_THIS_RUN["$dst"]=1
    COUNT_PLACED=$((COUNT_PLACED + 1))
}

# place_tree <srcdir> <dstdir> [policy-function]
#   policy-function receives the path relative to srcdir and prints "keep", "always" or "skip".
place_tree() {
    local src=$1 dst=$2 pf=${3:-} f rel pol
    while IFS= read -r -d '' f; do
        rel=${f#"$src"/}
        pol=always
        if [ -n "$pf" ]; then pol=$("$pf" "$rel"); fi
        if [ "$pol" = skip ]; then continue; fi
        place_file "$f" "$dst/$rel" "$pol"
    done < <(find "$src" -type f -print0 | LC_ALL=C sort -z)
}

# place_content <dst> <content> [keep]: like place_file for a generated text.
place_content() {
    local dst=$1 content=$2 policy=${3:-always} tmp
    tmp=$(mktemp)
    printf '%s\n' "$content" > "$tmp"
    chmod 644 -- "$tmp"
    place_file "$tmp" "$dst" "$policy"
    rm -f -- "$tmp"
}

# set_block <file> <name> <content>: add or replace a marked block at the end of a file.
set_block() {
    local file=$1 name=$2 content=$3 begin end tmp="" existed=1
    begin="-- BEGIN infinityx-installer: $name"
    end="-- END infinityx-installer: $name"
    if [ "$DRY_RUN" -eq 1 ]; then
        dry "write block '$name' at the end of $file"
        return 0
    fi
    make_dir "$(dirname -- "$file")"
    local new
    new=$(mktemp)
    if [ -e "$file" ]; then
        awk -v b="$begin" -v e="$end" '$0==b{skip=1;next} $0==e{skip=0;next} !skip' "$file" > "$new"
    else
        existed=0
    fi
    printf '%s\n%s\n%s\n' "$begin" "$content" "$end" >> "$new"
    if [ "$existed" -eq 1 ] && cmp -s -- "$new" "$file"; then
        rm -f -- "$new"
        COUNT_UNCHANGED=$((COUNT_UNCHANGED + 1))
        return 0
    fi
    if [ "$existed" -eq 1 ]; then backup_item "$file"; fi
    cat -- "$new" > "$file"
    rm -f -- "$new"
    tmp=""
    manifest_add placed "$file" "$(sha_of "$file")"
    PLACED["$file"]=$(sha_of "$file")
    BACKED_THIS_RUN["$file"]=1
    [ "$existed" -eq 0 ] && COUNT_PLACED=$((COUNT_PLACED + 1))
    return 0
}

# place_dir <srcdir> <dstdir>: copy a whole tree; an existing destination is moved to the backup first.
place_dir() {
    local src=$1 dst=$2
    if [ -d "$dst" ] && [ ! -L "$dst" ] && [ -n "${PLACED[$dst]:-}" ] && [ "$(tree_hash "$dst")" = "$(tree_hash "$src")" ]; then
        COUNT_UNCHANGED=$((COUNT_UNCHANGED + 1))
        return 0
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then backup_item "$dst"; fi
    if [ "$DRY_RUN" -eq 1 ]; then
        dry "copy tree $src -> $dst"
        return 0
    fi
    make_dir "$(dirname -- "$dst")"
    make_dir "$dst"
    cp -a -- "$src/." "$dst/"
    manifest_add placed-dir "$dst" "$(tree_hash "$dst")"
    PLACED["$dst"]=$(tree_hash "$dst")
    COUNT_PLACED=$((COUNT_PLACED + 1))
}
