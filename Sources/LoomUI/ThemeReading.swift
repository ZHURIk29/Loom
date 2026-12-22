import Foundation
import LoomCore

extension LoomView: LoomThemeReader {
    public var loomThemeKey: Value { .int(theme.identity) }

    public var loomBackingScale: Value { .double(Double(renderer.scale)) }

    public func loomColorComponents(_ color: Value) -> Value {
        LoomThemeComponents.value(color) { theme.colorOrNil($0).flatMap(LoomTheme.srgbComponents) }
    }

    public func loomObserveTheme(_ changed: @escaping () -> Void) -> () -> Void {
        themeListeners.observe(changed)
    }

    func notifyThemeListeners() { themeListeners.notify() }
}
