import CoreImage
import LoomAppKit
import TelegramTheme
import XCTest
@testable import TelegramHelpers

private let context = CIContext(options: [.useSoftwareRenderer: true])

private func old(_ payload: String, _ level: String, _ scale: CGFloat) -> Value {
    guard !payload.isEmpty, let data = payload.data(using: .isoLatin1), let filter = CIFilter(name: "CIQRCodeGenerator") else { return .null }
    filter.setValue(data, forKey: "inputMessage")
    filter.setValue(level, forKey: "inputCorrectionLevel")
    guard let output = filter.outputImage, let image = context.createCGImage(output, from: output.extent) else { return .null }
    let size = image.width
    var pixels = [UInt8](repeating: 0, count: size * size * 4)
    let canvas = CGContext(data: &pixels, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    canvas.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
    let rows = (0 ..< size).map { y in Value.list((0 ..< size).map { .int(pixels[(y * size + $0) * 4] < 128 ? 1 : 0) }) }
    return .record(["size": .int(size), "rows": .list(rows), "scale": .double(Double(scale))])
}

private func size(_ value: Value) -> Int? {
    guard case let .record(code) = value, case let .int(size)? = code["size"] else { return nil }
    return size
}

final class CompareTests: XCTestCase {
    func testAgainstCoreImage() {
        var random = SystemRandomNumberGenerator()
        var texts = ["", "Привет", "é", "0", "HELLO WORLD", "https://t.me/telegram", String(repeating: "a", count: 2331), String(repeating: "a", count: 2332), String(repeating: "1", count: 7090)]
        for _ in 0 ..< 60 { texts.append("tg://login?token=" + Data((0 ..< 32).map { _ in UInt8.random(in: 0 ... 255, using: &random) }).base64EncodedString()) }
        for _ in 0 ..< 60 { texts.append("ton://transfer/" + String((0 ..< 48).map { _ in "ABCDEFGHabcdefgh0123456789-_".randomElement(using: &random)! })) }
        for length in stride(from: 1, to: 900, by: 23) { texts.append(String((0 ..< length).map { _ in "abcXYZ019:/?=&%é".randomElement(using: &random)! })) }
        var same = 0, codes = 0, wrong = 0
        for text in texts {
            for level in ["L", "M", "Q", "H"] {
                let before = old(text, level, 2), after = QRCode.matrix(text, level: level, scale: 2)
                if size(before) != size(after) { wrong += 1; print("DIFF", text.prefix(30), text.count, level, size(before) as Any, size(after) as Any) }
                if size(before) != nil { codes += 1; if before == after { same += 1 } }
            }
        }
        print("RESULT texts", texts.count, "codes", codes, "identical", same, "wrong size", wrong)
        XCTAssertEqual(wrong, 0)
        XCTAssertGreaterThan(same, codes / 2)
    }

    func testBothScanAfterDrawing() throws {
        let detector = try XCTUnwrap(CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]))
        var read = [0, 0], drawn = 0, samePixels = 0, sameMatrix = 0
        for index in 0 ..< 40 {
            let payload = "https://t.me/proxy?server=example\(index).org&port=\(1000 + index * 37)&secret=" + String(repeating: "\(index % 10)d", count: index * 2)
            let side: CGFloat = index % 2 == 0 ? 186 : 256
            let codes = [old(payload, "M", 2), QRCode.matrix(payload, scale: 2)]
            var images: [CGImage] = []
            for code in codes {
                let state: [String: Value] = ["code": code, "side": .double(Double(side)), "radius": .double(10), "ink": .string("#000000"), "paper": .string("#FFFFFF"), "shield": .bool(true)]
                images.append(try XCTUnwrap(TelegramThemeInk.qrCode.renderIfPossible(state: state, theme: .light) { $0.renderedImage(scale: 2) }))
            }
            drawn += 1
            if codes[0] == codes[1] { sameMatrix += 1 }
            if images[0].dataProvider?.data as Data? == images[1].dataProvider?.data as Data? { samePixels += 1 }
            for (which, image) in images.enumerated() {
                let page = CIImage(cgImage: image).transformed(by: CGAffineTransform(translationX: 40, y: 40)).composited(over: CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: side * 2 + 80, height: side * 2 + 80)))
                if detector.features(in: page).compactMap({ ($0 as? CIQRCodeFeature)?.messageString }) == [payload] { read[which] += 1 }
            }
        }
        print("RESULT drawn", drawn, "old read", read[0], "new read", read[1], "same matrix", sameMatrix, "same pixels", samePixels)
        XCTAssertGreaterThanOrEqual(read[1], read[0])
    }
}
