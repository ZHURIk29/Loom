import Foundation

struct P2Coupling {
    enum Kind { case gear, pulley(V2, V2) }
    var kind: Kind
    var ratio: Float
    var reference: Float
    var angleA: Float = 0
    var angleB: Float = 0
    var impulse: Float = 0

    mutating func solve(_ a: Int32, _ b: Int32, in world: P2World, step h: Float) {
        switch kind {
        case .gear:
            let ia = world.inertia(a), ib = world.inertia(b)
            let weight = (ia > 0 ? 1 / ia : 0) + (ib > 0 ? ratio * ratio / ib : 0)
            guard weight > 0 else { return }
            let a1 = world.angle(a), b1 = world.angle(b)
            let tau = 2 * Float.pi
            reference += (a1 - angleA).remainder(dividingBy: tau) + ratio * (b1 - angleB).remainder(dividingBy: tau)
            (angleA, angleB) = (a1, b1)
            let speed = world.angularVelocity(a) + ratio * world.angularVelocity(b)
            let impulse = -(speed + min(max(reference * 0.16 / h, -20), 20)) / weight
            world.applyAngularImpulse(a, impulse)
            world.applyAngularImpulse(b, impulse * ratio)
            self.impulse = abs(impulse)
        case let .pulley(guideA, guideB):
            let da = world.position(a) - guideA, db = world.position(b) - guideB
            let la = length(da), lb = length(db)
            guard la > 0.001, lb > 0.001 else { return }
            let ua = da / la, ub = db / lb
            let ma = world.mass(a), mb = world.mass(b)
            let weight = (ma > 0 ? 1 / ma : 0) + (mb > 0 ? ratio * ratio / mb : 0)
            guard weight > 0 else { return }
            let speed = dot(world.linearVelocity(a), ua) + ratio * dot(world.linearVelocity(b), ub)
            let error = la + ratio * lb - reference
            let impulse = -(speed + min(max(error * 0.16 / h, -20), 20)) / weight
            world.applyLinearImpulse(a, ua * impulse)
            world.applyLinearImpulse(b, ub * (impulse * ratio))
            self.impulse = abs(impulse)
        }
    }
}
