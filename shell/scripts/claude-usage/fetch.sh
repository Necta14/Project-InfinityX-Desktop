#!/usr/bin/env bash
# Fetches Claude plan limits (5 h, weekly, per model) for the "Limit usages" tab.
# Reads the Claude Code OAuth access token from ~/.claude/.credentials.json and sends it to
# api.anthropic.com only. The token is passed to curl on stdin (never on the command line, never
# written anywhere). It does NOT refresh the token: Claude Code does that itself while in use.
# Output: ~/.cache/claude-usage/oauth.json = {fetched_at, ok, error?, http?, data?}
set -uo pipefail

CRED="$HOME/.claude/.credentials.json"
OUT_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/claude-usage"
OUT="$OUT_DIR/oauth.json"
mkdir -p "$OUT_DIR"
now=$(date +%s)

write() { # $1 = json
    tmp=$(mktemp "$OUT_DIR/.oauth.XXXXXX")
    printf '%s\n' "$1" > "$tmp" && mv -f "$tmp" "$OUT"
}
fail() { # $1 = error code, $2 = http status
    write "$(jq -nc --argjson t "$now" --arg e "$1" --arg h "${2:-}" '{fetched_at:$t, ok:false, error:$e, http:$h}')"
    exit 0
}

[ -r "$CRED" ] || fail no_credentials
expires=$(jq -r '.claudeAiOauth.expiresAt // 0' "$CRED" 2>/dev/null)
[ "${expires:-0}" -gt $((now * 1000)) ] || fail token_expired

body=$(mktemp "$OUT_DIR/.body.XXXXXX")
trap 'rm -f "$body"' EXIT
http=$(jq -r '"Authorization: Bearer " + .claudeAiOauth.accessToken' "$CRED" \
    | curl -sS --max-time 15 -o "$body" -w '%{http_code}' \
        -H @- \
        -H 'anthropic-beta: oauth-2025-04-20' \
        -H 'Content-Type: application/json' \
        https://api.anthropic.com/api/oauth/usage 2>/dev/null) || fail network
[ "$http" = "200" ] || fail http "$http"
jq -e . "$body" >/dev/null 2>&1 || fail bad_json "$http"
write "$(jq -c --argjson t "$now" '{fetched_at:$t, ok:true, data:.}' "$body")"
