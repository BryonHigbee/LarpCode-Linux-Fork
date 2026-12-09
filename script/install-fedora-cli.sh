#!/usr/bin/env bash
set -euo pipefail
if [[ ${1:-} == --help ]]; then
  echo 'Usage: script/install-fedora-cli.sh [path-to-built-larpcode]'
  exit 0
fi
[[ $# -le 1 ]] || exit 2
[[ $(uname -s) == Linux ]] || { echo 'Linux only' >&2; exit 1; }
[[ $EUID != 0 ]] || { echo 'Run as your normal user, not root.' >&2; exit 1; }
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
src=${1:-"$root/dist/fedora/larpcode"}
[[ -f $src && -x $src ]] || { echo "Missing executable: $src" >&2; exit 1; }
dest="$HOME/.local/bin"
mkdir -p -- "$dest"
tmp=$(mktemp "$dest/.larpcode.XXXXXXXX")
trap 'rm -f -- "$tmp"' EXIT
install -m 0755 -- "$src" "$tmp"
mv -fT -- "$tmp" "$dest/larpcode"
printf 'Installed %s\n' "$dest/larpcode"
case ":$PATH:" in
  *":$dest:"*) ;;
  *) echo 'Add ~/.local/bin to your PATH, then open a new terminal.' ;;
esac
