import Foundation

/// 연습 별 가르기 — ROADMAP §3-2 X1.
///
/// PVT는 처음 몇 번 익숙해지며 빨라진다(연습 효과). 이 빨라짐이 기준에 섞이면, 나중의 실험이
/// 실제로는 아무 효과가 없어도 "달랐다"로 보일 수 있다. 그래서 처음 몇 개의 별은 연습 별로 표시하고
/// 모든 비교에서 뺀다. 연습 별은 점수와 무관한 표시다(별은 평가하지 않는다, ROADMAP §3-1).
public struct PracticeSplit: Equatable, Sendable {
    /// 시간순으로 처음 `practiceCount`개의 별.
    public let practice: [StarSample]
    /// 연습 뒤의 별 — 기준과 실험이 쓰는 별. 시간순.
    public let counted: [StarSample]

    /// 측정들을 연습 별과 나머지로 나눈다.
    ///
    /// 무효 측정은 별이 아니므로 어느 쪽에도 넣지 않고, 연습 개수도 **유효한 별만** 센다
    /// (무효 측정이 연습 기간을 대신 채우지 않게). 입력 순서와 상관없이 시작 시각으로 정렬한다.
    public static func split(
        _ samples: [StarSample],
        rules: ExperimentRules = .provisional
    ) -> PracticeSplit {
        let stars = samples.filter(\.isStar).sorted { $0.startedAt < $1.startedAt }
        let practiceCount = min(max(rules.practiceCount, 0), stars.count)
        return PracticeSplit(
            practice: Array(stars.prefix(practiceCount)),
            counted: Array(stars.dropFirst(practiceCount))
        )
    }
}
