import Foundation

/// 실험 노트(v2 "나만의 밤하늘")의 판정 규칙 — ROADMAP §3-2.
///
/// 여기의 숫자는 **모두 임시값**이다. 출처 있는 값이 없어 판단으로 골랐고(제2조 1항), 고른 이유는
/// ROADMAP §3-2 표에 있다. 실데이터가 쌓이면 다시 정한다(ROADMAP §5-4). 판정 코드는 이 값을 직접 쓰지 않고
/// 이 묶음을 받아서 쓰므로, 값을 바꿀 곳은 여기 한 곳이다.
public struct ExperimentRules: Equatable, Sendable {
    /// 처음 이 수만큼의 **유효** 측정은 연습 별로 보고 모든 비교에서 뺀다(X1, 연습 효과).
    public var practiceCount: Int
    /// 기준(최근 평소 별 또는 기준 별자리)에 필요한 별 수(X2).
    public var baselineCount: Int
    /// 실험 별자리가 결론을 내기 위한 최소 별 수(X5).
    public var minimumExperimentCount: Int
    /// 최근 평소 별로 인정하는 기간. 이보다 오래된 별만 남으면 기준이 낡았다고 본다(X2).
    public var staleAfter: TimeInterval

    public init(practiceCount: Int, baselineCount: Int, minimumExperimentCount: Int, staleAfter: TimeInterval) {
        self.practiceCount = practiceCount
        self.baselineCount = baselineCount
        self.minimumExperimentCount = minimumExperimentCount
        self.staleAfter = staleAfter
    }

    /// 임시값 묶음(2026-12-28): 연습 5 · 기준 7 · 실험 최소 7 · 4주.
    /// "달랐다"의 규칙(차이 > 기준 표준편차)은 `ExperimentVerdict`에 있다.
    public static let provisional = ExperimentRules(
        practiceCount: 5,
        baselineCount: 7,
        minimumExperimentCount: 7,
        staleAfter: 28 * 24 * 60 * 60
    )
}
