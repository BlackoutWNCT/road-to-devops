#!/usr/bin/env bash
# Lesson 04 setup. Starts two throwaway web servers on 8080 and 9090.
# Usage: listeners.sh start|stop
set -euo pipefail

dir=/tmp/ufw-lab
mkdir -p "$dir/8080" "$dir/9090"
echo "port 8080 (internal web app)" > "$dir/8080/index.html"
echo "port 9090 (admin interface)"  > "$dir/9090/index.html"

start_one() {
  local port="$1"
  ( cd "$dir/$port" && exec nohup python3 -m http.server "$port" --bind 0.0.0.0 >"$dir/$port.log" 2>&1 ) &
  echo $! > "$dir/$port.pid"
}

stop_one() {
  local pidfile="$1"
  [ -f "$pidfile" ] || return 0
  kill "$(cat "$pidfile")" 2>/dev/null || true
  rm -f "$pidfile"
}

case "${1:-}" in
  start)
    start_one 8080
    start_one 9090
    echo "Listening on 8080 and 9090. Check with: ss -tlnp"
    ;;
  stop)
    for p in "$dir"/*.pid; do stop_one "$p"; done
    echo "Stopped."
    ;;
  *)
    echo "usage: $0 start|stop" >&2
    exit 1
    ;;
esac
