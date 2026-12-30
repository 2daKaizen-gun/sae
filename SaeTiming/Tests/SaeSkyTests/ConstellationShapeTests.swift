import Foundation
import Testing
@testable import SaeSky

/// 별자리 모양 검사(ROADMAP §3-3) — 규칙마다 맞는 모양과 어긴 모양 하나씩.
struct ConstellationShapeTests {
    typealias Shape = ConstellationShape

    /// 헬퍼: 한 줄로 이어진 별 `count`개.
    static func chain(_ count: Int) -> Shape {
        Shape(
            stars: (0..<count).map { .init(x: Double($0) * 5, y: 50) },
            lines: (1..<max(count, 1)).map { .init(from: $0 - 1, to: $0) }
        )
    }

    /// 헬퍼: 별 7개짜리 맞는 모양에서 별이나 선만 바꾼다.
    static func changed(
        stars: (inout [Shape.Point]) -> Void = { _ in },
        lines: (inout [Shape.Line]) -> Void = { _ in }
    ) -> Shape {
        var (points, joins) = (chain(7).stars, chain(7).lines)
        stars(&points)
        lines(&joins)
        return Shape(stars: points, lines: joins)
    }

    @Test(arguments: [7, 20])
    func sevenToTwentyStarsAreFine(count: Int) {
        #expect(Self.chain(count).problems == [])
    }

    @Test(arguments: [6, 21])
    func fewerOrMoreStarsAreNot(count: Int) {
        #expect(Self.chain(count).problems.contains(.starCount(count)))
    }

    @Test func anEmptyShapeOnlyLacksStars() {
        #expect(Shape(stars: [], lines: []).problems == [.starCount(0)])
    }

    @Test func starsStayInsideThePicture() {
        #expect(Self.changed(stars: { $0[6] = .init(x: 100, y: 0) }).problems == [])
        #expect(Self.changed(stars: { $0[6] = .init(x: 101, y: 0) }).problems == [.starOutside(6)])
    }

    @Test func twoStarsCannotShareAPlace() {
        #expect(Self.changed(stars: { $0[6] = $0[0] }).problems == [.starOverlaps(6)])
    }

    @Test func aLineJoinsTwoStarsThatExist() {
        #expect(Self.changed(lines: { $0.append(.init(from: 0, to: 7)) }).problems == [.lineBroken(6)])
        #expect(Self.changed(lines: { $0.append(.init(from: 3, to: 3)) }).problems == [.lineBroken(6)])
    }

    @Test func aLineIsDrawnOnceInEitherDirection() {
        #expect(Self.changed(lines: { $0.append(.init(from: 0, to: 6)) }).problems == [])
        #expect(Self.changed(lines: { $0.append(.init(from: 1, to: 0)) }).problems == [.lineRepeated(6)])
    }

    /// 모든 별이 선으로 이어진다 — 떨어진 별이 있으면 어느 별인지 말한다.
    @Test func everyStarIsJoined() {
        #expect(Self.changed(lines: { $0.removeLast() }).problems == [.starUnreachable(6)])
    }

    @Test func aShapeSurvivesSavingAndReading() throws {
        let shape = Self.chain(7)
        #expect(try JSONDecoder().decode(Shape.self, from: JSONEncoder().encode(shape)) == shape)
    }
}
