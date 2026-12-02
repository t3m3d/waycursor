#!/usr/bin/env bash
# Build kryocursor for the host architecture with the pure-Krypton pipeline.
#   KRYPTON_ROOT=/usr/local/krypton ./build.sh [aarch64|x86_64]
# Cross-arch builds use qemu-user when the host is aarch64.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
KRYPTON_ROOT="${KRYPTON_ROOT:-/usr/local/krypton}"
ARCH="${1:-${KRYPTOS_ARCH:-$(uname -m)}}"
HOST="$(uname -m)"
QEMU=""
OUT="${OUT:-$DIR/build/kryocursor}"

case "$ARCH" in
    aarch64|arm64)
        ARCH=aarch64
        SEED="$KRYPTON_ROOT/bootstrap/kcc_seed_linux_aarch64"
        BACKEND="$KRYPTON_ROOT/compiler/linux_aarch64/elf_host"
        ;;
    x86_64|amd64)
        ARCH=x86_64
        SEED="$KRYPTON_ROOT/bootstrap/kcc_seed_linux_x86_64"
        BACKEND="$KRYPTON_ROOT/compiler/linux_x86/elf_host"
        [ "$HOST" = "x86_64" ] || QEMU="${QEMU:-qemu-x86_64}"
        ;;
    *) echo "unsupported arch: $ARCH" >&2; exit 2 ;;
esac

[ -x "$SEED" ]    || { echo "missing seed: $SEED" >&2; exit 1; }
[ -x "$BACKEND" ] || { echo "missing backend: $BACKEND" >&2; exit 1; }
[ -z "$QEMU" ] || command -v "$QEMU" >/dev/null || { echo "missing $QEMU" >&2; exit 1; }

mkdir -p "$DIR/build" "$(dirname "$OUT")"
KIR="$DIR/build/kryocursor-$ARCH.kir"
KRYPTON_ROOT="$KRYPTON_ROOT" $QEMU "$SEED" --ir "$DIR/kryocursor.k" > "$KIR"
KRYPTON_ROOT="$KRYPTON_ROOT" $QEMU "$BACKEND" "$KIR" "$OUT"
chmod 0755 "$OUT"
echo "built $OUT ($(stat -c%s "$OUT") bytes, $ARCH)"
