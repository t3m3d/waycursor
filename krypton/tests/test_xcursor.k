// test_xcursor.k — headless tests for the pure-Krypton cursor stack.
import "xcursor.k"
import "cursor_theme.k"

func check(cond, msg) {
    if cond == 0 {
        print("FAIL: " + msg)
        exit(1)
    }
}

func samePix(a, b) {
    if len(a) != len(b) { emit 0 }
    let i = 0
    while i < len(a) {
        if a[i] != b[i] { emit 0 }
        i = i + 1
    }
    emit 1
}

just run {
    exec("rm -rf /tmp/kryocursor-test")
    mkdirp("/tmp/kryocursor-test")

    // Round-trip one generated image through the Xcursor format.
    let one = xcArtImage(themeArt("left_ptr"), 24, 1, 1, 0)
    check(xcCount(one) == 1, "art image count")
    check(xcSize(one, 0) == 24, "art nominal size")
    check(xcXHot(one, 0) == 1 && xcYHot(one, 0) == 1, "art hotspot")
    xcWrite(one, "/tmp/kryocursor-test/one")
    check(substring(readFile("/tmp/kryocursor-test/one"), 0, 4) == "Xcur", "file magic is Xcur")
    let back = xcParseFile("/tmp/kryocursor-test/one")
    check(toInt(getField(back, "ok")) == 1, "round-trip parse")
    check(xcCount(back) == 1, "round-trip count")
    check(xcW(back, 0) == 24 && xcH(back, 0) == 24, "round-trip dimensions")
    check(samePix(xcPix(one, 0), xcPix(back, 0)) == 1, "round-trip pixels")

    // PPM export/import.
    xcWritePPM(back, 0, "/tmp/kryocursor-test/one.ppm")
    let ppm = ppmParseFile("/tmp/kryocursor-test/one.ppm")
    check(toInt(getField(ppm, "ok")) == 1, "ppm parse")
    check(toInt(getField(ppm, "w")) == 24 && toInt(getField(ppm, "h")) == 24, "ppm dimensions")

    // Theme generation: xcursor and hyprcursor outputs.
    themeGenerate("/tmp/kryocursor-test", "test-theme", "24,48")
    themeGenerateHypr("/tmp/kryocursor-test", "test-theme", "24,48")
    let s = xcParseFile("/tmp/kryocursor-test/test-theme/cursors/left_ptr")
    check(toInt(getField(s, "ok")) == 1, "theme xcursor parse")
    check(xcCount(s) == 2, "theme image count")
    check(xcSize(s, 0) == 24, "theme first nominal")
    check(fileExists("/tmp/kryocursor-test/test-theme/index.theme") == 1, "index.theme")
    check(fileExists("/tmp/kryocursor-test/test-theme/manifest.hl") == 1, "manifest.hl")
    check(fileExists("/tmp/kryocursor-test/test-theme/hyprcursors/left_ptr.hyprcursor") == 1, "hyprcursor zip")

    // Resize + hotspot rewrite.
    let r = xcScaleSet(s, xcClosest(s, 32), 32)
    check(xcSize(r, 0) == 32 && xcW(r, 0) == 32, "resize")
    let h = xcSetHotspot(r, 32, 5, 6)
    check(xcXHot(h, 0) == 5 && xcYHot(h, 0) == 6, "hotspot")

    print("kryocursor tests ok")
}
