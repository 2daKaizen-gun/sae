import Foundation

/// 별 하나 = 측정 하나 — 실험 판정이 읽는 최소한의 값(ROADMAP §3-3).
///
/// 저장 모델(SwiftData `PVTSession`)과 분리된 순수 값이다. 앱이 세션을 이 값으로 바꿔 넘기므로,
/// 판정은 시뮬레이터 없이 `swift test`로 증명할 수 있다(제1조 3항).
public struct StarSample: Equatable, Sendable {
    /// 측정을 시작한 시각 — 연습 별·최근 평소 별을 가르는 순서의 기준.
    public let startedAt: Date
    /// 이 측정의 중앙값 반응시간(ms). 실험 비교의 지표다(ROADMAP §3-2).
    public let medianRTms: Double?
    /// lapse 수 — 판정에는 쓰지 않고 참고로 함께 보인다.
    public let lapseCount: Int
    /// 세션 타당도 게이트(`SessionValidator`)를 통과했는지. 무효 측정은 별이 되지 않는다.
    public let isValid: Bool
    /// 이 별이 속한 실험 별자리. nil이면 **평소 별**(아무것도 바꾸지 않은 측정 — 기준 별자리와 흩어진 별).
    public let experimentID: UUID?

    public init(startedAt: Date, medianRTms: Double?, lapseCount: Int, isValid: Bool, experimentID: UUID? = nil) {
        self.startedAt = startedAt
        self.medianRTms = medianRTms
        self.lapseCount = lapseCount
        self.isValid = isValid
        self.experimentID = experimentID
    }

    /// 별이 되는 측정인지 — 유효하고 중앙값이 있어야 한다.
    public var isStar: Bool { isValid && medianRTms != nil }
}
