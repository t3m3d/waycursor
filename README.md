# xcursor-lite — Wayland-native cursor stack (no X11)

Two things:

1. **xcursor-lite** — a clean-room, X11-free implementation of the
   `libXcursor.so.1` ABI. Parses `.xcursor` files directly; needs no X
   server, no libX11, no libxcb. Hyprland 0.45 links against it
   unmodified via `pkg-config xcursor` and `-I/usr/include`.
   Replaces the entire X11 cursor chain (libXcursor → libX11 → libXau,
   libXdmcp, libxcb, xcb-proto) on a fresh KryptOS desktop rebuild.

2. **kryptos-cursors** — minimal theme (`tools/gen-theme.py`) with
   `left_ptr`/`arrow`, `watch`, `text`, `crosshair`, 24 and 48 px.
   The image shipped no theme at all; without one every cursor lookup
   fell back to Hyprland's embedded arrow.


## Krypton tooling (current)

`krypton/` is the pure-Krypton cursor stack: an Xcursor reader/writer, the
KryptOS Minimal theme generator, a hyprcursor (ZIP + PNG) writer, and the
`kryocursor` CLI. It replaces `tools/gen-theme.py` and
`tools/gen-hyprcursor-theme.py`; KryptOS builds it in `ch29-apps.sh` and uses
it to generate `/usr/share/icons/kryptos-cursors` at image-build time.

    KRYPTON_ROOT=/usr/local/krypton krypton/build.sh
    krypton/build/kryocursor generate /usr/share/icons kryptos-cursors 24,48

See `krypton/README.md` for customization (sizes, hotspots, animation, PPM
import/export). KryptOS patches Hyprland to use hyprcursor only, so the old C
`src/xcursor.c` shim is retired and no libXcursor is built or shipped.

## Layout

    include/X11/Xcursor/Xcursor.h   public header (Xlib-free)
    src/xcursor.c                   retired libXcursor ABI shim (not built)
    krypton/                        pure-Krypton cursor tooling + tests
    tools/gen-theme.py              legacy generator (superseded by krypton/)
    tools/gen-hyprcursor-theme.py   legacy generator (superseded by krypton/)
    tests/test_xcursor.c            C smoke test for the ABI shim

## Verify

    cmake -B build -DCMAKE_INSTALL_PREFIX=/usr . && cmake --build build
    ./build/test-xcursor /path/to/theme/cursors/left_ptr
    pkg-config --exists xcursor    # after install

## KryptOS integration

`scripts/chroot/ch11-desktop-p5-lcursor.sh` in the kryptos repo builds both
on a fresh rebuild; `ch11-desktop-p5-xcursor.sh` is superseded. Hyprland
(Phase 4) then links `libXcursor.so.1` from this package with no other
source changes.
