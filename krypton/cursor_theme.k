// cursor_theme.k — built-in KryptOS cursor theme + theme installer.
module cursor_theme

import "xcursor.k"
import "imgwrite.k"

func themeShapes() { emit "left_ptr,watch,text,crosshair" }

func themeArt(name) {
    if name == "left_ptr" { emit "X.......................\nXX......................\nXXX.....................\nXXXX....................\nXXXXX...................\nXXXXXX..................\nXXXXXXX.................\nXXXXXXXX................\nXXXXXXXXX...............\nXXXXXXXXXX..............\nXXXXXXXXXXX.............\nXXXXXXXXXXXX............\nXXXXXXXXXXX.............\nXXXXXX..................\nXXXX..XX................\nXX.X...XX...............\nX..X....X...............\n...X....................\n........................\n........................\n........................\n........................\n........................\n........................" }
    if name == "watch" { emit ".......XXXXXXXX.........\n.....XX........XX.......\n....X............X......\n...X......X.......X.....\n..X.......X.......X.....\n..X.......X.......X.....\n.X........X........X....\n.X........X........X....\n.X........XXXXX....X....\n.X.................X....\n.X.................X....\n.X.................X....\n.X.................X....\n.X.................X....\n..X...............X.....\n..X......X........X.....\n...X......X.......X.....\n....X......XX....X......\n.....XX........XX.......\n.......XXXXXXXX.........\n........................\n........................\n........................\n........................" }
    if name == "text" { emit "......XXXXXXXX..........\n..XXXXXXXXXXXXXXXX......\n......XXXXXXXX..........\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n........X...............\n......XXXXXXXX..........\n..XXXXXXXXXXXXXXXX......\n......XXXXXXXX..........\n........................\n........................\n........................\n........................\n........................" }
    if name == "crosshair" { emit "........................\n........................\n........X...X...........\n........X...X...........\n........X...X...........\n........X...X...........\nXXX.....XXXXX.....XXX...\nXXX....XXXXXXX....XXX...\nXXX.....XXXXX.....XXX...\n........X...X...........\n........X...X...........\n........X...X...........\n........X...X...........\n........X...X...........\n........................\n........................\n........................\n........................\n........................\n........................\n........................\n........................\n........................\n........................" }
    emit ""
}

func themeHX(name) {
    if name == "left_ptr" { emit 1 }
    if name == "watch" { emit 12 }
    if name == "text" { emit 11 }
    if name == "crosshair" { emit 11 }
    emit 0
}

func themeHY(name) {
    if name == "left_ptr" { emit 1 }
    if name == "watch" { emit 12 }
    if name == "text" { emit 12 }
    if name == "crosshair" { emit 11 }
    emit 0
}

func csvStrAt(csv, idx) {
    let n = len(csv)
    let cur = 0
    let lo = 0
    let i = 0
    while i <= n {
        if i == n || charCode(csv[i]) == 44 {
            if cur == idx { emit substring(csv, lo, i) }
            cur = cur + 1
            lo = i + 1
        }
        i = i + 1
    }
    emit ""
}

func themeBuildShape(rows, sizes, hx, hy) {
    let set = xcNew()
    let i = 0
    while i < csvCount(sizes) {
        set = xcMerge(set, xcArtImage(rows, csvAt(sizes, i), hx, hy, 0))
        i = i + 1
    }
    emit set
}

// Generate the built-in KryptOS Minimal theme at the requested sizes.
func themeGenerate(outDir, themeName, sizes) {
    mkdirp(outDir + "/" + themeName + "/cursors")
    let shapes = themeShapes()
    let i = 0
    while i < csvCount(shapes) {
        let shape = csvStrAt(shapes, i)
        let set = themeBuildShape(themeArt(shape), sizes, themeHX(shape), themeHY(shape))
        xcWrite(set, outDir + "/" + themeName + "/cursors/" + shape)
        i = i + 1
    }
    let base = outDir + "/" + themeName
    exec("cp -f " + shq(base + "/cursors/left_ptr") + " " + shq(base + "/cursors/arrow") + " 2>/dev/null")
    exec("cp -f " + shq(base + "/cursors/left_ptr") + " " + shq(base + "/cursors/top_left_arrow") + " 2>/dev/null")
    writeFile(base + "/index.theme", "[Icon Theme]\nName=KryptOS Minimal\nInherits=default\n")
    emit base
}

// Copy a generated theme into ~/.icons (default) or /usr/share/icons.
func themeInstall(themeDir, system) {
    let root = environ("HOME") + "/.icons"
    if system == 1 { root = "/usr/share/icons" }
    mkdirp(root)
    exec("cp -a " + shq(themeDir) + " " + shq(root) + "/ 2>/dev/null")
    emit root
}

// List theme directories (those carrying an index.theme) under one root.
func themeList(root) {
    emit exec("find " + shq(root) + " -maxdepth 2 -name index.theme -printf '%h\\n' 2>/dev/null | sort")
}

func shapeNames() { emit "X_cursor,arrow,based_arrow_down,based_arrow_up,boat,bogosity,bottom_left_corner,bottom_right_corner,bottom_side,bottom_tee,box_spiral,center_ptr,circle,clock,coffee_mug,cross,cross_reverse,crosshair,diamond_cross,dot,dotbox,double_arrow,draft_large,draft_small,draped_box,exchange,fleur,gobbler,gumby,hand1,hand2,heart,icon,iron_cross,left_ptr,left_side,left_tee,leftbutton,ll_angle,lr_angle,man,middlebutton,mouse,pencil,pirate,plus,question_arrow,right_ptr,right_side,right_tee,rightbutton,rtl_logo,sailboat,sb_down_arrow,sb_h_double_arrow,sb_left_arrow,sb_right_arrow,sb_up_arrow,sb_v_double_arrow,shuttle,sizing,spider,spraycan,star,target,tcross,top_left_arrow,top_left_corner,top_right_corner,top_side,top_tee,trek,ul_angle,umbrella,ur_angle,watch,xterm" }

func shapeId(name) {
    if name == "X_cursor" { emit 0 }
    if name == "arrow" { emit 2 }
    if name == "based_arrow_down" { emit 4 }
    if name == "based_arrow_up" { emit 6 }
    if name == "boat" { emit 8 }
    if name == "bogosity" { emit 10 }
    if name == "bottom_left_corner" { emit 12 }
    if name == "bottom_right_corner" { emit 14 }
    if name == "bottom_side" { emit 16 }
    if name == "bottom_tee" { emit 18 }
    if name == "box_spiral" { emit 20 }
    if name == "center_ptr" { emit 22 }
    if name == "circle" { emit 24 }
    if name == "clock" { emit 26 }
    if name == "coffee_mug" { emit 28 }
    if name == "cross" { emit 30 }
    if name == "cross_reverse" { emit 32 }
    if name == "crosshair" { emit 34 }
    if name == "diamond_cross" { emit 36 }
    if name == "dot" { emit 38 }
    if name == "dotbox" { emit 40 }
    if name == "double_arrow" { emit 42 }
    if name == "draft_large" { emit 44 }
    if name == "draft_small" { emit 46 }
    if name == "draped_box" { emit 48 }
    if name == "exchange" { emit 50 }
    if name == "fleur" { emit 52 }
    if name == "gobbler" { emit 54 }
    if name == "gumby" { emit 56 }
    if name == "hand1" { emit 58 }
    if name == "hand2" { emit 60 }
    if name == "heart" { emit 62 }
    if name == "icon" { emit 64 }
    if name == "iron_cross" { emit 66 }
    if name == "left_ptr" { emit 68 }
    if name == "left_side" { emit 70 }
    if name == "left_tee" { emit 72 }
    if name == "leftbutton" { emit 74 }
    if name == "ll_angle" { emit 76 }
    if name == "lr_angle" { emit 78 }
    if name == "man" { emit 80 }
    if name == "middlebutton" { emit 82 }
    if name == "mouse" { emit 84 }
    if name == "pencil" { emit 86 }
    if name == "pirate" { emit 88 }
    if name == "plus" { emit 90 }
    if name == "question_arrow" { emit 92 }
    if name == "right_ptr" { emit 94 }
    if name == "right_side" { emit 96 }
    if name == "right_tee" { emit 98 }
    if name == "rightbutton" { emit 100 }
    if name == "rtl_logo" { emit 102 }
    if name == "sailboat" { emit 104 }
    if name == "sb_down_arrow" { emit 106 }
    if name == "sb_h_double_arrow" { emit 108 }
    if name == "sb_left_arrow" { emit 110 }
    if name == "sb_right_arrow" { emit 112 }
    if name == "sb_up_arrow" { emit 114 }
    if name == "sb_v_double_arrow" { emit 116 }
    if name == "shuttle" { emit 118 }
    if name == "sizing" { emit 120 }
    if name == "spider" { emit 122 }
    if name == "spraycan" { emit 124 }
    if name == "star" { emit 126 }
    if name == "target" { emit 128 }
    if name == "tcross" { emit 130 }
    if name == "top_left_arrow" { emit 132 }
    if name == "top_left_corner" { emit 134 }
    if name == "top_right_corner" { emit 136 }
    if name == "top_side" { emit 138 }
    if name == "top_tee" { emit 140 }
    if name == "trek" { emit 142 }
    if name == "ul_angle" { emit 144 }
    if name == "umbrella" { emit 146 }
    if name == "ur_angle" { emit 148 }
    if name == "watch" { emit 150 }
    if name == "xterm" { emit 152 }
    emit -1
}

func shapeName(id) {
    if id == 0 { emit "X_cursor" }
    if id == 2 { emit "arrow" }
    if id == 4 { emit "based_arrow_down" }
    if id == 6 { emit "based_arrow_up" }
    if id == 8 { emit "boat" }
    if id == 10 { emit "bogosity" }
    if id == 12 { emit "bottom_left_corner" }
    if id == 14 { emit "bottom_right_corner" }
    if id == 16 { emit "bottom_side" }
    if id == 18 { emit "bottom_tee" }
    if id == 20 { emit "box_spiral" }
    if id == 22 { emit "center_ptr" }
    if id == 24 { emit "circle" }
    if id == 26 { emit "clock" }
    if id == 28 { emit "coffee_mug" }
    if id == 30 { emit "cross" }
    if id == 32 { emit "cross_reverse" }
    if id == 34 { emit "crosshair" }
    if id == 36 { emit "diamond_cross" }
    if id == 38 { emit "dot" }
    if id == 40 { emit "dotbox" }
    if id == 42 { emit "double_arrow" }
    if id == 44 { emit "draft_large" }
    if id == 46 { emit "draft_small" }
    if id == 48 { emit "draped_box" }
    if id == 50 { emit "exchange" }
    if id == 52 { emit "fleur" }
    if id == 54 { emit "gobbler" }
    if id == 56 { emit "gumby" }
    if id == 58 { emit "hand1" }
    if id == 60 { emit "hand2" }
    if id == 62 { emit "heart" }
    if id == 64 { emit "icon" }
    if id == 66 { emit "iron_cross" }
    if id == 68 { emit "left_ptr" }
    if id == 70 { emit "left_side" }
    if id == 72 { emit "left_tee" }
    if id == 74 { emit "leftbutton" }
    if id == 76 { emit "ll_angle" }
    if id == 78 { emit "lr_angle" }
    if id == 80 { emit "man" }
    if id == 82 { emit "middlebutton" }
    if id == 84 { emit "mouse" }
    if id == 86 { emit "pencil" }
    if id == 88 { emit "pirate" }
    if id == 90 { emit "plus" }
    if id == 92 { emit "question_arrow" }
    if id == 94 { emit "right_ptr" }
    if id == 96 { emit "right_side" }
    if id == 98 { emit "right_tee" }
    if id == 100 { emit "rightbutton" }
    if id == 102 { emit "rtl_logo" }
    if id == 104 { emit "sailboat" }
    if id == 106 { emit "sb_down_arrow" }
    if id == 108 { emit "sb_h_double_arrow" }
    if id == 110 { emit "sb_left_arrow" }
    if id == 112 { emit "sb_right_arrow" }
    if id == 114 { emit "sb_up_arrow" }
    if id == 116 { emit "sb_v_double_arrow" }
    if id == 118 { emit "shuttle" }
    if id == 120 { emit "sizing" }
    if id == 122 { emit "spider" }
    if id == 124 { emit "spraycan" }
    if id == 126 { emit "star" }
    if id == 128 { emit "target" }
    if id == 130 { emit "tcross" }
    if id == 132 { emit "top_left_arrow" }
    if id == 134 { emit "top_left_corner" }
    if id == 136 { emit "top_right_corner" }
    if id == 138 { emit "top_side" }
    if id == 140 { emit "top_tee" }
    if id == 142 { emit "trek" }
    if id == 144 { emit "ul_angle" }
    if id == 146 { emit "umbrella" }
    if id == 148 { emit "ur_angle" }
    if id == 150 { emit "watch" }
    if id == 152 { emit "xterm" }
    emit ""
}
func pad6(v) {
    let digits = v + ""
    let need = 6 - len(digits)
    let out = sbNew()
    while need > 0 {
        out = sbAppend(out, "0")
        need = need - 1
    }
    out = sbAppend(out, digits)
    emit sbToString(out)
}

func f6(n, d) {
    let scaled = (n * 1000000 + d / 2) / d
    emit (scaled / 1000000) + "." + pad6(scaled % 1000000)
}

// Generate the native Hyprland format: one ZIP per shape, each holding
// meta.hl plus stored-deflate PNGs at every requested size.
func themeGenerateHypr(outDir, themeName, sizes) {
    let root = outDir + "/" + themeName
    mkdirp(root + "/hyprcursors")
    writeFile(root + "/manifest.hl", "name = KryptOS Minimal\ndescription = Minimal cursor set for KryptOS (Wayland-native)\nversion = 1.0\ncursors_directory = hyprcursors\nauthor = KryptOS\n")
    let shapes = themeShapes()
    let i = 0
    while i < csvCount(shapes) {
        let shape = csvStrAt(shapes, i)
        let rows = themeArt(shape)
        let hx = themeHX(shape)
        let hy = themeHY(shape)
        let meta = "hotspot_x = " + f6(hx, 24) + "\nhotspot_y = " + f6(hy, 24) + "\nresize_algorithm = nearest\n"
        let ti = 0
        while ti < csvCount(sizes) {
            let size = csvAt(sizes, ti)
            meta = meta + "define_size = " + (size + "") + ", " + shape + "_" + (size + "") + ".png\n"
            ti = ti + 1
        }
        let z2 = zipNew()
        z2 = zipAdd(z2, "meta.hl", asciiHex(meta))
        ti = 0
        while ti < csvCount(sizes) {
            let size = csvAt(sizes, ti)
            z2 = zipAdd(z2, shape + "_" + (size + "") + ".png", pngArt(rows, size))
            ti = ti + 1
        }
        writeBytes(root + "/hyprcursors/" + shape + ".hyprcursor", zipFinish(z2))
        i = i + 1
    }
    emit root
}
