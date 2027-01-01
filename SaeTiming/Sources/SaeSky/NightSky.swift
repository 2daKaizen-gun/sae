import Foundation
import SaeTiming

/// 밤하늘 — 측정들이 어느 별이 되어 **어디에** 놓이는가(ROADMAP §3-3).
///
/// 저장하지 않고 측정에서 매번 계산한다. 순서와 유효 여부만 보고, **점수나 반응시간은 보지 않는다** —
/// 자리가 결과에 따라 달라지면 별이 평가가 된다(ROADMAP §3-1).
///
/// 하늘에는 **별자리 하나와 그 뒤의 별만** 있다. 별자리마다 별이 많아서(최대 14개) 지난 별까지 그리면 겹친다.
///
/// 실험이 없을 때(기준 별자리):
/// 1. 처음 몇 개는 연습 별(`PracticeSplit`과 같은 규칙).
/// 2. 다음은 기준 별자리의 자리를 순서대로 채운다.
/// 3. 그 뒤는 흩어진 별.
///
/// 실험이 있을 때: 그 실험의 별이 별자리의 자리를 순서대로 채우고, 실험을 시작한 뒤의 평소 별은 흩어진 별이 된다.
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

    /// 하늘에 그릴 실험.
    public struct DrawnExperiment: Equatable, Sendable {
        public let id: UUID
        public let startedAt: Date
        public let constellation: CatalogConstellation

        public init(id: UUID, startedAt: Date, constellation: CatalogConstellation) {
            self.id = id
            self.startedAt = startedAt
            self.constellation = constellation
        }
    }

    /// 그리고 있는(또는 마지막으로 그린) 별자리.
    public let constellation: CatalogConstellation
    /// 이 하늘의 모든 별, 시간순.
    public private(set) var stars: [Star]
    /// 이 하늘이 그리는 실험. 없으면 기준 별자리다.
    public let experimentID: UUID?
    /// 연습 별이 몇 개 필요한지.
    public let practiceGoal: Int
    /// 흩어진 별의 자리 — 별자리마다 비어 있는 하늘이 다르다.
    let scatteredPlaces: [ConstellationShape.Point]

    public init(
        measurements: [(id: UUID, sample: StarSample)],
        experiment: DrawnExperiment? = nil,
        rules: ExperimentRules = .provisional
    ) {
        constellation = experiment?.constellation ?? ConstellationCatalog.baseline
        experimentID = experiment?.id
        practiceGoal = rules.practiceCount
        scatteredPlaces = SkyLayout.scatteredPlaces(around: constellation.shape)

        let places = constellation.shape.stars.count
        let all = measurements.filter(\.sample.isStar).sorted { $0.sample.startedAt < $1.sample.startedAt }
        // 어느 실험에도 속하지 않은 별. 지운 실험의 별도 평소 별이 아니므로 여기 없다.
        let usual = all.filter { $0.sample.experimentID == nil }
        let practice: [(id: UUID, sample: StarSample)]
        let drawn: [(id: UUID, sample: StarSample)]
        let scattered: [(id: UUID, sample: StarSample)]
        if let experiment {
            practice = []
            drawn = all.filter { $0.sample.experimentID == experiment.id }
            scattered = usual.filter { $0.sample.startedAt >= experiment.startedAt }
        } else {
            practice = Array(usual.prefix(PracticeSplit.split(measurements.map(\.sample), rules: rules).practice.count))
            drawn = Array(usual.dropFirst(practice.count).prefix(places))
            scattered = Array(usual.dropFirst(practice.count + drawn.count))
        }
        func stars(_ group: [(id: UUID, sample: StarSample)], _ place: (Int) -> Place) -> [Star] {
            group.enumerated().map { Star(id: $1.id, startedAt: $1.sample.startedAt, place: place($0)) }
        }
        self.stars = (stars(practice, Place.practice) + stars(Array(drawn.prefix(places)), Place.constellation)
            + stars(scattered, Place.scattered)).sorted { $0.startedAt < $1.startedAt }
    }

    /// 별자리에서 채워진 자리 수.
    public var filledCount: Int {
        stars.count { if case .constellation = $0.place { true } else { false } }
    }

    /// 흩어진 별을 뺀 하늘 — 별자리 하나만 따로 볼 때.
    public var constellationOnly: NightSky {
        var sky = self
        sky.stars.removeAll { if case .scattered = $0.place { true } else { false } }
        return sky
    }

    /// 별자리의 자리가 모두 찼는가.
    public var isFull: Bool { filledCount == constellation.shape.stars.count }

    /// 지금까지의 연습 별 수.
    public var practiceCount: Int {
        stars.count { if case .practice = $0.place { true } else { false } }
    }

    /// 화면에 보이는 별 — 흩어진 별은 자리 수만큼 최근 것만. 나머지는 모두 보인다.
    public var visibleStars: [Star] {
        let scattered = stars.count - practiceCount - filledCount
        return stars.filter { star in
            guard case .scattered(let number) = star.place else { return true }
            return number >= scattered - scatteredPlaces.count
        }
    }

    public func star(for id: UUID) -> Star? {
        stars.first { $0.id == id }
    }

    /// 누른 곳에서 가장 가까운 별. 너무 멀면 없다.
    ///
    /// 실제 별자리에는 가까이 붙은 별이 있다(오리온 허리띠는 좁은 iPhone에서 약 24pt). 별마다 44pt 버튼을 두면
    /// 서로 덮으므로, 누른 자리 하나에서 가장 가까운 별을 고른다.
    public func star(near point: ConstellationShape.Point) -> Star? {
        func distance(_ star: Star) -> Double {
            let place = SkyLayout.position(of: star.place, in: self)
            return ((place.x - point.x) * (place.x - point.x) + (place.y - point.y) * (place.y - point.y)).squareRoot()
        }
        guard let nearest = visibleStars.min(by: { distance($0) < distance($1) }),
              distance(nearest) <= SkyLayout.tapReach else { return nil }
        return nearest
    }
}

/// 밤하늘 그림 안의 좌표 — 너비를 100으로 본 단위. 별자리·연습 별·흩어진 별의 자리를 여기서만 정한다.
///
/// 흩어진 별과 연습 별은 다른 별에서 `minimumSpacing` 이상 떨어져 있다. 별자리 안의 별은 실제 모양을 따르므로 더
/// 가까울 수 있고, 그래서 누르기는 가장 가까운 별을 고른다(`NightSky.star(near:)`).
public enum SkyLayout {
    public static let width = 100.0
    public static let height = 92.0

    /// 가장 좁은 iPhone(너비 375pt)에서 44pt — 누르는 영역의 최소 크기.
    public static let minimumSpacing = width * 44 / 375

    /// 누른 곳이 별에서 이만큼까지 벗어나도 그 별로 본다 — 지름이 누르는 영역의 최소 크기.
    static let tapReach = minimumSpacing / 2

    /// 별자리 그림(0–100)을 하늘에 놓는 배율과 위치.
    static let constellationScale = 0.78
    static let constellationOrigin = ConstellationShape.Point(x: 11, y: 8)

    /// 한 번에 보이는 흩어진 별의 수.
    public static let scatteredCount = 7

    /// 흩어진 별의 자리 후보. 앞에서부터 쓴다. 하늘에 고루 퍼지고 줄을 맞춘 듯 보이지 않게 손으로 골랐다.
    /// 처음 일곱은 작은곰자리 둘레의 자리다.
    private static let scatteredCandidates: [ConstellationShape.Point] = [
        .init(x: 60, y: 18), .init(x: 10, y: 40), .init(x: 90, y: 30), .init(x: 38, y: 62),
        .init(x: 78, y: 12), .init(x: 12, y: 63), .init(x: 25, y: 49),
        .init(x: 91, y: 62), .init(x: 8, y: 14), .init(x: 35, y: 14), .init(x: 74, y: 84),
        .init(x: 90, y: 82), .init(x: 10, y: 84), .init(x: 40, y: 84), .init(x: 56, y: 70),
        .init(x: 92, y: 46), .init(x: 24, y: 76), .init(x: 76, y: 66), .init(x: 22, y: 30),
        .init(x: 54, y: 34), .init(x: 70, y: 34), .init(x: 8, y: 26), .init(x: 92, y: 12),
        .init(x: 58, y: 85), .init(x: 25, y: 85), .init(x: 40, y: 44),
    ]

    /// 이 별자리 둘레의 빈 하늘 — 별자리의 별과도, 서로와도 충분히 떨어진 자리들.
    ///
    /// 순서대로 쓰고, 다 쓰면 처음 자리부터 다시 쓴다 — 새 별이 생겨도 나머지 별은 제자리에 남는다.
    static func scatteredPlaces(around shape: ConstellationShape) -> [ConstellationShape.Point] {
        var taken = shape.stars.map(position(ofConstellationPoint:))
        var places: [ConstellationShape.Point] = []
        for candidate in scatteredCandidates where places.count < scatteredCount {
            guard taken.allSatisfy({ hypot($0.x - candidate.x, $0.y - candidate.y) >= minimumSpacing }) else { continue }
            places.append(candidate)
            taken.append(candidate)
        }
        return places
    }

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
        case .scattered(let index): sky.scatteredPlaces[index % sky.scatteredPlaces.count]
        }
    }
}
