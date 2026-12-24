#!/usr/bin/env bash
set -euo pipefail

# Official macOS ARM64 Instant Client 23.26.3; install without root.
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]] || {
  echo 'Requires macOS arm64' >&2
  exit 1
}
client="$HOME/.local/opt/oracle/instantclient_23_26"
if [[ ! -f "$client/libclntsh.dylib.23.1" || ! -f "$client/libsqora.dylib.23.1" ]]; then
  [[ ! -e "$client" ]] || {
    echo "Incomplete Oracle client at $client; inspect before retrying" >&2
    exit 1
  }
  tmp=$(mktemp -d)
  basic_volume=/Volumes/instantclient-basic-macos.arm64-23.26.3.0.0
  odbc_volume=/Volumes/instantclient-odbc-macos.arm64-23.26.3.0.0
  basic_mounted=false
  odbc_mounted=false
  cleanup() {
    if "$odbc_mounted"; then hdiutil detach "$odbc_volume" -quiet; fi
    if "$basic_mounted"; then hdiutil detach "$basic_volume" -quiet; fi
    rm -rf "$tmp"
  }
  trap cleanup EXIT
  base=https://download.oracle.com/otn_software/mac/instantclient/2326300
  curl -fLsS "$base/instantclient-basic-macos.arm64-23.26.3.0.0.dmg" -o "$tmp/basic.dmg"
  curl -fLsS "$base/instantclient-odbc-macos.arm64-23.26.3.0.0.dmg" -o "$tmp/odbc.dmg"
  printf '%s  %s\n' \
    '9ad4824c5dca702e6bb68d459e2cd738e6ee1e750c668e54a09a43fee9f5d08a' "$tmp/basic.dmg" \
    'e83fd8bc33638cf85f8451241d6ca33299b5930b481b75669d96aa2d7129fc62' "$tmp/odbc.dmg" | shasum -a 256 -c
  hdiutil attach "$tmp/basic.dmg" -nobrowse -readonly -quiet
  basic_mounted=true
  hdiutil attach "$tmp/odbc.dmg" -nobrowse -readonly -quiet
  odbc_mounted=true
  mkdir -p "$client"
  cp -R -P "$basic_volume/." "$client/"
  cp -R -P "$odbc_volume/libsqora.dylib.23.1" "$client/"
fi
if ! odbcinst -q -d -n Oracle >/dev/null 2>&1; then
  printf '[Oracle]\nDriver = %s/libsqora.dylib.23.1\n' "$client" | odbcinst -i -d -f /dev/stdin
fi
odbcinst -q -d -n Oracle
