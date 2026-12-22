import Foundation
import LoomCore

enum LoomThemeComponents {
    static let limit = 64

    static func value(_ color: Value, srgb: (ColorRef) -> [Double]?) -> Value {
        guard case let .list(items) = color else { return components(color, srgb) }
        guard items.count <= limit else { return .null }
        return .list(items.map { components($0, srgb) })
    }

    private static func components(_ color: Value, _ srgb: (ColorRef) -> [Double]?) -> Value {
        guard let parts = ColorRef(color).flatMap(srgb) else { return .null }
        return .list(parts.map(Value.double))
    }
}

final class LoomThemeListeners {
    private var listeners: [Int: () -> Void] = [:]
    private var next = 0

    var isEmpty: Bool { listeners.isEmpty }
    var count: Int { listeners.count }

    func observe(_ changed: @escaping () -> Void) -> () -> Void {
        let id = next
        next += 1
        listeners[id] = changed
        return { [weak self] in self?.listeners[id] = nil }
    }

    func notify() {
        for id in listeners.keys.sorted() { listeners[id]?() }
    }
}
