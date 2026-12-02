#!/usr/bin/env bash
# Headless test driver: build kryocursor for the host arch, compile and run
# the Krypton test, then prove aarch64/x86_64 emit byte-identical themes.
set -euo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$DIR"
KRYPTON_ROOT="${KRYPTON_ROOT:-/usr/local/krypton}"
export KRYPTON_ROOT

HOST="$(uname -m)"
case "$HOST" in
    aarch64|arm64) HOST=aarch64 ;;
    x86_64|amd64)  HOST=x86_64 ;;
esac
OUT="$DIR/build/kryocursor-$HOST" ./build.sh "$HOST"
BIN="$DIR/build/kryocursor-$HOST"

SEED="$KRYPTON_ROOT/bootstrap/kcc_seed_linux_$HOST"
BACKEND="$KRYPTON_ROOT/compiler/linux_$HOST/elf_host"
[ -x "$SEED" ] && [ -x "$BACKEND" ] || { echo "missing Krypton toolchain for $HOST" >&2; exit 1; }
KIR="$DIR/build/tests-$HOST.kir"
"$SEED" --ir "$DIR/tests/test_xcursor.k" > "$KIR"
"$BACKEND" "$KIR" "$DIR/build/tests-$HOST"
chmod 0755 "$DIR/build/tests-$HOST"
"$DIR/build/tests-$HOST"

if [ "$HOST" = "aarch64" ] && command -v qemu-x86_64 >/dev/null; then
    OUT="$DIR/build/kryocursor-x86_64" ./build.sh x86_64
    rm -rf /tmp/wc-a /tmp/wc-b
    "$BIN" generate /tmp/wc-a kryptos-cursors 24,48 >/dev/null
    qemu-x86_64 "$DIR/build/kryocursor-x86_64" generate /tmp/wc-b kryptos-cursors 24,48 >/dev/null
    diff -r /tmp/wc-a /tmp/wc-b >/dev/null
    echo "aarch64/x86_64 outputs identical"
fi
echo "waycursor krypton tests done"
