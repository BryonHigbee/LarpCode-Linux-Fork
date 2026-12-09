#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo 'Usage: script/build-fedora.sh [--cli-only | --appimage]'
  echo 'Builds a native CLI and RPM; --appimage also builds an AppImage.'
}
mode=default
case "${1:-}" in
  '') ;;
  --cli-only) mode=cli ;;
  --appimage) mode=appimage ;;
  -h|--help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac
[[ $# -le 1 ]] || { usage >&2; exit 2; }
[[ $(uname -s) == Linux ]] || { echo 'Run this script on Linux.' >&2; exit 1; }
case $(uname -m) in
  x86_64) cpu=x64; cli_target=linux-x64-baseline ;;
  aarch64) cpu=arm64; cli_target=linux-arm64 ;;
  *) echo 'Unsupported CPU architecture.' >&2; exit 1 ;;
esac
for command in bun git sha256sum; do
  command -v "$command" >/dev/null || { echo "Missing $command; see docs/FEDORA.md" >&2; exit 1; }
done
if [[ $mode != cli ]]; then
  command -v rpmbuild >/dev/null || { echo 'Install rpm-build first.' >&2; exit 1; }
fi
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
root=$PWD
out="$root/dist/fedora"
version=$(tr -d '\r\n' < VERSION)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo 'Invalid VERSION' >&2; exit 1; }
export OPENCODE_VERSION="$version" OPENCODE_CHANNEL=prod
unset OPENCODE_TARGET LARPCODE_CLI_DISTRIBUTION LARPCODE_DESKTOP_DISTRIBUTION

bun install --frozen-lockfile
OPENCODE_TARGET="$cli_target" LARPCODE_DESKTOP_DISTRIBUTION=1 LARPCODE_RELEASE=1 \
  bun run packages/cli/script/build.ts --skip-install
binary="$root/packages/cli/dist/cli-$cli_target/bin/opencode"
test -x "$binary"

# Smoke-test the native executable with an isolated temporary home.
smoke=$(mktemp -d)
trap 'rm -rf -- "$smoke"' EXIT
env HOME="$smoke" LARPCODE_DESKTOP_XDG_ROOT="$smoke/xdg" OPENCODE_DISABLE_AUTOUPDATE=1 "$binary" --version
env HOME="$smoke" LARPCODE_DESKTOP_XDG_ROOT="$smoke/xdg" OPENCODE_DISABLE_AUTOUPDATE=1 "$binary" --help >/dev/null

mkdir -p "$out"
rm -f -- "$out"/larpcode "$out"/*.rpm "$out"/*.AppImage "$out"/SHA256SUMS
install -m 0755 "$binary" "$out/larpcode"
if [[ $mode != cli ]]; then
  export OPENCODE_TARGET="linux-$cpu"
  bun run --cwd packages/desktop build
  targets=(rpm)
  [[ $mode != appimage ]] || targets+=(AppImage)
  (
    cd packages/desktop
    bunx electron-builder --linux "${targets[@]}" "--$cpu" --publish never --config electron-builder.config.ts --config.directories.output="$out"
  )
  compgen -G "$out/*.rpm" >/dev/null || { echo 'RPM was not produced' >&2; exit 1; }
  if [[ $mode == appimage ]]; then
    compgen -G "$out/*.AppImage" >/dev/null || { echo 'AppImage was not produced' >&2; exit 1; }
  fi
fi
(
  cd "$out"
  shopt -s nullglob
  sha256sum larpcode *.rpm *.AppImage > SHA256SUMS
)
printf '\nArtifacts: %s\n' "$out"
