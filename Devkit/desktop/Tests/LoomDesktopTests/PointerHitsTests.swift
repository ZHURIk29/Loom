@testable import LoomDesktop
import LoomCompiler
import LoomCore
import XCTest

final class PointerHitsTests: XCTestCase {
    private let size = CGSize(width: 240, height: 240)

    private struct Dice: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return (state ^ state >> 29) &* 0xBF58476D1CE4E5B9
        }
    }

    private func open(_ body: String) throws -> Screen {
        let screen = try Screen(document: LoomCompiler.compile(body), title: "", size: size, state: [:])
        screen.emitted = { _, _ in true }
        screen.frame(size, scale: 1, time: 0)
        return screen
    }

    private func view(_ dice: inout Dice, depth: Int) -> String {
        let width = Int.random(in: 20...240, using: &dice), height = Int.random(in: 20...140, using: &dice)
        var made: String
        switch depth == 0 ? 0 : Int.random(in: 0...4, using: &dice) {
        case 0: made = "Rect()"
        case 1: made = "ScrollView { VStack(spacing: 0) { \(views(&dice, depth: depth - 1))\nRect().frame(width: 60, height: 400) } }"
        case 2: made = "HStack(spacing: 4) { \(views(&dice, depth: depth - 1)) }"
        case 3: made = "VStack(spacing: 4) { \(views(&dice, depth: depth - 1)) }"
        default: made = "ZStack(alignment: .topLeading) { \(views(&dice, depth: depth - 1)) }"
        }
        made += ".frame(width: \(width), height: \(height))"
        let extras = [".onTap {}", ".onHover {}", ".hoverColor(.accent)", ".tooltip(\"tip\")", ".background(.accent)", ".clipped()", ".disabled()", ".hidden(true)", ".offset(x: 12, y: -9)", ".rotation(20)", ".zIndex(2)"]
        for extra in extras where Int.random(in: 0..<6, using: &dice) == 0 { made += extra }
        return made
    }

    private func views(_ dice: inout Dice, depth: Int) -> String {
        (0..<Int.random(in: 1...4, using: &dice)).map { _ in view(&dice, depth: depth) }.joined(separator: "\n")
    }

    func testTheSharedListFindsWhatASeparateSearchFinds() throws {
        let matches: [(Element) -> Bool] = [
            { _ in true },
            Screen.interactive,
            ScrollBar.covers,
            { $0.kind == .scroll },
            { !$0.style.tooltip.isEmpty },
            { $0.style.hoverColor != nil && !$0.style.disabled },
            { $0.style.onHover != nil && !$0.style.disabled },
        ]
        var dice = Dice(state: 7), found = 0, bars = 0
        for _ in 0..<60 {
            let screen = try open("ZStack(alignment: .topLeading) { \(views(&dice, depth: 3)) }")
            for _ in 0..<60 {
                let p = CGPoint(x: Double.random(in: -10...250, using: &dice), y: Double.random(in: -10...250, using: &dice))
                if Int.random(in: 0..<6, using: &dice) == 0 {
                    _ = screen.scroll(p, dx: 0, dy: Double.random(in: -80...80, using: &dice), precise: true)
                }
                let hits = screen.hits(at: p)
                for match in matches {
                    let alone = screen.hit(p, match), shared = hits.first { e, _ in match(e) }
                    XCTAssertTrue(alone?.element === shared?.element)
                    XCTAssertEqual(alone?.local, shared?.local)
                    if alone != nil { found += 1 }
                }
                let alone = screen.scrollAndCover(at: p), shared = screen.scrollAndCover(at: p, in: hits)
                XCTAssertTrue(alone.scroll?.element === shared.scroll?.element && alone.cover?.element === shared.cover?.element)
                XCTAssertEqual(alone.scroll?.local, shared.scroll?.local)
                XCTAssertEqual(alone.cover?.local, shared.cover?.local)
                XCTAssertTrue(screen.bar.target(at: p, in: screen)?.track.element === screen.bar.target(at: p, in: screen, hits: hits)?.track.element)
                if alone.scroll != nil { bars += 1 }
                screen.move(p, held: false)
                let colored = screen.bar.shown == nil ? screen.hit(p) { $0.style.hoverColor != nil && !$0.style.disabled }?.element : nil
                XCTAssertTrue(screen.highlighted === colored)
            }
        }
        XCTAssertGreaterThan(found, 1000)
        XCTAssertGreaterThan(bars, 200)
    }

    func testTheHighlightFollowsAViewThatTheScrubHandlerChanges() throws {
        let screen = try open("""
        state off = false
        ZStack(alignment: .topLeading) {
            HStack { Rect().frame(width: 240, height: 40) }.id("under").hoverColor(.accent).onTap {}
            HStack { Rect().frame(width: 240, height: 40) }.id("over").hoverColor(.accent).onTap {}.disabled(off)
            Slider(0, min: 0, max: 100, lineWidth: 3).frame(width: 240, height: 40).onScrub { off = true }
        }
        """)
        let p = CGPoint(x: 120, y: 20)
        screen.move(p, held: false)
        screen.frame(size, scale: 1, time: 0.1)
        XCTAssertTrue(screen.highlighted === screen.hit(p) { $0.style.hoverColor != nil && !$0.style.disabled }?.element)
        screen.move(CGPoint(x: 121, y: 20), held: false)
        XCTAssertEqual(screen.highlighted?.style.id, "under")
    }
}
