import Foundation
import Testing
@testable import SaeTiming

/// 기준 고르기(ROADMAP §3-2 X2) 검증 — 최근 평소 별을 먼저, 모자라면 첫 기준 별자리, 그것도 없으면 "아직".
struct BaselineTests {
    private func star(day: Int, median: Double = 300, lapses: Int = 0, valid: Bool = true, experiment: UUID? = nil) -> StarSample {
        StarSample(
            startedAt: Date(timeIntervalSince1970: 1_800_000_000 + Double(day) * 86_400),
            medianRTms: median, lapseCount: lapses, isValid: valid, experimentID: experiment
        )
    }
    private func day(_ n: Int) -> Date { Date(timeIntervalSince1970: 1_800_000_000 + Double(n) * 86_400) }

    private func ready(_ choice: BaselineChoice) throws -> Baseline {
        guard case .ready(let baseline) = choice else {
            Issue.record("기준이 준비되지 않았다: \(choice)")
            throw CancellationError()
        }
        return baseline
    }

    /// 손으로 계산한 값: 중앙값 280…340(10 ms 간격) → 중앙값 310,
    /// 편차² 합 900+400+100+0+100+400+900 = 2800, 2800/6 = 466.67, √ = 21.60 ms.
    @Test func medianAndSpreadMatchTheHandCalculation() throws {
        let stars = [280.0, 290, 300, 310, 320, 330, 340].enumerated().map { star(day: $0.offset, median: $0.element) }
        let baseline = try ready(Baseline.choose(from: stars, before: day(10)))
        #expect(baseline.medianRTms == 310)
        #expect(abs(baseline.spreadMs - 21.602) < 0.001)
        #expect(baseline.source == .recentUsualStars)
        #expect(baseline.isStale == false)
    }

    /// 평소 별이 7개보다 많으면 실험 직전의 가장 최근 7개를 쓴다.
    @Test func usesTheMostRecentUsualStars() throws {
        let stars = (0..<10).map { star(day: $0) }
        let baseline = try ready(Baseline.choose(from: stars, before: day(10)))
        #expect(baseline.stars == Array(stars.suffix(7)))
    }

    /// 실험 시작 시각 이후의 별, 실험 별자리의 별, 무효 측정은 기준이 아니다.
    @Test func leavesOutLaterStarsExperimentStarsAndInvalidOnes() throws {
        let usual = (0..<7).map { star(day: $0) }
        let others = [
            star(day: 8, median: 900),                          // 실험 시작 뒤
            star(day: 6, median: 900, experiment: UUID()),      // 다른 실험의 별
            star(day: 5, median: 900, valid: false),            // 무효
        ]
        let baseline = try ready(Baseline.choose(from: usual + others, before: day(7)))
        #expect(baseline.stars == usual)
        #expect(baseline.medianRTms == 300)
    }

    /// 최근 4주 안의 평소 별이 모자라면 첫 기준 별자리(가장 이른 7개)로 내려가고, 낡았다고 표시한다.
    @Test func fallsBackToTheBaselineConstellationAndMarksItStale() throws {
        let first = (0..<7).map { star(day: $0, median: 300) }
        let recent = (60..<63).map { star(day: $0, median: 400) }
        let baseline = try ready(Baseline.choose(from: first + recent, before: day(64)))
        #expect(baseline.source == .baselineConstellation)
        #expect(baseline.stars == first)
        #expect(baseline.isStale)
    }

    /// 경계: 실험 시작 정확히 4주 전의 별은 아직 "최근"이다.
    @Test func aStarExactlyFourWeeksOldIsStillRecent() throws {
        let stars = (0..<7).map { star(day: $0) }
        let baseline = try ready(Baseline.choose(from: stars, before: day(28)))
        #expect(baseline.source == .recentUsualStars)
        #expect(baseline.isStale == false)
    }

    @Test func saysHowManyMoreStarsItNeeds() {
        let stars = (0..<4).map { star(day: $0) }
        #expect(Baseline.choose(from: stars, before: day(10)) == .notEnough(have: 4, need: 7))
    }

    @Test func lapsesAreAveragedForReferenceOnly() throws {
        let stars = [0, 0, 1, 1, 2, 0, 3].enumerated().map { star(day: $0.offset, lapses: $0.element) }
        let baseline = try ready(Baseline.choose(from: stars, before: day(10)))
        #expect(baseline.meanLapses == 1)
        #expect(baseline.medianRTms == 300)
    }

    @Test func oneValueHasNoSpread() {
        #expect(Baseline.sampleStandardDeviation(of: [300]) == 0)
        #expect(Baseline.sampleStandardDeviation(of: []) == 0)
    }
}
