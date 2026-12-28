import Foundation
import Testing
@testable import SaeTiming

/// 연습 별 가르기(ROADMAP §3-2 X1) 검증 — 처음 유효한 별 5개는 비교에서 빠진다.
struct PracticeSplitTests {
    /// 헬퍼: 기준 시각에서 `day`일 뒤의 별.
    static func star(day: Int, median: Double = 300, lapses: Int = 0, valid: Bool = true) -> StarSample {
        StarSample(
            startedAt: Date(timeIntervalSince1970: 1_800_000_000 + Double(day) * 86_400),
            medianRTms: median,
            lapseCount: lapses,
            isValid: valid
        )
    }

    @Test func theFirstFiveStarsArePractice() {
        let stars = (0..<8).map { Self.star(day: $0) }
        let split = PracticeSplit.split(stars)
        #expect(split.practice == Array(stars.prefix(5)))
        #expect(split.counted == Array(stars.suffix(3)))
    }

    /// 무효 측정은 별이 아니다 — 연습 기간을 대신 채우지 않고, 어느 쪽에도 들어가지 않는다.
    @Test func invalidMeasurementsAreNotStarsAndDoNotCountAsPractice() {
        let stars = [
            Self.star(day: 0), Self.star(day: 1, valid: false), Self.star(day: 2),
            Self.star(day: 3), Self.star(day: 4), Self.star(day: 5), Self.star(day: 6),
        ]
        let split = PracticeSplit.split(stars)
        #expect(split.practice.count == 5)
        #expect(split.practice.allSatisfy { $0.isValid })
        #expect(split.counted == [stars[6]])
    }

    /// 중앙값이 없는 측정도 별이 아니다(유효 게이트를 통과한 세션엔 항상 있지만, 입력을 믿지 않는다).
    @Test func aMeasurementWithoutAMedianIsNotAStar() {
        let noMedian = StarSample(startedAt: Date(timeIntervalSince1970: 0), medianRTms: nil, lapseCount: 0, isValid: true)
        #expect(PracticeSplit.split([noMedian]) == PracticeSplit(practice: [], counted: []))
    }

    @Test func withFewerThanFiveStarsEverythingIsPractice() {
        let stars = (0..<3).map { Self.star(day: $0) }
        let split = PracticeSplit.split(stars)
        #expect(split.practice == stars)
        #expect(split.counted.isEmpty)
    }

    /// 입력 순서가 섞여 있어도 시작 시각으로 가른다.
    @Test func ordersByStartTimeWhateverTheInputOrder() {
        let stars = (0..<7).map { Self.star(day: $0) }
        let split = PracticeSplit.split(stars.reversed())
        #expect(split.practice == Array(stars.prefix(5)))
        #expect(split.counted == Array(stars.suffix(2)))
    }

    @Test func theProvisionalRulesAreTheOnesInTheRoadmap() {
        let rules = ExperimentRules.provisional
        #expect(rules.practiceCount == 5)
        #expect(rules.baselineCount == 7)
        #expect(rules.minimumExperimentCount == 7)
        #expect(rules.staleAfter == 28 * 86_400)
    }
}
