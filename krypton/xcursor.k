// xcursor.k — Xcursor file reader/writer in pure Krypton.
//
// Format (little-endian; both x86_64 and aarch64 are LE):
//   FileHeader : magic(4)=0x72756358 "Xcur", header(4), version(4), ntoc(4)
//   FileToc    : type(4), subtype(4), position(4)
//   ImageChunk : header(4)=36, type(4), subtype(4), version(4),
//                width(4), height(4), xhot(4), yhot(4), delay(4),
//                width*height ARGB pixels (LE u32 each)
//
// Binary input arrives base64-encoded because Krypton strings are
// C-string-shaped (a NUL byte terminates them). base64 text is pure ASCII,
// so the parser decodes bytes on demand and never stores raw NULs.
// Binary output uses writeBytes() with xHH hex pairs.
//
// Cursor sets are structs with parallel comma-lists:
//   n, sizes, widths, heights, xhots, yhots, delays, poff, plen, pix
// pix is a concatenation of xHH bytes (3 chars per byte), in file order.
module xcursor

func xcMagic()   { emit 1920295768 }   // 0x72756358 "Xcur"
func xcVersion() { emit 65536 }        // 0x00010000
func xcMaxDim()  { emit 2048 }

func shq(s) {
    emit "'" + replace(s, "'", "'\\''") + "'"
}

func fileExists(path) {
    let r = exec("test -f " + shq(path) + " && echo 1 || echo 0")
    if trim(r) == "1" { emit 1 }
    emit 0
}

func mkdirp(path) {
    exec("mkdir -p " + shq(path))
    emit "1"
}

// Base64 alphabet: A-Z, a-z, 0-9, +, /
func b64Val(c) {
    let n = charCode(c)
    if n >= 65 && n <= 90  { emit n - 65 }
    if n >= 97 && n <= 122 { emit n - 71 }
    if n >= 48 && n <= 57  { emit n + 4 }
    if n == 43 { emit 62 }
    if n == 47 { emit 63 }
    emit 0
}

func b64ByteAt(s, off) {
    let g = (off / 3) * 4
    let k = off % 3
    if g + 3 >= len(s) { emit 0 }
    let a = b64Val(s[g])
    let b = b64Val(s[g + 1])
    let c = b64Val(s[g + 2])
    let d = b64Val(s[g + 3])
    if k == 0 { emit ((a * 4) + (b / 16)) % 256 }
    if k == 1 { emit (((b % 16) * 16) + (c / 4)) % 256 }
    emit (((c % 4) * 64) + d) % 256
}

func b64Len(s) {
    let n = len(s)
    if n < 4 { emit 0 }
    let pad = 0
    if s[n - 1] == "=" { pad = pad + 1 }
    if s[n - 2] == "=" { pad = pad + 1 }
    emit (n / 4) * 3 - pad
}

func fileSize(path) {
    emit toInt(trim(exec("stat -c%s " + shq(path) + " 2>/dev/null")))
}

// Read base64 in <=30 KB binary chunks: Krypton's exec capture is bounded,
// so slurping a large .xcursor in one call can truncate mid-file.
func readB64(path) {
    let n = fileSize(path)
    let out = sbNew()
    let off = 0
    while n - off >= 30000 {
        let part = exec("dd if=" + shq(path) + " bs=3 skip=" + (off / 3) + " count=10000 2>/dev/null | base64 | tr -d '[:space:]'")
        out = sbAppend(out, trim(part))
        off = off + 30000
    }
    if off < n {
        let part = exec("dd if=" + shq(path) + " bs=1 skip=" + off + " count=" + (n - off) + " 2>/dev/null | base64 | tr -d '[:space:]'")
        out = sbAppend(out, trim(part))
    }
    emit sbToString(out)
}

func u32B64(s, off) {
    emit b64ByteAt(s, off) + b64ByteAt(s, off + 1) * 256 + b64ByteAt(s, off + 2) * 65536 + b64ByteAt(s, off + 3) * 16777216
}

func hexDigit(n) {
    let H = "0123456789ABCDEF"
    emit H[n % 16]
}

func hexByte(n) {
    let v = n
    if v < 0 { v = v + 256 }
    if v > 255 { v = v % 256 }
    emit "x" + hexDigit(v / 16) + hexDigit(v)
}

func hexVal(c) {
    let n = charCode(c)
    if n >= 48 && n <= 57  { emit n - 48 }
    if n >= 65 && n <= 70  { emit n - 55 }
    if n >= 97 && n <= 102 { emit n - 87 }
    emit 0
}

// One pixel byte from an xHH stream.
func pxByteAt(hex, i) {
    let p = i * 3
    if p + 2 >= len(hex) { emit 0 }
    emit hexVal(hex[p + 1]) * 16 + hexVal(hex[p + 2])
}

func putImageType(sb) {
    emit sbAppend(sb, "x02x00xFDxFF")
}

func isImageTypeB64(b64, off) {
    if b64ByteAt(b64, off) != 2 { emit 0 }
    if b64ByteAt(b64, off + 1) != 0 { emit 0 }
    if b64ByteAt(b64, off + 2) != 253 { emit 0 }
    if b64ByteAt(b64, off + 3) != 255 { emit 0 }
    emit 1
}

func putU32(sb, v) {
    let x = v
    let b = sb
    let i = 0
    while i < 4 {
        b = sbAppend(b, hexByte(x % 256))
        x = x / 256
        i = i + 1
    }
    emit b
}

func b64ToHex(s, off, n) {
    let out = sbNew()
    let i = 0
    while i < n {
        out = sbAppend(out, hexByte(b64ByteAt(s, off + i)))
        i = i + 1
    }
    emit sbToString(out)
}

func appendCsv(csv, v) {
    if csv == "" { emit v + "" }
    emit csv + "," + v
}

func csvCount(csv) {
    if csv == "" { emit 0 }
    let n = 1
    let i = 0
    while i < len(csv) {
        if charCode(csv[i]) == 44 { n = n + 1 }
        i = i + 1
    }
    emit n
}

func csvAt(csv, idx) {
    let n = len(csv)
    let cur = 0
    let lo = 0
    let i = 0
    while i <= n {
        if i == n || charCode(csv[i]) == 44 {
            if cur == idx { emit toInt(substring(csv, lo, i)) }
            cur = cur + 1
            lo = i + 1
        }
        i = i + 1
    }
    emit 0
}

func xcNew() {
    let s = structNew()
    s = setField(s, "n", 0)
    s = setField(s, "sizes", "")
    s = setField(s, "widths", "")
    s = setField(s, "heights", "")
    s = setField(s, "xhots", "")
    s = setField(s, "yhots", "")
    s = setField(s, "delays", "")
    s = setField(s, "poff", "")
    s = setField(s, "plen", "")
    s = setField(s, "pix", "")
    s = setField(s, "ok", 1)
    s = setField(s, "err", "")
    emit s
}

func xcFail(s, msg) {
    s = setField(s, "ok", 0)
    s = setField(s, "err", msg)
    emit s
}

func xcAdd(s, size, w, h, xhot, yhot, delay, pix) {
    let n = toInt(getField(s, "n"))
    let off = len(getField(s, "pix")) / 3
    s = setField(s, "n", n + 1)
    s = setField(s, "sizes", appendCsv(getField(s, "sizes"), size))
    s = setField(s, "widths", appendCsv(getField(s, "widths"), w))
    s = setField(s, "heights", appendCsv(getField(s, "heights"), h))
    s = setField(s, "xhots", appendCsv(getField(s, "xhots"), xhot))
    s = setField(s, "yhots", appendCsv(getField(s, "yhots"), yhot))
    s = setField(s, "delays", appendCsv(getField(s, "delays"), delay))
    s = setField(s, "poff", appendCsv(getField(s, "poff"), off))
    s = setField(s, "plen", appendCsv(getField(s, "plen"), w * h * 4))
    s = setField(s, "pix", getField(s, "pix") + pix)
    emit s
}

func xcCount(s) { emit toInt(getField(s, "n")) }
func xcSize(s, i) { emit csvAt(getField(s, "sizes"), i) }
func xcW(s, i) { emit csvAt(getField(s, "widths"), i) }
func xcH(s, i) { emit csvAt(getField(s, "heights"), i) }
func xcXHot(s, i) { emit csvAt(getField(s, "xhots"), i) }
func xcYHot(s, i) { emit csvAt(getField(s, "yhots"), i) }
func xcDelay(s, i) { emit csvAt(getField(s, "delays"), i) }

func xcPix(s, i) {
    let off = csvAt(getField(s, "poff"), i)
    let n = csvAt(getField(s, "plen"), i)
    emit substring(getField(s, "pix"), off * 3, (off + n) * 3)
}

// Parse a base64-encoded .xcursor file into a cursor set.
func xcParseB64(b64) {
    let s = xcNew()
    let nbytes = b64Len(b64)
    if nbytes < 16 { emit xcFail(s, "file too short") }
    if u32B64(b64, 0) != xcMagic() { emit xcFail(s, "bad magic") }
    if u32B64(b64, 4) < 16 { emit xcFail(s, "bad header size") }
    let ntoc = u32B64(b64, 12)
    if ntoc > 4096 { emit xcFail(s, "too many TOC entries") }
    let t = 0
    while t < ntoc {
        let pos = 16 + t * 12
        if pos + 12 > nbytes { t = ntoc } else {
            let typ = isImageTypeB64(b64, pos)
            let sub = u32B64(b64, pos + 4)
            let off = u32B64(b64, pos + 8)
            if typ == 1 && off + 36 <= nbytes {
                let cht = isImageTypeB64(b64, off + 4)
                let w = u32B64(b64, off + 16)
                let h = u32B64(b64, off + 20)
                let xh = u32B64(b64, off + 24)
                let yh = u32B64(b64, off + 28)
                let dl = u32B64(b64, off + 32)
                let plen = w * h * 4
                if cht == 1 && w > 0 && h > 0 && w <= xcMaxDim() && h <= xcMaxDim() && off + 36 + plen <= nbytes {
                    s = xcAdd(s, sub, w, h, xh, yh, dl, b64ToHex(b64, off + 36, plen))
                }
            }
            t = t + 1
        }
    }
    if xcCount(s) == 0 { emit xcFail(s, "no image chunks") }
    emit s
}

func xcParseFile(path) {
    if fileExists(path) == 0 { emit xcFail(xcNew(), "cannot read file") }
    emit xcParseB64(readB64(path))
}

// Write a cursor set as a .xcursor file.
func xcWrite(s, path) {
    let n = xcCount(s)
    let out = sbNew()
    out = putU32(out, xcMagic())
    out = putU32(out, 16)
    out = putU32(out, xcVersion())
    out = putU32(out, n)
    let off = 16 + n * 12
    let i = 0
    while i < n {
        out = putImageType(out)
        out = putU32(out, xcSize(s, i))
        out = putU32(out, off)
        off = off + 36 + csvAt(getField(s, "plen"), i)
        i = i + 1
    }
    i = 0
    while i < n {
        out = putU32(out, 36)
        out = putImageType(out)
        out = putU32(out, xcSize(s, i))
        out = putU32(out, 1)
        out = putU32(out, xcW(s, i))
        out = putU32(out, xcH(s, i))
        out = putU32(out, xcXHot(s, i))
        out = putU32(out, xcYHot(s, i))
        out = putU32(out, xcDelay(s, i))
        out = sbAppend(out, xcPix(s, i))
        i = i + 1
    }
    writeBytes(path, sbToString(out))
    emit "1"
}

func xcMerge(dst, src) {
    let out = dst
    let n = xcCount(src)
    let i = 0
    while i < n {
        out = xcAdd(out, xcSize(src, i), xcW(src, i), xcH(src, i), xcXHot(src, i), xcYHot(src, i), xcDelay(src, i), xcPix(src, i))
        i = i + 1
    }
    emit out
}

// Closest nominal size; ties go to the larger nominal size (libXcursor).
func xcClosest(s, want) {
    let n = xcCount(s)
    let best = 0
    let bestDiff = 2000000000
    let i = 0
    while i < n {
        let d = xcSize(s, i) - want
        if d < 0 { d = 0 - d }
        if d < bestDiff || (d == bestDiff && xcSize(s, i) > xcSize(s, best)) {
            bestDiff = d
            best = i
        }
        i = i + 1
    }
    emit xcSize(s, best)
}

func scalePix(hex, sw, sh, dw, dh) {
    let out = sbNew()
    let y = 0
    while y < dh {
        let sy = y * sh / dh
        let x = 0
        while x < dw {
            let sx = x * sw / dw
            let p = (sy * sw + sx) * 4
            out = sbAppend(out, hexByte(pxByteAt(hex, p)))
            out = sbAppend(out, hexByte(pxByteAt(hex, p + 1)))
            out = sbAppend(out, hexByte(pxByteAt(hex, p + 2)))
            out = sbAppend(out, hexByte(pxByteAt(hex, p + 3)))
            x = x + 1
        }
        y = y + 1
    }
    emit sbToString(out)
}

// Copy the images at one nominal size, scaling pixels/hotspots to target.
func xcScaleSet(src, nominal, target) {
    let out = xcNew()
    let n = xcCount(src)
    let i = 0
    while i < n {
        if xcSize(src, i) == nominal {
            let pix = scalePix(xcPix(src, i), xcW(src, i), xcH(src, i), target, target)
            let nx = (xcXHot(src, i) * target + xcW(src, i) / 2) / xcW(src, i)
            let ny = (xcYHot(src, i) * target + xcH(src, i) / 2) / xcH(src, i)
            out = xcAdd(out, target, target, target, nx, ny, xcDelay(src, i), pix)
        }
        i = i + 1
    }
    emit out
}

// Nearest-neighbour scale of an xHH ARGB pixel buffer.


func xcDelayAll(s, d) {
    let out = xcNew()
    let n = xcCount(s)
    let i = 0
    while i < n {
        out = xcAdd(out, xcSize(s, i), xcW(s, i), xcH(s, i), xcXHot(s, i), xcYHot(s, i), d, xcPix(s, i))
        i = i + 1
    }
    emit out
}

// Rewrite hotspots for every image at one nominal size.
func xcSetHotspot(s, nominal, xhot, yhot) {
    let out = xcNew()
    let n = xcCount(s)
    let i = 0
    while i < n {
        let nx = xcXHot(s, i)
        let ny = xcYHot(s, i)
        if xcSize(s, i) == nominal { nx = xhot  ny = yhot }
        out = xcAdd(out, xcSize(s, i), xcW(s, i), xcH(s, i), nx, ny, xcDelay(s, i), xcPix(s, i))
        i = i + 1
    }
    emit out
}

// Build one cursor set from ASCII art rows: 'X' = ink, anything else = clear.
// hotspot coordinates are in 24x24 source space and scale to `size`.
func xcArtImage(rows, size, hx, hy, delay) {
    let sw = 24
    let sh = toInt(lineCount(rows))
    let out = sbNew()
    let y = 0
    while y < size {
        let sy = y * sh / size
        let row = getLine(rows, sy)
        let x = 0
        while x < size {
            let sx = x * sw / size
            if sx < len(row) && row[sx] == "X" {
                out = sbAppend(out, hexByte(230))
                out = sbAppend(out, hexByte(230))
                out = sbAppend(out, hexByte(230))
                out = sbAppend(out, hexByte(255))
            } else {
                out = sbAppend(out, hexByte(0))
                out = sbAppend(out, hexByte(0))
                out = sbAppend(out, hexByte(0))
                out = sbAppend(out, hexByte(0))
            }
            x = x + 1
        }
        y = y + 1
    }
    let nx = (hx * size + sw / 2) / sw
    let ny = (hy * size + sh / 2) / sh
    emit xcAdd(xcNew(), size, size, size, nx, ny, delay, sbToString(out))
}

// ── PPM P6 (portable pixmap) import/export ────────────────────────────
func ppmSkip(b64, p, n) {
    let i = p
    while i < n {
        let c = b64ByteAt(b64, i)
        if c == 35 {
            while i < n && b64ByteAt(b64, i) != 10 { i = i + 1 }
        } else if c <= 32 {
            i = i + 1
        } else {
            break
        }
    }
    emit i
}

func ppmInt(b64, p, n) {
    let i = ppmSkip(b64, p, n)
    let v = 0
    while i < n {
        let c = b64ByteAt(b64, i)
        if c < 48 || c > 57 { break }
        v = v * 10 + (c - 48)
        i = i + 1
    }
    let r = structNew()
    r = setField(r, "v", v)
    r = setField(r, "p", i)
    emit r
}

func ppmParseB64(b64) {
    let r = structNew()
    r = setField(r, "ok", 0)
    r = setField(r, "err", "bad ppm")
    let n = b64Len(b64)
    if n < 10 { emit r }
    if b64ByteAt(b64, 0) != 80 || b64ByteAt(b64, 1) != 54 { emit r }
    let a = ppmInt(b64, 2, n)
    let b = ppmInt(b64, toInt(getField(a, "p")), n)
    let c = ppmInt(b64, toInt(getField(b, "p")), n)
    let w = toInt(getField(a, "v"))
    let h = toInt(getField(b, "v"))
    let mx = toInt(getField(c, "v"))
    if w <= 0 || h <= 0 || mx != 255 || w > 4096 || h > 4096 { emit r }
    let p = toInt(getField(c, "p"))
    if p < n && b64ByteAt(b64, p) == 13 && p + 1 < n && b64ByteAt(b64, p + 1) == 10 { p = p + 2 } else if p < n && b64ByteAt(b64, p) <= 32 { p = p + 1 }
    if p + w * h * 3 > n { emit r }
    r = setField(r, "ok", 1)
    r = setField(r, "err", "")
    r = setField(r, "w", w)
    r = setField(r, "h", h)
    r = setField(r, "rgb", b64ToHex(b64, p, w * h * 3))
    emit r
}

func ppmParseFile(path) {
    if fileExists(path) == 0 {
        let r = structNew()
        r = setField(r, "ok", 0)
        r = setField(r, "err", "cannot read file")
        emit r
    }
    emit ppmParseB64(readB64(path))
}

// PPM RGB (xHH bytes) -> scaled ARGB cursor set. Alpha is opaque.
func xcFromPPM(ppm, size, xhot, yhot, delay) {
    let w = toInt(getField(ppm, "w"))
    let h = toInt(getField(ppm, "h"))
    let rgb = getField(ppm, "rgb")
    let out = sbNew()
    let y = 0
    while y < size {
        let sy = y * h / size
        let x = 0
        while x < size {
            let sx = x * w / size
            let p = (sy * w + sx) * 3
            out = sbAppend(out, hexByte(pxByteAt(rgb, p + 2)))
            out = sbAppend(out, hexByte(pxByteAt(rgb, p + 1)))
            out = sbAppend(out, hexByte(pxByteAt(rgb, p)))
            out = sbAppend(out, hexByte(255))
            x = x + 1
        }
        y = y + 1
    }
    emit xcAdd(xcNew(), size, size, size, xhot, yhot, delay, sbToString(out))
}

func putAscii(sb, s) {
    let out = sb
    let i = 0
    while i < len(s) {
        out = sbAppend(out, hexByte(charCode(s[i])))
        i = i + 1
    }
    emit out
}

// Write one image of a set as a P6 PPM (alpha dropped).
func xcWritePPM(s, idx, path) {
    let w = xcW(s, idx)
    let h = xcH(s, idx)
    let pix = xcPix(s, idx)
    let out = sbNew()
    out = putAscii(out, "P6\n" + (w + "") + " " + (h + "") + "\n255\n")
    let i = 0
    while i < w * h {
        let p = i * 4
        out = sbAppend(out, hexByte(pxByteAt(pix, p + 2)))
        out = sbAppend(out, hexByte(pxByteAt(pix, p + 1)))
        out = sbAppend(out, hexByte(pxByteAt(pix, p)))
        i = i + 1
    }
    writeBytes(path, sbToString(out))
    emit "1"
}


