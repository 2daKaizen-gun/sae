import Testing
@testable import SaeSky

/// 빛줄기 별(ROADMAP §3-3) 검증 — 별은 그날의 지문이고, 속도도 등급도 드러내지 않는다.
struct StarShapeTests {
    /// 목업의 "들쭉날쭉한 날" — 중앙값 285.
    static let uneven: [Double?] = [262, 310, 255, 420, 280, 250, 330, 520, 270, 300, 265, 290]

    @Test func twelveResponsesMakeTwelveRaysClockwiseFromTheTop() throws {
        let star = try #require(StarShape(reactionTimesMs: Self.uneven))
        #expect(star.rays.map { $0?.angleDegrees } == (0..<12).map { Double($0) * 30 })
    }

    @Test func aRayIsTheResponseOverTheDaysMedian() throws {
        let star = try #require(StarShape(reactionTimesMs: Self.uneven))
        #expect(star.rays[0]?.length == 262.0 / 285.0)
        #expect(star.rays[3]?.length == 420.0 / 285.0)
    }

    /// 속도가 모양에 드러나지 않는다 — 모든 반응이 같은 비율로 느려져도 같은 별이다.
    @Test(arguments: [0.5, 2.0, 4.0])
    func speedDoesNotShow(factor: Double) {
        let scaled = Self.uneven.map { $0.map { $0 * factor } }
        #expect(StarShape(reactionTimesMs: scaled) == StarShape(reactionTimesMs: Self.uneven))
    }

    @Test func theSameDayIsTheSameStarAndAnotherDayIsAnother() {
        #expect(StarShape(reactionTimesMs: Self.uneven) == StarShape(reactionTimesMs: Self.uneven))
        #expect(StarShape(reactionTimesMs: Self.uneven.reversed()) != StarShape(reactionTimesMs: Self.uneven))
    }

    /// 아주 느리거나 빠른 반응은 끝값에서 멈춘다 — 옆 별까지 뻗지 않게.
    @Test func extremeResponsesStopAtTheLimits() throws {
        let star = try #require(StarShape(reactionTimesMs: [300, 300, 300, 9_000, 30]))
        #expect(star.rays[3]?.length == 1.6)
        #expect(star.rays[4]?.length == 0.45)
    }

    /// 무응답은 빈 자리로 남고, 다른 빛줄기의 자리를 밀지 않는다.
    @Test func aMissedResponseLeavesItsPlaceEmpty() throws {
        let star = try #require(StarShape(reactionTimesMs: [300, nil, 300, 300]))
        #expect(star.rays[1] == nil)
        #expect(star.rays.map { $0?.angleDegrees } == [0, nil, 180, 270])
    }

    @Test func noResponsesMakeNoStar() {
        #expect(StarShape(reactionTimesMs: []) == nil)
        #expect(StarShape(reactionTimesMs: [nil, nil]) == nil)
    }
}
