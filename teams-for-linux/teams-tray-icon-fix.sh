#!/usr/bin/env bash
# Expose teams-for-linux (snap) tray icon files to GNOME Shell.
#
# Chromium writes the tray PNG under TMPDIR, which inside a strict snap is a
# private /tmp, and advertises it via the StatusNotifierItem IconThemePath
# property. GNOME Shell runs outside that mount namespace, cannot read the
# file, and paints its image-loading fallback (three dots) instead. Symlinking
# each Chromium icon directory through /proc/<pid>/root/tmp makes it reachable,
# and one appindicator reload makes the shell look the icon up again.
# Upstream: https://github.com/IsmaelMartinez/teams-for-linux/issues/2239

set -u

EXT=$(gnome-extensions list 2>/dev/null | grep -m1 -E '^(ubuntu-appindicators|appindicatorsupport)@' || true)
LAST_PID=""
LAST_RELOAD=0

log() { printf '%s teams-tray-icon-fix: %s\n' "$(date +%H:%M:%S)" "$*" >&2; }

find_main_pid() {
  local pid
  pid=$(pgrep -f '^/snap/teams-for-linux/[^ ]+/teams-for-linux --ozone-platform' | head -n 1)
  if [ -z "$pid" ]; then
    pid=$(pgrep -f '^/snap/teams-for-linux/[^ ]+/teams-for-linux --no-sandbox$' | head -n 1)
  fi
  printf '%s' "$pid"
}

drop_stale_links() {
  local link
  for link in /tmp/org.chromium.Chromium.*; do
    [ -L "$link" ] || continue
    [ -e "$link" ] || rm -f -- "$link"
  done
}

reload_extension() {
  local min_interval=${1:-30}
  local now
  [ -n "$EXT" ] || return 0
  now=$(date +%s)
  if [ $((now - LAST_RELOAD)) -lt "$min_interval" ]; then
    return 0
  fi
  LAST_RELOAD=$now
  log "reloading $EXT"
  gnome-extensions disable "$EXT" >/dev/null 2>&1
  sleep 1
  gnome-extensions enable "$EXT" >/dev/null 2>&1
}

main() {
  local pid now linked startup_until=0
  log "started (extension: ${EXT:-not found})"
  while true; do
    pid=$(find_main_pid)
    now=$(date +%s)

    if [ -z "$pid" ]; then
      if [ -n "$LAST_PID" ]; then
        log "teams-for-linux exited"
        LAST_PID=""
      fi
      drop_stale_links
      sleep 3
      continue
    fi

    if [ "$pid" != "$LAST_PID" ]; then
      LAST_PID=$pid
      startup_until=$((now + 14))
      log "watching pid $pid"
    fi

    linked=0
    for dir in /proc/"$pid"/root/tmp/org.chromium.Chromium.*; do
      [ -d "$dir" ] || continue
      link=/tmp/${dir##*/}
      if [ -L "$link" ] && [ "$(readlink "$link")" = "$dir" ]; then
        continue
      fi
      if [ ! -L "$link" ] && [ -e "$link" ]; then
        rm -rf -- "$link"
      fi
      if ln -sfn "$dir" "$link"; then
        linked=1
      fi
    done

    if [ "$now" -le "$startup_until" ]; then
      # The shell may have looked the icon up before the link existed; retry
      # a couple of times right after launch.
      reload_extension 7
    elif [ "$linked" -eq 1 ]; then
      reload_extension 30
    fi

    sleep 2
  done
}

main "$@"
