#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
PORT=${PORT:-7796}
tmp=$(mktemp -d)
echo "Journaux : $tmp"
pids=()
stop() {
    for p in "${pids[@]}"; do kill "$p" 2>/dev/null || true; done
    wait || true
    pids=()
}
trap stop EXIT
client() {
    XDG_DATA_HOME="$d/$1.data" timeout 35 "$GODOT" --headless --path . res://tests/reprise_ui.tscn -- --sans-compte "--port=$PORT" "$1" "$phase" "$d" "${2:-initial}" >"$d/$1.$2.log" 2>&1 &
    pids+=("$!")
}
XDG_DATA_HOME="$tmp/etats" timeout 20 "$GODOT" --headless --path . res://tests/reprise_ui.tscn -- --sans-compte --etat-ui >"$tmp/etats.log" 2>&1
grep "^PASS ETATS" "$tmp/etats.log"
if (( $# == 0 )); then set -- combat placement salon; fi
for phase in "$@"; do
    d="$tmp/$phase"
    mkdir -p "$d"
    XDG_DATA_HOME="$d/server" "$GODOT" --headless --path . -- --serveur --sans-compte "--port=$PORT" >"$d/server.log" 2>&1 &
    pids+=("$!")
    sleep 1
    client Hote initial
    client Invite initial
    for i in {1..200}; do
        if [[ -s "$d/Hote" && -s "$d/Invite" ]]; then break; fi
        sleep 0.1
    done
    [[ -s "$d/Hote" && -s "$d/Invite" ]]
    kill "${pids[1]}" "${pids[2]}"
    wait "${pids[1]}" "${pids[2]}" || true
    sleep 1
    client Invite reprise
    if [[ $phase != combat ]]; then sleep 1; fi
    client Hote reprise
    wait "${pids[3]}" "${pids[4]}" || true
    grep -hE '^(PASS|FAIL)' "$d"/*.reprise.log || true
    for role in Hote Invite; do grep -q '^PASS' "$d/$role.reprise.log"; done
    if grep -E 'SCRIPT ERROR|^ERROR:' "$d"/*.log; then exit 1; fi
    stop
done
