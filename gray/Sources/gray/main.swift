import Foundation
import ImageIO
func pixels(_ image: CGImage) -> [UInt8]? {
    let raw = [UInt8](image.dataProvider!.data! as Data), step = image.bitsPerPixel / 8
    guard image.bitsPerComponent == 16, step == 4 || step == 2 else { return nil }
    let little = image.bitmapInfo.contains(.byteOrder16Little), info = image.alphaInfo
    guard step == 2 || info == .last || info == .premultipliedLast else { return nil }
    var out: [UInt8] = []
    for y in 0..<image.height { for x in 0..<image.width {
        let at = y * image.bytesPerRow + x * step
        guard at + step <= raw.count else { return nil }
        func word(_ i: Int) -> Double { Double(little ? Int(raw[i]) | Int(raw[i + 1]) << 8 : Int(raw[i]) << 8 | Int(raw[i + 1])) / 65535 }
        let g = word(at), a = step == 4 ? word(at + 2) : 1, v = UInt8((g * (info == .last ? a : 1) * 255).rounded())
        out += [v, v, v, UInt8((a * 255).rounded())]
    } }
    return out
}
func near(_ a: [UInt8]?, _ b: [UInt8]) -> String { guard let a else { return "unreadable" }; return a.count == b.count && !zip(a, b).contains { abs(Int($0) - Int($1)) > 1 } ? "same" : "different" }
var table: [String: Int] = [:]
for line in try String(contentsOfFile: ProcessInfo.processInfo.environment["PNGVEC"]!, encoding: .utf8).split(separator: "\n") {
    let p = line.split(separator: " "); let png = Data(base64Encoded: String(p[3]))!
    guard png[24] == 16, png[25] == 0 || png[25] == 4 else { continue }
    let b = GLTFPNG.rgba([UInt8](png), maxSourcePixels: 100000)!, mine = Array(b.pixels), w = b.width * 4
    let a = GLTFImageIODecoder.rgba(png, maxDimension: 64, maxSourcePixels: 100000)!, drawn = [UInt8](a.pixels)
    let s = CGImageSourceCreateWithData(png as CFData, nil)!, full = CGImageSourceCreateImageAtIndex(s, 0, nil)!
    let c = CGContext(data: nil, width: b.width, height: b.height, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(full, in: CGRect(x: 0, y: 0, width: b.width, height: b.height))
    let direct = [UInt8](Data(bytes: c.data!, count: mine.count))
    let lost = near(drawn, mine) == "different" ? (near(Array(drawn.prefix(w)), Array(mine.prefix(w))) == "same" && !drawn.dropFirst(w).contains { $0 != 0 } ? "first row right, rest empty" : "other") : "-"
    let key = "kind \(png[25]) trns \(png.range(of: Data("tRNS".utf8)) != nil) oneRow \(b.height == 1) | drawn thumbnail \(near(drawn, mine)) (\(lost)) | drawn full \(near(direct, mine)) | Apple's own pixels \(near(pixels(full), mine))"
    table[key, default: 0] += 1
}
for (k, v) in table.sorted(by: { $0.key < $1.key }) { print("GRAY", v, k) }
