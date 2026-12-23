import Foundation
import LoomCore

struct PointerHits {
    private var all: [(element: Element, local: CGPoint)] = []

    mutating func add(_ e: Element, at local: CGPoint) { all.append((e, local)) }

    func first(where match: (Element, CGPoint) -> Bool) -> (element: Element, local: CGPoint)? {
        all.first { match($0.element, $0.local) }
    }
}
