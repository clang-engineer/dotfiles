#!/bin/sh
set -eu

interface=$1
identity=$2
bin=$3
case "$interface" in
  utun*) ;;
  *) exit 1 ;;
esac
case "${interface#utun}" in
  '' | *[!0-9]*) exit 1 ;;
esac
case "$bin" in
  /opt/homebrew/bin | /usr/local/bin) ;;
  *) exit 1 ;;
esac
export PATH="$bin:/usr/bin:/bin:/usr/sbin:/sbin" LC_ALL=C

trusted() {
  [ ! -L "$1" ] || return 1
  metadata=$(/usr/bin/stat -f '%u:%Lp' "$1") || return 1
  [ "${metadata%%:*}" = 0 ] && [ "$((0${metadata#*:} & $2))" -eq 0 ]
}

runtime=/private/var/run/wireguard
socket=$runtime/$interface.sock
same_socket() {
  [ -S "$socket" ] && trusted "$socket" 022 &&
    [ "$(/usr/bin/stat -f '%d:%i:%m' "$socket")" = "$identity" ]
}
active() {
  interfaces=$("$bin/wg" show interfaces) || return 1
  case " $interfaces " in
    *" $interface "*) same_socket ;;
    *) return 1 ;;
  esac
}
matching_name() {
  [ -f "$1" ] && trusted "$1" 022 && [ "$(/bin/cat "$1")" = "$interface" ] || return 1
  mtime=$(/usr/bin/stat -f '%m' "$1") || return 1
  # wg-quick on macOS rejects mappings whose socket and name timestamps differ by two seconds or more.
  age=$((mtime - ${identity##*:}))
  [ "$age" -gt -2 ] && [ "$age" -lt 2 ]
}

[ -d "$runtime" ] && trusted "$runtime" 022 && active || exit 1
mapping=
for file in "$runtime"/*.name; do
  matching_name "$file" || continue
  [ -z "$mapping" ] || exit 1
  mapping=$file
done
[ -n "$mapping" ] || exit 1
name=${mapping##*/}
name=${name%.name}
case "$name" in
  '' | *[!a-zA-Z0-9_=+.-]*) exit 1 ;;
esac
[ "${#name}" -le 15 ] || exit 1

config=
for dir in /etc/wireguard /usr/local/etc/wireguard /opt/homebrew/etc/wireguard; do
  candidate=$dir/$name.conf
  [ -e "$candidate" ] || [ -L "$candidate" ] || continue
  [ -z "$config" ] && trusted "$dir" 022 && [ -f "$candidate" ] && trusted "$candidate" 077 || exit 1
  config=$candidate
done
[ -n "$config" ] && active && matching_name "$mapping" || exit 1
exec "$bin/wg-quick" down "$config"
