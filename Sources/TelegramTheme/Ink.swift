import CoreGraphics
import Foundation
import LoomAppKit
import LoomCompiler

public enum TelegramThemeInk {
    case qrCode
    private static let document = try! Document(data: LoomCompiler.compile(source).encoded())
    public func renderIfPossible<Result>(state: [String: Value], theme: LoomTheme, images: [String: LoomPixelImage] = [:], _ make: (LoomContextInk) -> Result?) -> Result? {
        let ink = LoomContextInk(document: Self.document, trust: .app)
        ink.prepare(state: state, size: CGSize(width: CGFloat.infinity, height: CGFloat.infinity), theme: theme, images: images, labels: [:])
        return make(ink)
    }
}

private let source = #"""
let curve = 0.552284749831
let rowsPerPath = 6

state code = ["size": 0, "rows": [], "scale": 1]
state side = 0
state radius = 0
state ink = "#000000"
state paper = "#ffffff"
state shield = false

func pair(x, y) = fixed(x, 3) + " " + fixed(y, 3)
func bend(a, b, c, d, e, f) = "c" + pair(a, b) + " " + pair(c, d) + " " + pair(e, f)
func down(value) = floor(value * code.scale) / code.scale

func layout() {
    let n = code.size
    let module = down(side / n)
    let share = round(n * 0.297)
    let cut = min(23, n == 39 ? 11 : share % 2 == 0 ? share + 1 : share)
    let from = floor((n - cut) / 2)
    return ["n": n, "module": module, "pad": round((side - module * n) / 2 * code.scale) / code.scale, "from": from, "to": from + cut - 1, "cutout": module * (cut - 2)]
}
func bends(r) {
    let k = curve * r
    return [bend(k, 0, r, r - k, r, r), bend(0, k, k - r, r, 0 - r, r), bend(0 - k, 0, 0 - r, k - r, 0 - r, 0 - r), bend(0, 0 - k, r - k, 0 - r, r, 0 - r)]
}
func span(s, r, from, to) = fixed(s - (from ? r : 0) - (to ? r : 0), 3)
func plate(s, r, tl, tr, br, bl) {
    let arc = bends(r)
    return "h" + span(s, r, tl, tr) + (tr ? arc[0] : "") + "v" + span(s, r, tr, br) + (br ? arc[1] : "") + "h-" + span(s, r, br, bl) + (bl ? arc[2] : "") + "v-" + span(s, r, bl, tl) + (tl ? arc[3] : "") + "z"
}
func rounded(x, y, s, r) = "M" + pair(x + r, y) + plate(s, r, true, true, true, true)
func notch(dx, dy) = "h" + fixed(dx, 3) + bend(0 - curve * dx, 0, 0 - dx, (1 - curve) * dy, 0 - dx, dy) + "z"
func hole(x, y, s, r) {
    let arc = [bend(0 - curve * r, 0, 0 - r, (1 - curve) * r, 0 - r, r), bend(0, curve * r, (1 - curve) * r, r, r, r), bend(curve * r, 0, r, (curve - 1) * r, r, 0 - r), bend(0, 0 - curve * r, (curve - 1) * r, 0 - r, 0 - r, 0 - r)]
    let gap = fixed(s - r * 2, 3)
    return "M" + pair(x + r, y) + arc[0] + "v" + gap + arc[1] + "h" + gap + arc[2] + "v-" + gap + arc[3] + "z"
}
func finder(g, frame, right, bottom) {
    let s = g.module
    let far = (g.n - 2) * s - frame
    let x = g.pad + (right ? far : s) + s / 2
    let y = side - g.pad - (bottom ? s : far) - s / 2 - frame
    let dot = frame - s * 3
    return rounded(x - s / 2, y - s / 2, frame + s, frame / 3.5 + s / 2) + hole(x + s / 2, y + s / 2, frame - s, max(0, frame / 3.5 - s / 2)) + rounded(x + s * 1.5, y + s * 1.5, dot, dot / 3.5)
}
func filled(g, x, y, up, right, bottom, left) = "M" + (up + left == 0 ? g.inner[x] : g.at[x]) + " " + g.at[y]
    + g.plates[(up + left == 0 ? 1 : 0) + (up + right == 0 ? 2 : 0) + (bottom + right == 0 ? 4 : 0) + (bottom + left == 0 ? 8 : 0)]
func empty(g, x, y, up, right, bottom, left, above, below) = up + right + bottom + left < 2 ? ""
    : (up + left + above[x] == 3 ? "M" + g.at[x] + " " + g.at[y] + g.notches[0] : "") + (up + right + above[x + 2] == 3 ? "M" + g.at[x + 1] + " " + g.at[y] + g.notches[1] : "")
        + (bottom + right + below[x + 2] == 3 ? "M" + g.at[x + 1] + " " + g.at[y + 1] + g.notches[2] : "") + (bottom + left + below[x] == 3 ? "M" + g.at[x] + " " + g.at[y + 1] + g.notches[3] : "")
func cell(g, x, y, above, row, below) = (y <= g.marker || y > g.far) && (x <= g.marker || y <= g.marker && x > g.far) ? ""
    : row[x + 1] == 1 ? filled(g, x, y, above[x + 1], row[x + 2], below[x + 1], row[x]) : empty(g, x, y, above[x + 1], row[x + 2], below[x + 1], row[x], above, below)
func modules(g) {
    let n = g.n
    let s = g.module
    let q = s / 4
    let blank = map(range(0, n + 2), i => 0)
    let grid = [blank] + map(range(0, n), y => [0] + (y > g.from && y < g.to ? map(range(0, n), x => x > g.from && x < g.to ? 0 : code.rows[y][x]) : code.rows[y]) + [0]) + [blank]
    let gap = first(range(1, n), i => grid[2][i + 1] == 0)
    let marker = gap == nil ? 0 : gap - 1
    let frame = down((marker - 1) * s * 1.05)
    let parts = ["n": n, "marker": marker, "far": n - marker - 2, "at": map(range(0, n + 1), x => fixed(g.pad + x * s, 2)), "inner": map(range(0, n), x => fixed(g.pad + x * s + s / 3, 2)),
                 "plates": map(range(0, 16), i => plate(s, s / 3, i % 2 == 1, floor(i / 2) % 2 == 1, floor(i / 4) % 2 == 1, i > 7)), "notches": [notch(q, q), notch(0 - q, q), notch(0 - q, 0 - q), notch(q, 0 - q)]]
    let lines = map(range(0, n), y => join(map(range(0, n), x => cell(parts, x, y, grid[y], grid[y + 1], grid[y + 2])), ""))
    let paths = map(range(0, ceil(n / rowsPerPath)), i => join(slice(lines, i * rowsPerPath, min(n, (i + 1) * rowsPerPath)), ""))
    return map(marker == 0 ? paths : paths + [finder(g, frame, false, false) + finder(g, frame, true, false) + finder(g, frame, false, true)], path => "M0 0L0 0" + path + "M" + pair(side, side))
}

component QrCodeStill(modules, side, ink, paper, cutout, radius = 0, shield = false) {
    let k = cutout * 0.01111
    ZStack(alignment: .center) {
        for path, index in modules key index {
            Path(path).fill(ink).frame(width: side, height: side)
        }
        if shield {
            ZStack(alignment: .topLeading) {
                Path("M0 40C0 20.3664 20.1231 0 32.5 0C44.8769 0 65 20.3664 65 40V64.9978L32.5 79L0 64.9978Z").fill(ink).frame(width: 65 * k, height: 79 * k)
                Path("M7.0361 43.5567L18.9837 32.8351L32.5 39.8711L45.8888 32.8351L57.9639 43.5567V60L32.5 71L7.0361 60Z").fill(paper).frame(width: 50.9278 * k, height: 38.1649 * k).offset(x: 7.0361 * k, y: 32.8351 * k)
                Path("M24.1237 50.5928H40.8763V60.9794L32.5 64.0929L24.1237 60.9794Z").fill(ink).frame(width: 16.7526 * k, height: 13.5001 * k).offset(x: 24.1237 * k, y: 50.5928 * k)
            }.frame(width: 65 * k, height: 79 * k).pixelSnap(false)
        } else {
            Image("emblem").contentMode("fit").frame(width: cutout - 3, height: cutout - 3).pixelSnap(false)
        }
    }.frame(width: side, height: side).background(paper).cornerRadius(radius).clip().accessibility(role: "none")
}

ZStack(alignment: .topLeading) {
    if code.size > 0 {
        let g = layout()
        QrCodeStill(modules: modules(g), side: side, ink: ink, paper: paper, cutout: g.cutout, radius: radius, shield: shield)
    }
}.frame(width: side, height: side)

"""#
