# kryocursor — pure-Krypton cursor tooling

`kryocursor` reads and writes the Xcursor format and the native Hyprland
(hyprcursor) theme format. It replaces the old Python generators and does the
cursor work without X11, without libXcursor, and without C, Rust, or Python.

## Build

```sh
KRYPTON_ROOT=/usr/local/krypton ./build.sh          # host arch
KRYPTON_ROOT=/usr/local/krypton ./build.sh x86_64   # cross (qemu-user on aarch64)
```

The Linux aarch64 and x86_64 backends emit byte-identical themes; `tests/run.sh`
builds both and diffs the output.

## Commands

```sh
kryocursor generate OUT [THEME] [SIZES]     # xcursor + hyprcursor theme
kryocursor info FILE                        # images, sizes, hotspots, delays
kryocursor validate FILE...                 # structural validation
kryocursor resize IN OUT SIZE[,SIZE...]     # new nominal sizes, nearest-neighbour
kryocursor hotspot IN OUT SIZE X Y          # rewrite hotspot at one nominal size
kryocursor compose OUT SIZE XHOT YHOT FILE[,FILE...] [DELAY[,DELAY...]]
kryocursor import-ppm IN.ppm OUT SIZE XHOT YHOT [DELAY]
kryocursor export-ppm FILE SIZE OUT.ppm
kryocursor install THEMEDIR [--system]      # ~/.icons or /usr/share/icons
kryocursor shapes                           # standard cursor names + ids
```

`generate` writes both formats by default:

```
THEME/
  index.theme
  manifest.hl
  cursors/left_ptr ...                 # Xcursor files
  hyprcursors/left_ptr.hyprcursor ...  # ZIP: meta.hl + PNGs
```

## Customizing a theme

1. Start from a shipped cursor or export it:

   ```sh
   kryocursor export-ppm /usr/share/icons/kryptos-cursors/cursors/left_ptr 48 left.ppm
   ```

2. Edit `left.ppm` in any image editor that writes binary PPM (P6), or paint a
   new one. PPM keeps the format dependency-free (no PNG/zlib reader needed).

3. Import it at the size and hotspot you want:

   ```sh
   kryocursor import-ppm left.ppm my-cursor 48 4 4
   ```

4. Add more sizes without redrawing:

   ```sh
   kryocursor resize my-cursor my-cursor-multi 24,32,48,64
   ```

5. Move the hotspot at a given size:

   ```sh
   kryocursor hotspot my-cursor-multi my-cursor-final 48 5 5
   ```

6. Animate by composing frames from separate cursor files; delays are in
   milliseconds:

   ```sh
   kryocursor compose spinner 32 16 16 frame1,frame2,frame3 100,100,200
   ```

7. Install the theme:

   ```sh
   kryocursor install my-theme        # ~/.icons
   kryocursor install my-theme --system
   ```

Every output is a normal Xcursor file, so existing cursor tools can read it.
`info` prints what was actually encoded, and `validate` is the CI gate.

## Format notes

- Xcursor: little-endian `Xcur` header, TOC, image chunks with ARGB pixels.
- Hyprcursor: one stored-ZIP per shape containing `meta.hl` and PNGs. PNGs use
  zlib stored blocks and CRC-32, so the writer needs no compressor.
- Binary input is base64 text because Krypton strings are NUL-terminated;
  binary output uses `writeBytes` hex pairs. No raw NUL ever enters a string.

## Status

The cursor tooling is Krypton-only, and KryptOS no longer ships a libXcursor.
Hyprland 0.45.2 is patched to use hyprcursor only
(`kryptos-aarch64/config/patches/hyprland-0.45.2-no-xcursor.patch`); its
`XCursorManager` keeps only the embedded 32x32 arrow as a fallback. The old C
shim under `src/` is retired and is not built into the image. It remains in the
repo only as historical reference.
