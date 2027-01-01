import Foundation
import Testing
@testable import SaeTiming

/// 실험 결론(ROADMAP §3-2 X5) 검증 — "아직" / "흔들림 안" / "달랐다", 경계는 "흔들림 안" 쪽.
struct ExperimentVerdictTests {
    /// 작은 규칙으로 손계산을 쉽게: 기준 3개 → 중앙값 280·300·320은 평균 300, 편차² 400+0+400 = 800,
    /// 800/2 = 400, √ = **표준편차 20 ms 정확히**. 중앙값도 300.
    private let rules = ExperimentRules(practiceCount: 0, baselineCount: 3, minimumExperimentCount: 3, staleAfter: 28 * 86_400)

    private func star(day: Int, median: Double, lapses: Int = 0, valid: Bool = true, experiment: UUID? = nil) -> StarSample {
        StarSample(
            startedAt: Date(timeIntervalSince1970: 1_800_000_000 + Double(day) * 86_400),
            medianRTms: median, lapseCount: lapses, isValid: valid, experimentID: experiment
        )
    }

    private var baseline: BaselineChoice {
        Baseline.choose(
            from: [star(day: 0, median: 280), star(day: 1, median: 300), star(day: 2, median: 320)],
            before: Date(timeIntervalSince1970: 1_800_000_000 + 3 * 86_400),
            rules: rules
        )
    }

    /// 실험 별 3개, 중앙값이 `median`이 되도록.
    private func experiment(median: Double, lapses: Int = 0) -> [StarSample] {
        let id = UUID()
        return [median - 5, median, median + 5].enumerated().map {
            star(day: 4 + $0.offset, median: $0.element, lapses: lapses, experiment: id)
        }
    }

    @Test func theBaselineInTheseTestsHasASpreadOfExactlyTwentyMs() throws {
        guard case .ready(let b) = baseline else { Issue.record("기준 없음"); return }
        #expect(b.medianRTms == 300)
        #expect(b.spreadMs == 20)
    }

    /// 경계: 차이 = 표준편차(20 ms)면 아직 "흔들림 안"이다.
    @Test func aDifferenceEqualToTheSpreadIsWithinIt() {
        let verdict = ExperimentVerdict.judge(baseline: baseline, experimentStars: experiment(median: 320), rules: rules)
        guard case .withinUsualSpread(let comparison) = verdict else {
            Issue.record("흔들림 안이어야 한다: \(verdict)"); return
        }
        #expect(comparison.differenceMs == 20)
    }

    @Test func slowerBeyondTheSpreadDiffered() {
        let verdict = ExperimentVerdict.judge(baseline: baseline, experimentStars: experiment(median: 321), rules: rules)
        guard case .differed(let comparison, let direction) = verdict else {
            Issue.record("달랐다여야 한다: \(verdict)"); return
        }
        #expect(direction == .slower)
        #expect(comparison.differenceMs == 21)
        #expect(comparison.experimentMedianRTms == 321)
    }

    @Test func fasterBeyondTheSpreadDiffered() {
        let verdict = ExperimentVerdict.judge(baseline: baseline, experimentStars: experiment(median: 279), rules: rules)
        guard case .differed(_, let direction) = verdict else {
            Issue.record("달랐다여야 한다: \(verdict)"); return
        }
        #expect(direction == .faster)
    }

    @Test func withoutABaselineItIsNotEnoughYet() {
        let none = Baseline.choose(from: [star(day: 0, median: 300)], before: Date(timeIntervalSince1970: 1_800_000_000 + 86_400 * 2), rules: rules)
        let verdict = ExperimentVerdict.judge(baseline: none, experimentStars: experiment(median: 400), rules: rules)
        #expect(verdict == .notEnoughYet(missing: .baseline, have: 1, need: 3))
    }

    /// 실험 별이 모자라면 아직 — 무효 측정은 세지 않는다.
    @Test func tooFewExperimentStarsIsNotEnoughYet() {
        let id = UUID()
        let stars = [star(day: 4, median: 400, experiment: id), star(day: 5, median: 400, valid: false, experiment: id)]
        let verdict = ExperimentVerdict.judge(baseline: baseline, experimentStars: stars, rules: rules)
        #expect(verdict == .notEnoughYet(missing: .experiment, have: 1, need: 3))
    }

    /// lapse는 참고로만 — lapse가 크게 늘어도 중앙값 차이가 흔들림 안이면 결론은 바뀌지 않는다.
    @Test func lapsesDoNotChangeTheVerdict() {
        let calm = ExperimentVerdict.judge(baseline: baseline, experimentStars: experiment(median: 310, lapses: 0), rules: rules)
        let lapsy = ExperimentVerdict.judge(baseline: baseline, experimentStars: experiment(median: 310, lapses: 3), rules: rules)
        guard case .withinUsualSpread = calm, case .withinUsualSpread(let comparison) = lapsy else {
            Issue.record("둘 다 흔들림 안이어야 한다"); return
        }
        #expect(comparison.experimentMeanLapses == 3)
    }

    /// 기준의 흔들림이 0이면(모든 별이 같은 값) 0이 아닌 차이는 모두 "달랐다"가 된다 — 규칙을 그대로 따른 결과.
    /// 실제 측정에선 거의 생기지 않지만, 생기면 이렇게 동작한다는 것을 고정해 둔다.
    @Test func withNoSpreadAnyDifferenceDiffered() {
        let flat = Baseline.choose(
            from: (0..<3).map { star(day: $0, median: 300) },
            before: Date(timeIntervalSince1970: 1_800_000_000 + 3 * 86_400), rules: rules
        )
        let verdict = ExperimentVerdict.judge(baseline: flat, experimentStars: experiment(median: 301), rules: rules)
        guard case .differed(_, .slower) = verdict else { Issue.record("달랐다여야 한다: \(verdict)"); return }
        let same = ExperimentVerdict.judge(baseline: flat, experimentStars: experiment(median: 300), rules: rules)
        guard case .withinUsualSpread = same else { Issue.record("차이 0은 흔들림 안: \(same)"); return }
    }

    @Test func theSameStarsAlwaysGiveTheSameVerdict() {
        let stars = experiment(median: 340)
        let first = ExperimentVerdict.judge(baseline: baseline, experimentStars: stars, rules: rules)
        let second = ExperimentVerdict.judge(baseline: baseline, experimentStars: stars.reversed(), rules: rules)
        #expect(first == second)
    }

    /// 기본값(임시값 묶음)으로도 동작한다: 기준 7, 실험 최소 7.
    @Test func worksWithTheProvisionalRules() {
        let usual = (0..<7).map { star(day: $0, median: 300 + Double($0 % 3) * 10) }
        let id = UUID()
        let trial = (8..<15).map { star(day: $0, median: 360, experiment: id) }
        let choice = Baseline.choose(from: usual, before: Date(timeIntervalSince1970: 1_800_000_000 + 8 * 86_400))
        guard case .differed(_, .slower) = ExperimentVerdict.judge(baseline: choice, experimentStars: trial) else {
            Issue.record("60 ms 느려진 실험은 달랐다여야 한다"); return
        }
    }

    /// **score-algorithm §8-2 계산 예시 전체**("30분 일찍 눕기"): 연습 별 5개 → 기준 7개(중앙값 310, 표준편차 13.45)
    /// → 실험 7개(중앙값 292) → 차이 −18 ms, |−18| > 13.45 → "달랐다, 빨라짐". 문서의 숫자를 바꾸면 이 테스트도 바꾼다.
    @Test func theWorkedExampleInTheDoc() {
        let practice = (0..<5).map { star(day: $0, median: 350) }
        let usual = [290.0, 300, 300, 310, 310, 320, 330].enumerated().map { star(day: 5 + $0.offset, median: $0.element) }
        let id = UUID()
        let trial = [290.0, 295, 288, 300, 292, 285, 297].enumerated().map {
            star(day: 13 + $0.offset, median: $0.element, experiment: id)
        }

        let split = PracticeSplit.split(practice + usual + trial)
        #expect(split.practice == practice)

        let choice = Baseline.choose(from: split.counted, before: Date(timeIntervalSince1970: 1_800_000_000 + 13 * 86_400))
        guard case .ready(let baseline) = choice else { Issue.record("기준 없음"); return }
        #expect(baseline.medianRTms == 310)
        #expect(abs(baseline.spreadMs - 13.45) < 0.01)

        let verdict = ExperimentVerdict.judge(baseline: choice, experimentStars: split.counted.filter { $0.experimentID == id })
        guard case .differed(let comparison, .faster) = verdict else { Issue.record("달랐다·빨라짐이어야 한다: \(verdict)"); return }
        #expect(comparison.experimentMedianRTms == 292)
        #expect(comparison.differenceMs == -18)

        // 앱은 모든 측정을 한꺼번에 넘긴다. 같은 결론이어야 한다.
        #expect(ExperimentVerdict.conclude(
            experiment: id, startedAt: Date(timeIntervalSince1970: 1_800_000_000 + 13 * 86_400),
            measurements: (trial + usual + practice)
        ) == verdict)
    }
}
