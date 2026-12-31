#!/bin/sh
set -eu
repo=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
cheat="$repo/chezmoi/dot_config/navi/exact_cheats/network.cheat"
command=$(awk '/^\$ vnc_host: / { sub(/^\$ vnc_host: /, ""); print }' "$cheat")
smb_command=$(awk '/^\$ smb_host: / { sub(/^\$ smb_host: /, ""); print }' "$cheat")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
printf '#!/bin/sh\nprintf "%%s\\n" '\''{"Peer":{"a":{"HostName":"desktop","TailscaleIPs":["100.64.0.10","fd7a::1"]},"b":{"DNSName":"laptop.tailnet.ts.net","TailscaleIPs":["100.64.0.20"]}}}'\''\n' >"$tmp/tailscale"
chmod +x "$tmp/tailscale"
test "$(PATH="$tmp:$PATH" sh -c "${command%% --- *}")" = "$(printf '100.64.0.10\tdesktop\n100.64.0.20\tlaptop.tailnet.ts.net')"
printf '%s\n' "$command" | grep -Fq -- "--- --column 1 --delimiter '\t'"
test "$smb_command" = "$command"
test "$(vnc_host=192.168.0.10 navi --path "$repo/chezmoi/dot_config/navi/exact_cheats" --print --best-match --query 'Open a Tailscale device')" = "open 'vnc://192.168.0.10'"
test "$(smb_host=192.168.0.10 navi --path "$repo/chezmoi/dot_config/navi/exact_cheats" --print --best-match --query 'Connect to an SMB share')" = "open 'smb://192.168.0.10'"
