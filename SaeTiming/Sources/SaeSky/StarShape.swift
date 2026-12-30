import Foundation
import SaeTiming

/// 별 하나의 모양 — 측정 한 번의 반응들이 그리는 **빛줄기 별**(ROADMAP §3-3).
///
/// 자극 하나가 빛줄기 하나다. 길이는 반응시간을 **그날의 중앙값으로 나눈 값**이라, 빠르고 고른 날과 느리고
/// 고른 날이 같은 모양이 된다. 별에서 속도가 읽히지 않으므로 "큰 별 = 나쁜 날"이 되지 않는다(제2조).
/// 크기·밝기·색은 모든 별이 같아서 여기에 담지 않는다. 같은 원자료는 늘 같은 별이라 저장하지 않고 다시 그린다.
public struct StarShape: Equatable, Sendable {
    /// 빛줄기 하나.
    public struct Ray: Equatable, Sendable {
        /// 12시 방향에서 시계 방향으로 잰 각도(도).
        public let angleDegrees: Double
        /// 그날 중앙값을 1로 본 길이. `lengthRange` 안으로 자른 값.
        public let length: Double
    }

    /// 길이를 자르는 범위. **임시값, 출처 없음** — 목업에서 보기 좋은 값으로 골랐다(ROADMAP §5-4).
    /// 자르지 않으면 lapse 하나가 별자리의 옆 별까지 뻗는다.
    public static let lengthRange = 0.45...1.6

    /// 자극 순서대로의 빛줄기. **응답이 없던 자극은 그 자리를 비워 둔다** — 없는 값을 길이로 지어내지 않는다(제2조).
    public let rays: [Ray?]

    /// 자극 순서대로 놓은 반응시간(ms)으로 별을 만든다. 무응답은 `nil`이다.
    ///
    /// false start는 자극이 없었으므로 **넣지 않는다.** 저장된 trial에는 같은 순번으로 함께 들어 있으니
    /// 부르는 쪽이 걸러야 한다. 응답이 하나도 없으면 중앙값이 없어 별도 없다(`nil`).
    public init?(reactionTimesMs: [Double?]) {
        let responses = reactionTimesMs.compactMap { $0 }
        guard let median = PVTSessionSummary.make(
            from: responses.map { .valid(reactionTimeMs: $0) }
        ).medianRTms, median > 0 else { return nil }

        let step = 360.0 / Double(reactionTimesMs.count)
        rays = reactionTimesMs.enumerated().map { index, reactionTime in
            reactionTime.map { value in
                Ray(
                    angleDegrees: Double(index) * step,
                    length: min(max(value / median, Self.lengthRange.lowerBound), Self.lengthRange.upperBound)
                )
            }
        }
    }
}
