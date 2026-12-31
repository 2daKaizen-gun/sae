import Foundation
import SaeTiming

/// 밤하늘 — 측정들이 어느 별이 되어 **어디에** 놓이는가(ROADMAP §3-3).
///
/// 저장하지 않고 측정에서 매번 계산한다. 순서와 유효 여부만 보고, **점수나 반응시간은 보지 않는다** —
/// 자리가 결과에 따라 달라지면 별이 평가가 된다(ROADMAP §3-1).
///
/// 1. 처음 몇 개는 연습 별(`PracticeSplit`과 같은 규칙).
/// 2. 다음은 기준 별자리의 자리를 순서대로 채운다.
/// 3. 그 뒤는 흩어진 별.
public struct NightSky: Equatable, Sendable {
    /// 별의 자리. 번호는 모두 0부터다.
    public enum Place: Equatable, Sendable {
        case practice(Int)
        case constellation(Int)
        case scattered(Int)
    }

    public struct Star: Equatable, Sendable, Identifiable {
        /// 부르는 쪽이 준 측정의 식별자.
        public let id: UUID
        public let startedAt: Date
        public let place: Place
    }

    /// 지금 채우고 있는 별자리.
    public let constellation: CatalogConstellation
    /// 모든 별, 시간순.
    public let stars: [Star]
    /// 연습 별이 몇 개 필요한지.
    public let practiceGoal: Int

    public init(
        measurements: [(id: UUID, sample: StarSample)],
        rules: ExperimentRules = .provisional,
        constellation: CatalogConstellation = ConstellationCatalog.baseline
    ) {
        let places = constellation.shape.stars.count
        let practiceCount = PracticeSplit.split(measurements.map(\.sample), rules: rules).practice.count
        self.constellation = constellation
        practiceGoal = rules.practiceCount
        stars = measurements
            .filter(\.sample.isStar)
            .sorted { $0.sample.startedAt < $1.sample.startedAt }
            .enumerated()
            .map { index, measurement in
                let counted = index - practiceCount
                let place: Place = if counted < 0 {
                    .practice(index)
                } else if counted < places {
                    .constellation(counted)
                } else {
                    .scattered(counted - places)
                }
                return Star(id: measurement.id, startedAt: measurement.sample.startedAt, place: place)
            }
    }

    /// 별자리에서 채워진 자리 수.
    public var filledCount: Int {
        stars.count { if case .constellation = $0.place { true } else { false } }
    }

    /// 지금까지의 연습 별 수.
    public var practiceCount: Int {
        stars.count { if case .practice = $0.place { true } else { false } }
    }

    /// 화면에 보이는 별 — 흩어진 별은 자리 수만큼 최근 것만. 나머지는 모두 보인다.
    public var visibleStars: [Star] {
        let scattered = stars.count - practiceCount - filledCount
        return stars.filter { star in
            guard case .scattered(let number) = star.place else { return true }
            return number >= scattered - SkyLayout.scatteredCount
        }
    }

    public func star(for id: UUID) -> Star? {
        stars.first { $0.id == id }
    }
}

/// 밤하늘 그림 안의 좌표 — 너비를 100으로 본 단위. 별자리·연습 별·흩어진 별의 자리를 여기서만 정한다.
///
/// 별마다 누를 수 있어야 하므로 어느 두 자리든 `minimumSpacing` 이상 떨어져 있다(테스트가 확인한다).
public enum SkyLayout {
    public static let width = 100.0
    public static let height = 92.0

    /// 가장 좁은 iPhone(너비 375pt)에서 44pt — 누르는 영역의 최소 크기.
    public static let minimumSpacing = width * 44 / 375

    /// 별자리 그림(0–100)을 하늘에 놓는 배율과 위치.
    static let constellationScale = 0.78
    static let constellationOrigin = ConstellationShape.Point(x: 11, y: 8)

    /// 흩어진 별의 자리. 별자리와 겹치지 않는 빈 하늘이다. 순서대로 쓰고, 다 쓰면 처음 자리부터 다시 쓴다 —
    /// 새 별이 생겨도 나머지 별은 제자리에 남는다.
    static let scattered: [ConstellationShape.Point] = [
        .init(x: 60, y: 18), .init(x: 10, y: 40), .init(x: 90, y: 30), .init(x: 38, y: 62),
        .init(x: 78, y: 12), .init(x: 12, y: 63), .init(x: 25, y: 49),
    ]

    /// 한 번에 보이는 흩어진 별의 수.
    public static var scatteredCount: Int { scattered.count }

    /// 별자리 그림의 한 점이 하늘에서 놓이는 곳.
    public static func position(ofConstellationPoint point: ConstellationShape.Point) -> ConstellationShape.Point {
        .init(
            x: constellationOrigin.x + point.x * constellationScale,
            y: constellationOrigin.y + point.y * constellationScale
        )
    }

    /// 연습 별 자리 — 하늘 아래쪽 한 줄, 가운데 맞춤.
    public static func position(ofPractice index: Int, of goal: Int) -> ConstellationShape.Point {
        let spacing = 13.0
        return .init(x: width / 2 + (Double(index) - Double(goal - 1) / 2) * spacing, y: 84)
    }

    public static func position(of place: NightSky.Place, in sky: NightSky) -> ConstellationShape.Point {
        switch place {
        case .practice(let index): position(ofPractice: index, of: sky.practiceGoal)
        case .constellation(let index): position(ofConstellationPoint: sky.constellation.shape.stars[index])
        case .scattered(let index): scattered[index % scattered.count]
        }
    }
}
