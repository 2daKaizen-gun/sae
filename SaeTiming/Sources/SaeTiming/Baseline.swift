import Foundation

/// 실험과 비교할 "평소"(기준) — ROADMAP §3-2 X2.
///
/// 80초 측정은 같은 상태에서도 날마다 달라진다. 그래서 기준은 값 하나가 아니라 **평소 값과 평소 흔들림 폭**이다.
/// 실험의 차이는 이 흔들림 폭에 견주어서만 말한다(`ExperimentVerdict`).
public struct Baseline: Equatable, Sendable {
    /// 기준을 어디서 가져왔는지 — 화면이 "최근 2주의 평소 별" / "첫 기준 별자리"를 구분해 보일 수 있게.
    public enum Source: Equatable, Sendable {
        /// 실험 시작 전, 낡지 않은 기간 안의 가장 최근 평소 별들.
        case recentUsualStars
        /// 최근 평소 별이 모자라 첫 기준 별자리(연습 뒤 처음 별들)를 썼다.
        case baselineConstellation
    }

    public let source: Source
    /// 기준에 쓴 별, 시간순.
    public let stars: [StarSample]
    /// 별마다의 중앙값 반응시간을 다시 중앙값으로 — 기준의 평소 값(ms).
    public let medianRTms: Double
    /// 별마다의 중앙값 반응시간의 표본 표준편차 — 평소 흔들림 폭(ms). 별이 하나면 0.
    public let spreadMs: Double
    /// lapse 평균 — 판정에 쓰지 않는 참고값.
    public let meanLapses: Double
    /// 기준의 가장 최근 별도 `staleAfter`보다 오래됐는지. 사에짱이 새 기준 별자리를 제안할 근거.
    public let isStale: Bool
}

/// 기준을 고른 결과 — 별이 모자라면 몇 개가 더 필요한지 말한다("아직 판단할 수 없다"의 근거).
public enum BaselineChoice: Equatable, Sendable {
    case ready(Baseline)
    case notEnough(have: Int, need: Int)
}

extension Baseline {
    /// 실험 시작 전의 별들로 기준을 고른다.
    ///
    /// - Parameter counted: 연습 별을 뺀 별들(`PracticeSplit.counted`). 실험 별자리에 속한 별과 무효 측정,
    ///   실험 시작 시각 이후의 별은 여기서 다시 거른다.
    /// 1. 실험 시작 전 `staleAfter` 안의 평소 별이 `baselineCount`개 이상이면 **가장 최근** 그만큼을 쓴다.
    /// 2. 모자라면 첫 기준 별자리 — 평소 별 중 **가장 이른** `baselineCount`개 — 를 쓰고, 낡았는지 표시한다.
    /// 3. 그것도 모자라면 `notEnough`.
    public static func choose(
        from counted: [StarSample],
        before experimentStart: Date,
        rules: ExperimentRules = .provisional
    ) -> BaselineChoice {
        let need = max(rules.baselineCount, 1)
        let usual = counted
            .filter { $0.isStar && $0.experimentID == nil && $0.startedAt < experimentStart }
            .sorted { $0.startedAt < $1.startedAt }
        let freshFrom = experimentStart.addingTimeInterval(-rules.staleAfter)

        let recent = usual.filter { $0.startedAt >= freshFrom }
        if recent.count >= need {
            return .ready(make(source: .recentUsualStars, stars: Array(recent.suffix(need)), freshFrom: freshFrom))
        }
        if usual.count >= need {
            return .ready(make(source: .baselineConstellation, stars: Array(usual.prefix(need)), freshFrom: freshFrom))
        }
        return .notEnough(have: usual.count, need: need)
    }

    private static func make(source: Source, stars: [StarSample], freshFrom: Date) -> Baseline {
        let medians = stars.compactMap(\.medianRTms)
        return Baseline(
            source: source,
            stars: stars,
            medianRTms: PVTSessionSummary.median(of: medians.sorted()) ?? 0,
            spreadMs: sampleStandardDeviation(of: medians),
            meanLapses: Double(stars.map(\.lapseCount).reduce(0, +)) / Double(stars.count),
            isStale: (stars.last?.startedAt ?? freshFrom) < freshFrom
        )
    }

    /// 표본 표준편차(n − 1로 나눔). 값이 하나 이하면 흔들림을 잴 수 없으므로 0.
    static func sampleStandardDeviation(of values: [Double]) -> Double {
        guard values.count > 1 else { return 0 }
        let mean = values.reduce(0, +) / Double(values.count)
        let squares = values.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
        return (squares / Double(values.count - 1)).squareRoot()
    }
}
