#!/usr/bin/env bash
# Source: https://github.com/anomalyco/opencode-rune (dev channel only; no apt repo, see docs/releasing.md)
# OpenCode (Rune) replaces the Electron OpenCode Desktop (`opencode` deb, /opt/OpenCode).
# Idempotent: downloads the dev build only when it is newer than the installed one.
set -euo pipefail

case "$(dpkg --print-architecture)" in
  amd64) TARGET=linux-x64 ;;
  arm64) TARGET=linux-arm64 ;;
  *)
    echo "opencode-rune: unsupported architecture $(dpkg --print-architecture), skipping" >&2
    exit 0
    ;;
esac

info="$(curl -fsSL "https://anoma.ly/release/opencode/desktop-rune/dev/${TARGET}-deb/info")"
field() { sed -n "s/.*\"$1\": \"\([^\"]*\)\".*/\1/p" <<<"$info"; }

# 0.0.0-dev-610 publishes as the Debian version 0.0.0~dev.610
version="$(field version)"
want="$(sed -E 's/^([0-9.]+)-dev-([0-9]+)$/\1~dev.\2/' <<<"$version")"
have="$(dpkg-query -W -f='${Version}' opencode-rune 2>/dev/null || true)"

# Drop the Electron app this replaces; purge clears a leftover `deinstall ok config-files` entry.
status="$(dpkg-query -W -f='${Status}' opencode 2>/dev/null || true)"
case "$status" in
  *"ok installed") sudo apt-get remove -y opencode ;;
  "deinstall ok config-files") sudo apt-get purge -y opencode ;;
esac

if [ -n "$have" ] && dpkg --compare-versions "$have" ge "$want"; then
  echo "opencode-rune: $have installed (dev channel: $version)"
  exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fL --retry 3 -o "$tmp/opencode-rune.deb" "$(field url)"
echo "$(field sha256)  $tmp/opencode-rune.deb" | sha256sum -c --quiet -
sudo apt-get install -y "$tmp/opencode-rune.deb"
