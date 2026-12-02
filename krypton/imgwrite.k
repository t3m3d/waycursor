// imgwrite.k — pure-Krypton PNG and ZIP(STORE) writers.
//
// Needed by the hyprcursor theme format, which is one ZIP per cursor shape
// containing meta.hl plus PNG images. Both formats are emitted with stored
// (uncompressed) blocks so no C/zlib dependency is required:
//   PNG  : zlib header 0x78 0x01 + DEFLATE stored block + Adler-32
//   ZIP  : method 0 (store), CRC-32 over the raw entry bytes
//
// All binary payloads are xHH hex strings (3 chars per byte), matching
// writeBytes() and the rest of the waycursor tooling.
module imgwrite

import "xcursor.k"

func xor16(a, b) {
    let result = 0
    let bit = 1
    let x = a
    let y = b
    let i = 0
    while i < 16 {
        if x % 2 != y % 2 { result = result + bit }
        x = x / 2
        y = y / 2
        bit = bit * 2
        i = i + 1
    }
    emit result
}

// CRC-32 in two 16-bit halves so no value ever exceeds Krypton's native
// small-int range. Returns { lo, hi }.
func crcParts(hex) {
    let lo = 65535
    let hi = 65535
    let n = len(hex) / 3
    let i = 0
    while i < n {
        lo = xor16(lo, pxByteAt(hex, i))
        let k = 0
        while k < 8 {
            let carry = hi % 2
            if lo % 2 == 1 {
                lo = lo / 2 + carry * 32768
                hi = hi / 2
                lo = xor16(lo, 33568)
                hi = xor16(hi, 60856)
            } else {
                lo = lo / 2 + carry * 32768
                hi = hi / 2
            }
            k = k + 1
        }
        i = i + 1
    }
    let r = structNew()
    r = setField(r, "lo", xor16(lo, 65535))
    r = setField(r, "hi", xor16(hi, 65535))
    emit r
}

func adlerParts(hex) {
    let a = 1
    let b = 0
    let n = len(hex) / 3
    let i = 0
    while i < n {
        a = (a + pxByteAt(hex, i)) % 65521
        b = (b + a) % 65521
        i = i + 1
    }
    let r = structNew()
    r = setField(r, "a", a)
    r = setField(r, "b", b)
    emit r
}

func putU16BE(sb, v) {
    let b = sbAppend(sb, hexByte((v / 256) % 256))
    emit sbAppend(b, hexByte(v % 256))
}

func putU32BE(sb, v) {
    let b = sb
    b = sbAppend(b, hexByte((v / 16777216) % 256))
    b = sbAppend(b, hexByte((v / 65536) % 256))
    b = sbAppend(b, hexByte((v / 256) % 256))
    b = sbAppend(b, hexByte(v % 256))
    emit b
}

func pngChunk(out, tag, payload) {
    let t = asciiHex(tag)
    let b = putU32BE(out, len(payload) / 3)
    let b2 = sbAppend(b, t)
    let b3 = sbAppend(b2, payload)
    let crc = crcParts(t + payload)
    b3 = putU16BE(b3, toInt(getField(crc, "hi")))
    emit putU16BE(b3, toInt(getField(crc, "lo")))
}

func asciiHex(s) {
    let out = sbNew()
    let i = 0
    while i < len(s) {
        out = sbAppend(out, hexByte(charCode(s[i])))
        i = i + 1
    }
    emit sbToString(out)
}

// Build a PNG from ASCII art rows ('X' = opaque 0xE6E6E6, else transparent).
func pngArt(rows, size) {
    let sw = 24
    let sh = toInt(lineCount(rows))
    let raw = sbNew()
    let y = 0
    while y < size {
        let sy = y * sh / size
        let row = getLine(rows, sy)
        raw = sbAppend(raw, hexByte(0))
        let x = 0
        while x < size {
            let sx = x * sw / size
            if sx < len(row) && row[sx] == "X" {
                raw = sbAppend(raw, hexByte(230))
                raw = sbAppend(raw, hexByte(230))
                raw = sbAppend(raw, hexByte(230))
                raw = sbAppend(raw, hexByte(255))
            } else {
                raw = sbAppend(raw, hexByte(0))
                raw = sbAppend(raw, hexByte(0))
                raw = sbAppend(raw, hexByte(0))
                raw = sbAppend(raw, hexByte(0))
            }
            x = x + 1
        }
        y = y + 1
    }
    let rawHex = sbToString(raw)
    // zlib: 0x78 0x01 + DEFLATE stored blocks (<=65535 bytes each,
    // BFINAL only on the last), then Adler-32 big-endian.
    let n = len(rawHex) / 3
    let z = sbNew()
    z = sbAppend(z, hexByte(120))
    z = sbAppend(z, hexByte(1))
    let pos = 0
    while pos < n {
        let chunk = n - pos
        if chunk > 65535 { chunk = 65535 }
        let final = 0
        if pos + chunk == n { final = 1 }
        z = sbAppend(z, hexByte(final))
        z = sbAppend(z, hexByte(chunk % 256))
        z = sbAppend(z, hexByte(chunk / 256))
        z = sbAppend(z, hexByte(255 - chunk % 256))
        z = sbAppend(z, hexByte(255 - (chunk / 256) % 256))
        z = sbAppend(z, substring(rawHex, pos * 3, (pos + chunk) * 3))
        pos = pos + chunk
    }
    let ad = adlerParts(rawHex)
    z = putU16BE(z, toInt(getField(ad, "b")))
    z = putU16BE(z, toInt(getField(ad, "a")))
    let ihdr = sbNew()
    ihdr = putU32BE(ihdr, size)
    ihdr = putU32BE(ihdr, size)
    ihdr = sbAppend(ihdr, hexByte(8))
    ihdr = sbAppend(ihdr, hexByte(6))
    ihdr = sbAppend(ihdr, hexByte(0))
    ihdr = sbAppend(ihdr, hexByte(0))
    ihdr = sbAppend(ihdr, hexByte(0))
    let out = sbNew()
    out = sbAppend(out, "x89x50x4Ex47x0Dx0A")
    out = sbAppend(out, "x1Ax0A")
    out = pngChunk(out, "IHDR", sbToString(ihdr))
    out = pngChunk(out, "IDAT", sbToString(z))
    out = pngChunk(out, "IEND", "")
    emit sbToString(out)
}

// ── ZIP (stored entries) ───────────────────────────────────────────────
func zipNew() {
    let z = structNew()
    z = setField(z, "n", 0)
    z = setField(z, "names", "")
    z = setField(z, "crclo", "")
    z = setField(z, "crchi", "")
    z = setField(z, "poff", "")
    z = setField(z, "plen", "")
    z = setField(z, "data", "")
    emit z
}

func zipAdd(z, name, hex) {
    let n = toInt(getField(z, "n"))
    z = setField(z, "n", n + 1)
    z = setField(z, "names", appendName(getField(z, "names"), name))
    z = setField(z, "poff", appendCsv(getField(z, "poff"), len(getField(z, "data")) / 3))
    z = setField(z, "plen", appendCsv(getField(z, "plen"), len(hex) / 3))
    let cp = crcParts(hex)
    z = setField(z, "crclo", appendCsv(getField(z, "crclo"), toInt(getField(cp, "lo"))))
    z = setField(z, "crchi", appendCsv(getField(z, "crchi"), toInt(getField(cp, "hi"))))
    z = setField(z, "data", getField(z, "data") + hex)
    emit z
}

func appendName(csv, name) {
    if csv == "" { emit name }
    emit csv + "|" + name
}

func nameAt(csv, idx) {
    let n = len(csv)
    let cur = 0
    let lo = 0
    let i = 0
    while i <= n {
        if i == n || csv[i] == "|" {
            if cur == idx { emit substring(csv, lo, i) }
            cur = cur + 1
            lo = i + 1
        }
        i = i + 1
    }
    emit ""
}

func putU16LE(sb, v) {
    let b = sbAppend(sb, hexByte(v % 256))
    emit sbAppend(b, hexByte((v / 256) % 256))
}

func putU32LE(sb, v) {
    let b = sb
    let x = v
    let i = 0
    while i < 4 {
        b = sbAppend(b, hexByte(x % 256))
        x = x / 256
        i = i + 1
    }
    emit b
}

func zipFinish(z) {
    let n = toInt(getField(z, "n"))
    let out = sbNew()
    let offs = ""
    let off = 0
    let i = 0
    while i < n {
        let name = nameAt(getField(z, "names"), i)
        let nh = asciiHex(name)
        let plen = csvAt(getField(z, "plen"), i)
        let crclo = csvAt(getField(z, "crclo"), i)
        let crchi = csvAt(getField(z, "crchi"), i)
        let poff = csvAt(getField(z, "poff"), i)
        offs = appendCsv(offs, off)
        out = putU32LE(out, 67324752)
        out = putU16LE(out, 20)
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU16LE(out, crclo)
        out = putU16LE(out, crchi)
        out = putU32LE(out, plen)
        out = putU32LE(out, plen)
        out = putU16LE(out, len(name))
        out = putU16LE(out, 0)
        out = sbAppend(out, nh)
        out = sbAppend(out, substring(getField(z, "data"), poff * 3, (poff + plen) * 3))
        off = off + 30 + len(name) + plen
        i = i + 1
    }
    let cdStart = off
    i = 0
    while i < n {
        let name = nameAt(getField(z, "names"), i)
        let nh = asciiHex(name)
        let plen = csvAt(getField(z, "plen"), i)
        let crclo = csvAt(getField(z, "crclo"), i)
        let crchi = csvAt(getField(z, "crchi"), i)
        let loff = csvAt(offs, i)
        out = putU32LE(out, 33639248)
        out = putU16LE(out, 20)
        out = putU16LE(out, 20)
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU16LE(out, crclo)
        out = putU16LE(out, crchi)
        out = putU32LE(out, plen)
        out = putU32LE(out, plen)
        out = putU16LE(out, len(name))
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU16LE(out, 0)
        out = putU32LE(out, 0)
        out = putU32LE(out, loff)
        out = sbAppend(out, nh)
        off = off + 46 + len(name)
        i = i + 1
    }
    let cdSize = off - cdStart
    out = putU32LE(out, 101010256)
    out = putU16LE(out, 0)
    out = putU16LE(out, 0)
    out = putU16LE(out, n)
    out = putU16LE(out, n)
    out = putU32LE(out, cdSize)
    out = putU32LE(out, cdStart)
    out = putU16LE(out, 0)
    emit sbToString(out)
}
