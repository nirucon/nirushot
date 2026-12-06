#!/bin/sh
set -eu
# VERSION is the release this installer downloads; tests/installer_version.rs
# keeps it equal to Cargo.toml (override with NIRUSHOT_VERSION).
VERSION="0.7.0"
REPO="${NIRUSHOT_REPO:-nirucon/nirushot}"
PREFIX="${NIRUSHOT_PREFIX:-$HOME/.local}"
BIN="$PREFIX/bin"
need(){ command -v "$1" >/dev/null 2>&1; }
say(){ printf '%s\n' "$*"; }
die(){ say "nirushot install: $*" >&2; exit 1; }
fetch(){ need curl && curl -fsSL "$1" -o "$2" || wget -qO "$2" "$1" || die "download failed"; }
managed_guard() {
  [ -L "$BIN/nirushot" ] || return 0
  case "$(readlink "$BIN/nirushot")" in
    */share/nirux/current/bin/nirushot) die 'NIRUSHOT is managed by NIRUX; use nirux update.' ;;
  esac
}
managed_guard
case "${1:-}" in
  --build) need cargo || die 'cargo required'; (cd "$(dirname "$0")" && cargo build --release --locked); install -d "$BIN"; install -m755 "$(dirname "$0")/target/release/nirushot" "$BIN/nirushot" ;;
  --uninstall) rm -f "$BIN/nirushot" ;;
  "")
    tag="${NIRUSHOT_VERSION:-$VERSION}"
    base="https://github.com/$REPO/releases/download/v$tag"
    d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
    fetch "$base/nirushot" "$d/nirushot"; fetch "$base/SHA256SUMS" "$d/SHA256SUMS"
    sum=$(sha256sum "$d/nirushot" | cut -d' ' -f1); grep -q "^$sum  nirushot$" "$d/SHA256SUMS" || die 'checksum mismatch'
    chmod 755 "$d/nirushot"
    got=$("$d/nirushot" --version 2>/dev/null | awk '{print $2}')
    [ "$got" = "$tag" ] || die "expected NIRUSHOT $tag, got ${got:-nothing}"
    install -d "$BIN"; install -m755 "$d/nirushot" "$BIN/nirushot"; say "Installed NIRUSHOT $tag" ;;
  *) die "unknown option $1" ;;
esac
