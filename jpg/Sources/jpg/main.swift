import Foundation
import ImageIO
var table: [String: [Int]] = [:], sums: [String: (Double, Double)] = [:]
for line in try String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8).split(separator: "\n") {
    let p = line.split(separator: " "), d = Data(base64Encoded: String(p[4]))!, mine = GLTFJPEG.rgba([UInt8](d), maxSourcePixels: 1 << 20)
    var worst = -1
    if let mine, let s = CGImageSourceCreateWithData(d as CFData, nil), let i = CGImageSourceCreateImageAtIndex(s, 0, nil),
       let c = CGContext(data: nil, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: i.colorSpace?.model == .rgb ? i.colorSpace! : CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
        c.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
        let a = [UInt8](Data(bytes: c.data!, count: i.width * i.height * 4))
        if a.count == mine.pixels.count { let g = zip(a, mine.pixels).map { abs(Int($0) - Int($1)) }; worst = g.max()!; var s = sums[String(p[0])] ?? (0, 0); s.0 += Double(g.reduce(0, +)); s.1 += Double(g.count) * 0.75; sums[String(p[0])] = s }
    }
    var e = table[String(p[0])] ?? [0, 0, 0, 0, 0, 0]
    e[0] += 1; e[worst < 0 ? 1 : worst == 0 ? 2 : worst <= 3 ? 3 : 4] += 1; e[5] = max(e[5], worst); table[String(p[0])] = e
}
for (k, v) in table.sorted(by: { $0.key < $1.key }) { print("JPG", k, "files", v[0], "unread", v[1], "same", v[2], "upTo3", v[3], "more", v[4], "worst", v[5], "mean", sums[k].map { $0.0 / $0.1 } ?? -1) }
