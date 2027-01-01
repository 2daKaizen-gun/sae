import Foundation

/// 실험 별자리 하나와 기준을 견준 숫자들 — 결론의 근거(제2조: 화면이 이 숫자를 그대로 보일 수 있어야 한다).
public struct ExperimentComparison: Equatable, Sendable {
    public let baseline: Baseline
    /// 판정에 쓴 실험 별, 시간순.
    public let experimentStars: [StarSample]
    /// 실험 별마다의 중앙값 반응시간을 다시 중앙값으로(ms).
    public let experimentMedianRTms: Double
    /// 실험 − 기준(ms). 양수면 실험 기간의 반응이 느렸다.
    public let differenceMs: Double
    /// 실험 기간의 lapse 평균 — 판정에 쓰지 않는 참고값.
    public let experimentMeanLapses: Double
}

/// 실험 별자리의 결론 — ROADMAP §3-2 X5. 결론은 셋 중 하나다.
///
/// 규칙(임시, ROADMAP §3-2): 두 기간 중앙값의 차이가 **기준 별들의 표준편차보다 크면** "달랐다",
/// 같거나 작으면 "평소 흔들림 안". 통계 검정 대신 "평소 흔들림보다 큰가"를 그대로 옮긴 가장 단순한 규칙이다(제7조).
///
/// 이 결론은 **같이 나타났다**까지만 말한다. 실험 기간에 다른 일이 겹쳤을 수 있어 원인을 증명하지 않는다(제2조).
/// 그리고 별자리는 결론이 무엇이든 똑같이 완성된다 — "달랐다"에만 보상을 주지 않는다(ROADMAP §3-1).
public enum ExperimentVerdict: Equatable, Sendable {
    /// 무엇이 모자란지.
    public enum Missing: Equatable, Sendable {
        case baseline
        case experiment
    }

    /// 실험 기간의 반응이 기준보다 어느 쪽이었는지 — 좋고 나쁨이 아니라 측정 사실로만.
    public enum Direction: Equatable, Sendable {
        case slower
        case faster
    }

    /// 아직 판단할 만큼 모이지 않았다 — 정상적인 결론이다.
    case notEnoughYet(missing: Missing, have: Int, need: Int)
    /// 차이가 평소 흔들림 폭 안이다.
    case withinUsualSpread(ExperimentComparison)
    /// 차이가 평소 흔들림 폭보다 크다.
    case differed(ExperimentComparison, direction: Direction)

    /// 견준 숫자. 판단할 만큼 모이지 않았으면 없다.
    public var comparison: ExperimentComparison? {
        switch self {
        case .withinUsualSpread(let comparison), .differed(let comparison, _): comparison
        case .notEnoughYet: nil
        }
    }

    /// 모든 측정에서 한 실험의 결론까지 — 연습 별을 빼고(X1), 시작 전의 평소 별로 기준을 고르고(X2), 견준다(X5).
    public static func conclude(
        experiment id: UUID, startedAt: Date, measurements: [StarSample], rules: ExperimentRules = .provisional
    ) -> ExperimentVerdict {
        let counted = PracticeSplit.split(measurements, rules: rules).counted
        return judge(
            baseline: Baseline.choose(from: counted, before: startedAt, rules: rules),
            experimentStars: measurements.filter { $0.experimentID == id },
            rules: rules
        )
    }

    /// 기준과 실험 별로 결론을 낸다. lapse는 참고로 담기만 하고 결론에 쓰지 않는다.
    ///
    /// - Parameter experimentStars: 이 실험 별자리의 별. 무효 측정은 여기서 다시 거른다.
    public static func judge(
        baseline choice: BaselineChoice,
        experimentStars: [StarSample],
        rules: ExperimentRules = .provisional
    ) -> ExperimentVerdict {
        let baseline: Baseline
        switch choice {
        case .ready(let ready):
            baseline = ready
        case .notEnough(let have, let need):
            return .notEnoughYet(missing: .baseline, have: have, need: need)
        }

        let stars = experimentStars.filter(\.isStar).sorted { $0.startedAt < $1.startedAt }
        let need = max(rules.minimumExperimentCount, 1)
        guard stars.count >= need else {
            return .notEnoughYet(missing: .experiment, have: stars.count, need: need)
        }

        let median = PVTSessionSummary.median(of: stars.compactMap(\.medianRTms).sorted()) ?? 0
        let comparison = ExperimentComparison(
            baseline: baseline,
            experimentStars: stars,
            experimentMedianRTms: median,
            differenceMs: median - baseline.medianRTms,
            experimentMeanLapses: Double(stars.map(\.lapseCount).reduce(0, +)) / Double(stars.count)
        )

        guard abs(comparison.differenceMs) > baseline.spreadMs else {
            return .withinUsualSpread(comparison)
        }
        return .differed(comparison, direction: comparison.differenceMs > 0 ? .slower : .faster)
    }
}
