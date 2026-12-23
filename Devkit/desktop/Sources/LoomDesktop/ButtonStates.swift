import LoomCore

extension Painter {
    private static func isTarget(_ e: Element) -> Bool { e.kind == .button || e.style.onTap != nil }

    static func changesContent(_ e: Element) -> Bool {
        func holds(_ x: Element) -> Bool { x.style.hasStateContent || x.children.contains { !isTarget($0) && holds($0) } }
        return isTarget(e) && !e.style.disabled && holds(e)
    }

    func state(_ e: Element) -> (image: String?, tint: Ink?) {
        let s = e.style
        guard s.hasStateContent else { return (nil, nil) }
        var target = e
        while !Self.isTarget(target) {
            guard let parent = target.parent else { return (nil, nil) }
            target = parent
        }
        guard !target.style.disabled else { return (nil, nil) }
        if pressLook === target { return s.pressImage.isEmpty ? (nil, palette.ink(s.pressTint)) : (s.pressImage, nil) }
        if hoverTarget === target { return s.hoverImage.isEmpty ? (nil, palette.ink(s.hoverTint)) : (s.hoverImage, nil) }
        return (nil, nil)
    }
}
