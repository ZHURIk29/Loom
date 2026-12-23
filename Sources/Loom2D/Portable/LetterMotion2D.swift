import Foundation

struct P2LetterPose: Equatable {
    var dx: CGFloat
    var dy: CGFloat
    var cosine: CGFloat
    var sine: CGFloat

    init(dx: CGFloat, dy: CGFloat, rotation: V2) {
        self.dx = dx
        self.dy = dy
        cosine = CGFloat(rotation.x)
        sine = CGFloat(rotation.y)
    }

    init(dx: CGFloat, dy: CGFloat, angle: CGFloat) {
        self.dx = dx
        self.dy = dy
        cosine = cos(angle)
        sine = sin(angle)
    }
}

struct P2LetterSpring {
    static let catchBand: CGFloat = 1

    var hertz: Float
    var damping: Float
    var catchAfter: Double
    var gravityScale: Float

    func catches(fallingAt speed: Float, y: CGFloat, rest: CGFloat, age: Double) -> Bool {
        (speed >= 0 && y >= rest - Self.catchBand) || age >= catchAfter
    }

    func attach(_ id: Int32, to rest: CGPoint, in world: P2World, scale: Float) -> Int32 {
        let omega = 2 * Float.pi * hertz
        let sag = world.gravity * gravityScale / (omega * omega)
        var jd = P2JointDef(type: .weld, bodyA: world.groundBody, bodyB: id)
        jd.localAnchorA = V2(Float(rest.x), Float(rest.y)) / scale - sag
        jd.localAnchorB = .zero
        jd.referenceAngle = 0
        jd.linearHertz = hertz
        jd.angularHertz = hertz
        jd.dampingRatio = damping
        return world.createJoint(jd)
    }
}

struct P2LetterRest {
    static let timeout = 6.0

    private(set) var distance: CGFloat = 0
    private(set) var angle: Float = 0
    private(set) var speed: Float = 0
    private(set) var spin: Float = 0

    mutating func add(_ pose: P2LetterPose, rotation: V2, velocity: V2, spin: Float) {
        distance = max(distance, abs(pose.dx), abs(pose.dy))
        angle = max(angle, abs(atan2(rotation.y, rotation.x)))
        speed = max(speed, length(velocity))
        self.spin = max(self.spin, abs(spin))
    }

    func ends(caught: Bool, age: Double, scale: Float) -> Bool {
        let still = caught && distance < 1 && angle < .pi / 180 && speed * scale < 25 && spin < 30 * .pi / 180
        return (still && age > 0.25) || age > Self.timeout
    }
}

struct P2LetterSnap {
    static let seconds = 0.12

    var from: [(dx: CGFloat, dy: CGFloat, angle: CGFloat)]
    var start: Double

    func poses(at clock: Double) -> [P2LetterPose]? {
        let u = min(1, (clock - start) / Self.seconds)
        guard u < 1 else { return nil }
        let left = CGFloat(pow(1 - u, 3))
        return from.map { P2LetterPose(dx: $0.dx * left, dy: $0.dy * left, angle: $0.angle * left) }
    }
}
