// kryocursor — pure-Krypton Xcursor theme tool.
//
//   kryocursor generate OUT [THEME] [SIZES]
//   kryocursor info FILE
//   kryocursor validate FILE...
//   kryocursor resize IN OUT SIZE[,SIZE...]
//   kryocursor hotspot IN OUT SIZE X Y
//   kryocursor compose OUT SIZE XHOT YHOT FILE[,FILE...] [DELAY[,DELAY...]]
//   kryocursor import-ppm IN.ppm OUT SIZE XHOT YHOT [DELAY]
//   kryocursor export-ppm FILE SIZE OUT.ppm
//   kryocursor install THEMEDIR [--system]
//   kryocursor shapes
//   kryocursor version
//
// No X11, no libXcursor, no C: reads/writes the documented Xcursor format.
import "xcursor.k"
import "cursor_theme.k"

func an(i) { emit toInt(arg(i) + "") }

func usage() {
    print("kryocursor 0.1 — pure-Krypton Xcursor theme tool")
    print("")
    print("  kryocursor generate OUT [THEME] [SIZES]")
    print("  kryocursor info FILE")
    print("  kryocursor validate FILE...")
    print("  kryocursor resize IN OUT SIZE[,SIZE...]")
    print("  kryocursor hotspot IN OUT SIZE X Y")
    print("  kryocursor compose OUT SIZE XHOT YHOT FILE[,FILE...] [DELAY[,DELAY...]]")
    print("  kryocursor import-ppm IN.ppm OUT SIZE XHOT YHOT [DELAY]")
    print("  kryocursor export-ppm FILE SIZE OUT.ppm")
    print("  kryocursor install THEMEDIR [--system]")
    print("  kryocursor shapes")
    print("  kryocursor version")
}

func mustSet(path) {
    let s = xcParseFile(path)
    if toInt(getField(s, "ok")) == 0 {
        print("kryocursor: " + path + ": " + getField(s, "err"))
        exit(1)
    }
    emit s
}

func cmdInfo(path) {
    let s = mustSet(path)
    let n = xcCount(s)
    print("file:   " + path)
    print("images: " + (n + ""))
    let i = 0
    while i < n {
        print("  [" + (i + "") + "] nominal=" + (xcSize(s, i) + "") + " " + (xcW(s, i) + "") + "x" + (xcH(s, i) + "") + " hotspot=" + (xcXHot(s, i) + "") + "," + (xcYHot(s, i) + "") + " delay=" + (xcDelay(s, i) + "ms"))
        i = i + 1
    }
}

func cmdValidate(argc) {
    let bad = 0
    let i = 1
    while i < argc {
        let path = arg(i)
        let s = xcParseFile(path)
        if toInt(getField(s, "ok")) == 0 {
            print("FAIL " + path + ": " + getField(s, "err"))
            bad = bad + 1
        } else {
            print("OK   " + path + " (" + (xcCount(s) + "") + " images)")
        }
        i = i + 1
    }
    if bad > 0 { exit(1) }
}

func cmdGenerate(argc) {
    let out = arg(1)
    let name = "kryptos-cursors"
    let sizes = "24,48"
    if argc > 2 { if arg(2) != "--sizes" { name = arg(2) } }
    if argc > 3 { sizes = arg(3) }
    if argc > 2 { if arg(2) == "--sizes" { sizes = arg(3) } }
    let base = themeGenerate(out, name, sizes)
    themeGenerateHypr(out, name, sizes)
    print("theme written to " + base + " (xcursor + hyprcursor)")
}

func cmdResize(argc) {
    let s = mustSet(arg(1))
    let targets = arg(3)
    let out = xcNew()
    let i = 0
    while i < csvCount(targets) {
        let target = csvAt(targets, i)
        if target > 0 {
            let nom = xcClosest(s, target)
            out = xcMerge(out, xcScaleSet(s, nom, target))
        }
        i = i + 1
    }
    if xcCount(out) == 0 {
        print("kryocursor: no images produced")
        exit(1)
    }
    xcWrite(out, arg(2))
    print("wrote " + arg(2) + " (" + (xcCount(out) + "") + " images)")
}

func cmdHotspot(argc) {
    let s = mustSet(arg(1))
    let size = an(3)
    let x = an(4)
    let y = an(5)
    let nom = xcClosest(s, size)
    let out = xcSetHotspot(s, nom, x, y)
    xcWrite(out, arg(2))
    print("hotspot " + (x + "") + "," + (y + "") + " applied to nominal " + (nom + "") + " -> " + arg(2))
}

func cmdCompose(argc) {
    let out = xcNew()
    let size = an(2)
    let xhot = an(3)
    let yhot = an(4)
    let files = arg(5)
    let delays = ""
    if argc > 6 { delays = arg(6) }
    let i = 0
    while i < csvCount(files) {
        let f = csvStrAt(files, i)
        let s = mustSet(f)
        let nom = xcClosest(s, size)
        let frame = xcScaleSet(s, nom, size)
        let d = 0
        if delays != "" && i < csvCount(delays) { d = csvAt(delays, i) }
        frame = xcDelayAll(frame, d)
        out = xcMerge(out, frame)
        i = i + 1
    }
    let fixed = xcSetHotspot(out, size, xhot, yhot)
    xcWrite(fixed, arg(1))
    print("composed " + arg(1) + " (" + (xcCount(fixed) + "") + " frames)")
}

func cmdImportPPM(argc) {
    let ppm = ppmParseFile(arg(1))
    if toInt(getField(ppm, "ok")) == 0 {
        print("kryocursor: " + arg(1) + ": " + getField(ppm, "err"))
        exit(1)
    }
    let sz = an(3)
    let xh = an(4)
    let yh = an(5)
    let delay = 0
    if argc > 7 { delay = an(7) }
    let s = xcFromPPM(ppm, sz, xh, yh, delay)
    xcWrite(s, arg(2))
    print("imported " + arg(1) + " -> " + arg(2))
}

func cmdExportPPM(argc) {
    let s = mustSet(arg(1))
    let nom = xcClosest(s, an(2))
    let idx = firstAt(s, nom)
    xcWritePPM(s, idx, arg(3))
    print("wrote " + arg(3) + " (" + (nom + "px nominal") + ")")
}

func firstAt(s, nom) {
    let i = 0
    while i < xcCount(s) {
        if xcSize(s, i) == nom { emit i }
        i = i + 1
    }
    emit 0
}

func cmdInstall(argc) {
    let system = 0
    let i = 2
    while i < argc {
        if arg(i) == "--system" { system = 1 }
        i = i + 1
    }
    let dest = themeInstall(arg(1), system)
    print("installed into " + dest)
}

func cmdShapes() {
    let names = shapeNames()
    let i = 0
    while i < csvCount(names) {
        let name = csvStrAt(names, i)
        print(name + " " + (shapeId(name) + ""))
        i = i + 1
    }
}

just run {
    let argc = argCount()
    if argc == 0 { usage()  exit(2) }
    let cmd = arg(0)
    if cmd == "generate" { cmdGenerate(argc) }
    else if cmd == "info" { cmdInfo(arg(1)) }
    else if cmd == "validate" { cmdValidate(argc) }
    else if cmd == "resize" { cmdResize(argc) }
    else if cmd == "hotspot" { cmdHotspot(argc) }
    else if cmd == "compose" { cmdCompose(argc) }
    else if cmd == "import-ppm" { cmdImportPPM(argc) }
    else if cmd == "export-ppm" { cmdExportPPM(argc) }
    else if cmd == "install" { cmdInstall(argc) }
    else if cmd == "shapes" { cmdShapes() }
    else if cmd == "version" { print("kryocursor 0.1") }
    else if cmd == "--help" || cmd == "-h" || cmd == "help" { usage() }
    else { usage()  exit(2) }
}
