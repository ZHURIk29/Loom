import Foundation
import LoomCore
import LoomUI

extension LoomPhysicsPlugin {
    static func isLetters(_ body: Value) -> Bool {
        guard case let .record(r) = body else { return false }
        return r["letters"]?.isTruthy == true
    }

    public var activeLetterSets: Int { letterSets.count }

    public var letterBodies: Int { letterSets.reduce(0) { $0 + $1.ids.count } }

    func letterSet(_ id: String) -> Int? {
        if let k = letterSets.firstIndex(where: { $0.element.style.id == id }) { return k }
        guard let view, let host = letterHosts.values.first(where: { $0.element.style.id == id }) else { return nil }
        let e = host.element
        guard case let .record(r) = e.style.body, let letters = view.beginLetters(e) else { return nil }
        guard bodies.count + letterBodies + letters.count <= config.maxBodies else {
            letters.end()
            return nil
        }
        let s = config.scale
        let hertz = clamp(r["hertz"], 5, 0.5...30)
        let damping = clamp(r["damping"], 0.55, 0...10)
        let gravityScale = clamp(r["gravityScale"], 1, -100...100)
        let catchAfter = Double(clamp(r["catchAfter"], 1.2, 0...10))
        let collide = r["collide"]?.isTruthy ?? false
        var sd = P2ShapeDef()
        sd.density = clamp(r["density"], 1, 0.001...1000)
        sd.friction = clamp(r["friction"], 0.6, 0...10)
        sd.restitution = clamp(r["restitution"], 0, 0...1.5)
        sd.events = false
        sd.categoryBits = LoomPhysicsPlugin.letterCategory
        sd.maskBits = collide ? ~LoomPhysicsPlugin.letterCategory : 0
        var bd = P2BodyDef(type: .dynamic)
        bd.gravityScale = gravityScale
        bd.linearDamping = clamp(r["linearDamping"], 0, 0...1000)
        bd.angularDamping = clamp(r["angularDamping"], 0.05, 0...1000)
        var ids: [Int32] = []
        var rest: [CGPoint] = []
        ids.reserveCapacity(letters.count)
        rest.reserveCapacity(letters.count)
        for f in letters.frames {
            let c = CGPoint(x: host.origin.x + f.midX, y: host.origin.y + f.midY)
            let p = V2(Float(c.x), Float(c.y)) / s
            bd.position = p
            let id = world.createBody(bd)
            world.addShape(id, .box(halfWidth: max(Float(f.width) / s / 2, 0.001), halfHeight: max(Float(f.height) / s / 2, 0.001), center: .zero, angle: 0, radius: 0), sd)
            ids.append(id)
            rest.append(c)
        }
        letterSets.append(LetterSet(element: e, letters: letters, ids: ids, joints: [Int32](repeating: -1, count: ids.count), rest: rest, origin: host.origin, started: clock, spring: P2LetterSpring(hertz: hertz, damping: damping, catchAfter: catchAfter, gravityScale: gravityScale)))
        return letterSets.count - 1
    }

    func syncLetters() {
        var k = letterSets.count - 1
        while k >= 0 {
            let set = letterSets[k]
            if !set.letters.isActive || letterHosts[ObjectIdentifier(set.element)]?.origin != set.origin { endLetters(at: k) }
            k -= 1
        }
    }

    func stepLetters(alpha: Float) -> Int {
        let s = CGFloat(config.scale)
        var awake = 0
        var k = letterSets.count - 1
        while k >= 0 {
            defer { k -= 1 }
            guard letterSets[k].letters.isActive else {
                endLetters(at: k)
                continue
            }
            if let snap = letterSets[k].snap {
                guard let poses = snap.poses(at: clock) else {
                    endLetters(at: k)
                    continue
                }
                let letters = letterSets[k].letters
                for (i, pose) in poses.enumerated() { place(i, pose, in: letters) }
                awake += poses.count
                continue
            }
            let age = clock - letterSets[k].started
            for (i, id) in letterSets[k].ids.enumerated() where letterSets[k].joints[i] < 0 {
                let y = CGFloat(world.position(id).y) * s
                let spring = letterSets[k].spring, rest = letterSets[k].rest[i]
                if spring.catches(fallingAt: world.linearVelocity(id).y, y: y, rest: rest.y, age: age) {
                    letterSets[k].joints[i] = spring.attach(id, to: rest, in: world, scale: config.scale)
                }
            }
            let set = letterSets[k]
            var motion = P2LetterRest()
            var caught = true
            for (i, id) in set.ids.enumerated() {
                if set.joints[i] < 0 { caught = false }
                let xf = world.interpolatedTransform(id, alpha: alpha)
                let pose = P2LetterPose(dx: CGFloat(xf.p.x) * s - set.rest[i].x, dy: CGFloat(xf.p.y) * s - set.rest[i].y, rotation: xf.q)
                place(i, pose, in: set.letters)
                motion.add(pose, rotation: xf.q, velocity: world.linearVelocity(id), spin: world.angularVelocity(id))
            }
            awake += set.ids.count
            if motion.ends(caught: caught, age: age, scale: config.scale) { beginSnap(k) }
        }
        return awake
    }

    func beginSnap(_ k: Int) {
        let s = CGFloat(config.scale)
        var from: [(dx: CGFloat, dy: CGFloat, angle: CGFloat)] = []
        from.reserveCapacity(letterSets[k].ids.count)
        for (i, id) in letterSets[k].ids.enumerated() {
            let p = world.position(id)
            from.append((CGFloat(p.x) * s - letterSets[k].rest[i].x, CGFloat(p.y) * s - letterSets[k].rest[i].y, CGFloat(world.angle(id))))
            world.destroyBody(id)
        }
        letterSets[k].ids = []
        letterSets[k].snap = P2LetterSnap(from: from, start: clock)
    }

    func endLetters(at k: Int) {
        let set = letterSets.remove(at: k)
        for id in set.ids { world.destroyBody(id) }
        set.letters.end()
    }

    func endAllLetters() {
        while !letterSets.isEmpty { endLetters(at: letterSets.count - 1) }
    }
}
