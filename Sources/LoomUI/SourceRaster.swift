import Foundation
import LoomCore

extension ImageLayer {
    func sourceRasterSpace(_ e: Element, _ source: LoomImageSource) -> LoomColorSpace? {
        guard rasterSpace !== LoomRasterSpace.sRGB, LoomRasterSpace.inRowGroup(e), source.drawsRowThumbInWindowSpace(e.style.image) else { return nil }
        return rasterSpace
    }
}
