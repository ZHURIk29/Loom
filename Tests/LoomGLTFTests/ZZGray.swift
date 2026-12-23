import Foundation
import XCTest
import ImageIO
@testable import LoomGLTF
final class ZZGray: XCTestCase {
    func testGray() throws {
        var shown = 0, table: [String: (Int, Int)] = [:]
        for line in try String(contentsOfFile: ProcessInfo.processInfo.environment["PNGVEC"]!, encoding: .utf8).split(separator: "\n") {
            let p = line.split(separator: " "); let png = Data(base64Encoded: String(p[3]))!
            guard png[24] == 16, png[25] == 0 || png[25] == 4 else { continue }
            let trns = png.range(of: Data("tRNS".utf8)) != nil
            let key = "kind \(png[25]) interlaced \(png[28]) trns \(trns)"
            let a = GLTFImageIODecoder.rgba(png, maxDimension: 64, maxSourcePixels: 100000)!, b = GLTFPNG.rgba([UInt8](png), maxSourcePixels: 100000)!
            let same = !zip(a.pixels, b.pixels).contains { abs(Int($0) - Int($1)) > 1 }
            var e = table[key] ?? (0, 0); e.0 += 1; e.1 += same ? 0 : 1; table[key] = e
            if !same, shown < 8, b.width * b.height < 40 { shown += 1
                let s = CGImageSourceCreateWithData(png as CFData, nil)!, full = CGImageSourceCreateImageAtIndex(s, 0, nil)!
                let raw = [UInt8](full.dataProvider!.data! as Data)
                print("GRAY", key, p[0], p[1], "apple", [UInt8](a.pixels.prefix(48)), "mine", b.pixels.prefix(48), "full", full.bitsPerComponent, full.bitsPerPixel, full.alphaInfo.rawValue, full.colorSpace?.name as Any, raw.prefix(32), p[3])
            }
        }
        for (k, v) in table.sorted(by: { $0.key < $1.key }) { print("GRAY table", k, "images", v.0, "different", v.1) }
    }
}
