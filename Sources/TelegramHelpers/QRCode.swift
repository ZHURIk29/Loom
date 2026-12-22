import Foundation
import FoundationUtils
import LoomAppKit
import TelegramTheme
import Colors

public enum QRCode {
    private static let quietZone = 1

    public static func matrix(_ payload: String, level: String = "M", scale: CGFloat) -> Value {
        guard let correction = QRCodeEncoder.Correction(rawValue: level), let code = QRCodeEncoder(payload, correction: correction) else { return .null }
        let size = code.size + quietZone * 2
        let rows = (0 ..< size).map { y in Value.list((0 ..< size).map { x in .int(code[x - quietZone, y - quietZone] ? 1 : 0) }) }
        return .record(["size": .int(size), "rows": .list(rows), "scale": .double(Double(scale))])
    }

    public static func image(_ payload: String, ink: PlatformColor, paper: PlatformColor, emblem: LoomPixelImage?, side: CGFloat, radius: CGFloat = 0, scale: CGFloat = System.backingScale) -> LoomPixelImage? {
        let state: [String: Value] = ["code": matrix(payload, scale: scale), "side": .double(Double(side)), "radius": .double(Double(radius)),
                                      "ink": .string(ink.loomSRGBHex), "paper": .string(paper.loomSRGBHex), "shield": .bool(emblem == nil)]
        return state["code"] == .null ? nil : TelegramThemeInk.qrCode.renderIfPossible(state: state, theme: .light, images: emblem.map { ["emblem": $0] } ?? [:]) {
            $0.renderedImage(scale: scale, colorSpace: deviceColorSpace)
        }
    }
}
