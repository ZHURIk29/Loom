import CoreImage
import LoomAppKit
import XCTest
@testable import TelegramHelpers

final class QRCodeTests: XCTestCase {
    func testDrawnCodesScan() throws {
        let detector = try XCTUnwrap(CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]))
        for payload in ["tg://login?token=AQJ0ZWxlZ3JhbS1sb2dpbi10b2tlbg", "https://t.me/proxy?server=proxy.example.org&port=443&secret=" + String(repeating: "dd", count: 60)] {
            for side in [CGFloat(186), 256, 768] {
                let image = try XCTUnwrap(QRCode.image(payload, ink: .black, paper: .white, emblem: nil, side: side, radius: 10, scale: 2))
                XCTAssertEqual([image.width, image.height], [Int(side * 2), Int(side * 2)])
                let found = detector.features(in: CIImage(cgImage: image).transformed(by: CGAffineTransform(translationX: 40, y: 40)).composited(over: CIImage(color: .white).cropped(to: CGRect(x: 0, y: 0, width: side * 2 + 80, height: side * 2 + 80))))
                XCTAssertEqual(found.compactMap { ($0 as? CIQRCodeFeature)?.messageString }, [payload])
            }
        }
        XCTAssertNil(QRCode.image("", ink: .black, paper: .white, emblem: nil, side: 256))
    }

    func testMatrixKeepsOneLightModuleAroundTheCode() throws {
        for (level, payload, modules) in [("L", "ton://transfer/a", 21), ("M", "https://t.me/telegram", 25), ("Q", "ton://transfer/a", 25), ("H", "HELLO WORLD", 25)] {
            guard case let .record(code) = QRCode.matrix(payload, level: level, scale: 2), case let .list(rows)? = code["rows"] else { return XCTFail(payload) }
            let size = modules + 2
            XCTAssertEqual(code["size"], .int(size))
            XCTAssertEqual(code["scale"], .double(2))
            XCTAssertEqual(rows.count, size)
            XCTAssertEqual(rows.first, .list(Array(repeating: .int(0), count: size)))
            XCTAssertEqual(rows.last, rows.first)
            for case let .list(row) in rows {
                XCTAssertEqual([row.count, row.first == .int(0) ? 0 : 1, row.last == .int(0) ? 0 : 1], [size, 0, 0])
            }
            guard case let .list(top) = rows[1], case let .list(bottom) = rows[modules] else { return XCTFail(payload) }
            let finder = Array(repeating: Value.int(1), count: 7) + [.int(0)]
            XCTAssertEqual(Array(top[1 ... 8]), finder)
            XCTAssertEqual(Array(top[(modules - 7) ... modules]), finder.reversed())
            XCTAssertEqual(Array(bottom[1 ... 8]), finder)
        }
    }

    func testMatrixRejectsWhatACodeCannotHold() {
        XCTAssertEqual(QRCode.matrix("", scale: 1), .null)
        XCTAssertEqual(QRCode.matrix("Привет", scale: 1), .null)
        XCTAssertEqual(QRCode.matrix("https://t.me/telegram", level: "Z", scale: 1), .null)
        XCTAssertEqual(QRCode.matrix(String(repeating: "a", count: 2332), scale: 1), .null)
    }
}
