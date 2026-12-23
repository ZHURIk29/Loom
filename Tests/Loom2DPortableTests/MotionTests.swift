@testable import Loom2D
import LoomSIMD
import XCTest

final class MotionTests: XCTestCase {
    private func wheel(_ world: P2World, at x: Float, radius: Float = 0.5) -> Int32 {
        let id = world.createBody(P2BodyDef(type: .dynamic, position: V2(x, 0)))
        world.addShape(id, .circle(radius))
        return id
    }

    private func world(gravity: V2 = .zero) -> P2World {
        var def = P2WorldDef()
        def.gravity = gravity
        return P2World(def)
    }

    func testGearTurnsTheOtherWheelBackwardsByItsRatio() {
        let w = world(), a = wheel(w, at: 0), b = wheel(w, at: 5)
        var gear = P2Coupling(kind: .gear, ratio: 2, reference: 0)
        w.applyAngularImpulse(a, w.inertia(a) * 4)
        for _ in 0 ..< 120 {
            gear.solve(a, b, in: w, step: 1 / 60)
            w.step(1 / 60.0)
        }
        XCTAssertGreaterThan(w.angularVelocity(a), 0.5)
        XCTAssertEqual(w.angularVelocity(a) + 2 * w.angularVelocity(b), 0, accuracy: 0.02)
        XCTAssertLessThan(abs(gear.reference), 0.05)
    }

    func testGearBetweenFixedBodiesStaysAsItWas() {
        let w = world()
        let a = w.createBody(P2BodyDef(type: .static)), b = w.createBody(P2BodyDef(type: .static))
        var gear = P2Coupling(kind: .gear, ratio: 1, reference: 0.25, angleA: 0.5, angleB: 0.5)
        gear.solve(a, b, in: w, step: 1 / 60)
        XCTAssertEqual([gear.reference, gear.angleA, gear.angleB, gear.impulse], [0.25, 0.5, 0.5, 0])
    }

    func testPulleyKeepsTheRopeLength() {
        let w = world(gravity: V2(0, 10)), a = wheel(w, at: 0, radius: 0.6), b = wheel(w, at: 5)
        var pulley = P2Coupling(kind: .pulley(V2(0, -4), V2(5, -4)), ratio: 1, reference: 8)
        for _ in 0 ..< 60 {
            pulley.solve(a, b, in: w, step: 1 / 60)
            w.step(1 / 60.0)
            let rope = length(w.position(a) - V2(0, -4)) + length(w.position(b) - V2(5, -4))
            XCTAssertEqual(rope, 8, accuracy: 0.1)
        }
        XCTAssertGreaterThan(w.position(a).y, 0.2)
        XCTAssertLessThan(w.position(b).y, -0.2)
        XCTAssertGreaterThan(pulley.impulse, 0)
    }

    func testFallingLetterIsCaughtAndComesToRestAtItsPlace() {
        let w = world(gravity: V2(0, 10)), scale: Float = 50, rest = CGPoint(x: 100, y: 200)
        let spring = P2LetterSpring(hertz: 5, damping: 0.55, catchAfter: 1.2, gravityScale: 1)
        let id = w.createBody(P2BodyDef(type: .dynamic, position: V2(2, 3)))
        w.addShape(id, .box(halfWidth: 0.1, halfHeight: 0.1, center: .zero, angle: 0, radius: 0))
        var joint: Int32 = -1, ended: Double?
        for frame in 0 ..< 360 where ended == nil {
            let age = Double(frame) / 60
            if joint < 0, spring.catches(fallingAt: w.linearVelocity(id).y, y: CGFloat(w.position(id).y * scale), rest: rest.y, age: age) {
                joint = spring.attach(id, to: rest, in: w, scale: scale)
            }
            let turn = rotation(w.angle(id)), p = w.position(id) * scale
            var motion = P2LetterRest()
            motion.add(P2LetterPose(dx: CGFloat(p.x) - rest.x, dy: CGFloat(p.y) - rest.y, rotation: turn), rotation: turn, velocity: w.linearVelocity(id), spin: w.angularVelocity(id))
            if motion.ends(caught: joint >= 0, age: age, scale: scale) { ended = age }
            w.step(1 / 60.0)
        }
        XCTAssertGreaterThanOrEqual(joint, 0)
        XCTAssertLessThan(ended ?? .infinity, 3)
        XCTAssertEqual(w.position(id).y * scale, 200, accuracy: 1.5)
    }

    func testLetterCatchAndRestLimits() {
        let spring = P2LetterSpring(hertz: 5, damping: 0.5, catchAfter: 1, gravityScale: 1)
        XCTAssertTrue(spring.catches(fallingAt: 0, y: 99, rest: 100, age: 0))
        XCTAssertFalse(spring.catches(fallingAt: 0, y: 98.9, rest: 100, age: 0))
        XCTAssertFalse(spring.catches(fallingAt: -0.1, y: 120, rest: 100, age: 0.9))
        XCTAssertTrue(spring.catches(fallingAt: -0.1, y: 0, rest: 100, age: 1))
        let still = P2LetterRest()
        XCTAssertFalse(still.ends(caught: true, age: 0.25, scale: 50))
        XCTAssertTrue(still.ends(caught: true, age: 0.26, scale: 50))
        XCTAssertFalse(still.ends(caught: false, age: 6, scale: 50))
        XCTAssertTrue(still.ends(caught: false, age: 6.01, scale: 50))
        var moving = P2LetterRest()
        moving.add(P2LetterPose(dx: 0, dy: -1, angle: 0), rotation: V2(1, 0), velocity: .zero, spin: 0)
        XCTAssertFalse(moving.ends(caught: true, age: 1, scale: 50))
    }

    func testSnapEasesEveryLetterBackAndEnds() throws {
        let snap = P2LetterSnap(from: [(8, -4, .pi / 2), (0, 0, 0)], start: 10)
        let first = try XCTUnwrap(snap.poses(at: 10)?.first)
        XCTAssertEqual([first.dx, first.dy, first.sine], [8, -4, 1])
        XCTAssertEqual(first.cosine, 0, accuracy: 1e-12)
        let half = try XCTUnwrap(snap.poses(at: 10.06))
        XCTAssertEqual(half[0].dx, 1, accuracy: 1e-9)
        XCTAssertEqual(half[0].sine, sin(.pi / 16), accuracy: 1e-9)
        XCTAssertEqual(half[1], P2LetterPose(dx: 0, dy: 0, angle: 0))
        XCTAssertNil(snap.poses(at: 10.12001))
    }
}
