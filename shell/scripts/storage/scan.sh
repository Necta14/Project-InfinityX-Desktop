#!/bin/bash
# Background disk-usage scanner for the Settings Storage pages. Read-only.
#   scan.sh cache <dir>            print the cached sizes ("# epoch" then "name<TAB>bytes")
#   scan.sh sizes <cachedir>       measure every category, one du at a time, low priority; streams
#                                  "name<TAB>bytes" lines and rewrites the cache when done
#   scan.sh invalidate <cachedir>  forget the cached sizes (after a cleanup)
#   scan.sh one <category>         print "name<TAB>bytes" for one category
#   scan.sh top <category>         the 20 largest items of a category: "bytes<TAB>path"
#   scan.sh dirs <category>        the folder(s) a category covers, one per line
# Stops its du when it gets SIGTERM (page closed); each du is bounded by `timeout`.
export LC_ALL=C
LIMIT=${SCAN_TIMEOUT:-90}
pid=

killtree() { # a TERM must also stop the du running inside pipelines and substitutions
    local c
    for c in $(pgrep -P "$1"); do killtree "$c"; done
    [ "$1" != "$$" ] && kill "$1" 2>/dev/null
}
trap 'killtree $$; exit 143' TERM INT

user_dir() { # XDG folder, empty when it is unset (xdg-user-dir then answers $HOME)
    local d
    d=$(xdg-user-dir "$1" 2>/dev/null)
    [ -n "$d" ] && [ "$d" != "$HOME" ] && [ -d "$d" ] && printf '%s' "$d"
}

cat_dirs() {
    case "$1" in
        images) user_dir PICTURES ;;
        videos) user_dir VIDEOS ;;
        audio) user_dir MUSIC ;;
        documents) user_dir DOCUMENTS ;;
        downloads) user_dir DOWNLOAD ;;
        trash) [ -d "$HOME/.local/share/Trash" ] && echo "$HOME/.local/share/Trash" ;;
        apps)
            echo /var/lib/pacman/local
            [ -d /var/lib/flatpak ] && echo /var/lib/flatpak
            [ -d "$HOME/.local/share/flatpak" ] && echo "$HOME/.local/share/flatpak"
            ;;
        system) echo "$HOME" ;;
    esac
}
all_user_dirs() { for c in images videos audio documents downloads trash; do cat_dirs "$c"; done; }

bounded() { # run a command in the background so a TERM can stop it, niced, with a time limit
    timeout "$LIMIT" nice -n 19 ionice -c 3 "$@" &
    pid=$!
    wait "$pid"
    local rc=$?
    pid=
    return $rc
}

du_bytes() { # total of the given folders
    local total=0 d n
    [ "$#" -gt 0 ] || { echo 0; return; }
    for d in "$@"; do
        n=$(bounded du -sb -- "$d" 2>/dev/null | cut -f1)
        total=$((total + ${n:-0}))
    done
    echo "$total"
}

size_of() {
    case "$1" in
        apps)
            local pk fp
            pk=$(pacman -Qi 2>/dev/null | awk '/^Installed Size/{v=$4; u=$5; if(u=="KiB")v*=1024; else if(u=="MiB")v*=1048576; else if(u=="GiB")v*=1073741824; t+=v} END{printf "%d", t}')
            mapfile -t dirs < <(cat_dirs apps | tail -n +2)
            fp=$(du_bytes "${dirs[@]}")
            echo $((${pk:-0} + fp))
            ;;
        system) echo "" ;; # computed by the page: used space minus the other categories
        *)
            mapfile -t dirs < <(cat_dirs "$1")
            du_bytes "${dirs[@]}"
            ;;
    esac
}

main() {
case "$1" in
    cache) cat "$2/sizes.tsv" 2>/dev/null ;;
    sizes)
        mkdir -p "$2"
        out="$2/sizes.tsv.new"
        echo "# $(date +%s)" > "$out"
        for c in trash downloads images videos audio documents apps; do
            printf '%s\t%s\n' "$c" "$(size_of "$c")" | tee -a "$out"
        done
        mv -f "$out" "$2/sizes.tsv"
        ;;
    invalidate) rm -f "$2/sizes.tsv" ;;
    one) printf '%s\t%s\n' "$2" "$(size_of "$2")" ;;
    dirs) cat_dirs "$2" ;;
    top)
        case "$2" in
            apps)
                { pacman -Qi 2>/dev/null | awk '/^Name/{n=$3} /^Installed Size/{v=$4; u=$5; if(u=="KiB")v*=1024; else if(u=="MiB")v*=1048576; else if(u=="GiB")v*=1073741824; printf "%d\t%s\n", v, n}'
                  flatpak list --app --columns=size,name 2>/dev/null | awk -F'\t' '{print $1 "\t" $2 " (Flatpak)"}' | numfmt --from=iec --field=1 2>/dev/null
                } | sort -rn | head -20
                ;;
            system)
                skip=$(all_user_dirs)
                bounded du -ab --max-depth=1 -- "$HOME" 2>/dev/null | sort -rn | awk -F'\t' -v home="$HOME" -v skip="$skip" 'BEGIN{n=split(skip,a,"\n"); for(i=1;i<=n;i++) s[a[i]]=1} $2!=home && !($2 in s)' | head -20
                ;;
            *)
                [ "$2" = trash ] && dirs=("$HOME/.local/share/Trash/files") || mapfile -t dirs < <(cat_dirs "$2")
                for d in "${dirs[@]}"; do
                    bounded du -ab --max-depth=1 -- "$d" 2>/dev/null | awk -F'\t' -v d="$d" '$2!=d'
                done | sort -rn | head -20
                ;;
        esac
        ;;
esac
}

# Run in the background and wait: bash only handles TERM while it is in `wait`
main "$@" &
wait $!
