import Foundation
import SaeTiming
import Testing
@testable import SaeSky

/// 측정이 어느 자리의 별이 되는가 — 연습 5 → 작은곰자리 7 → 흩어진 별.
struct NightSkyTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private static func measurement(
        _ day: Int, medianRTms: Double? = 300, lapses: Int = 0, isValid: Bool = true, experimentID: UUID? = nil
    ) -> (id: UUID, sample: StarSample) {
        (UUID(), StarSample(
            startedAt: start.addingTimeInterval(Double(day) * 86_400),
            medianRTms: medianRTms, lapseCount: lapses, isValid: isValid, experimentID: experimentID
        ))
    }

    private static func sky(_ count: Int) -> NightSky {
        NightSky(measurements: (0..<count).map { measurement($0) })
    }

    @Test(arguments: [(0, 0, 0, 0), (3, 3, 0, 0), (5, 5, 0, 0), (6, 5, 1, 0), (12, 5, 7, 0), (13, 5, 7, 1), (20, 5, 7, 8)])
    func starsFillPracticeThenConstellationThenScatter(total: Int, practice: Int, filled: Int, scattered: Int) {
        let sky = Self.sky(total)
        #expect(sky.practiceCount == practice)
        #expect(sky.filledCount == filled)
        #expect(sky.stars.count - practice - filled == scattered)
    }

    @Test func placesAreNumberedInTimeOrder() {
        let places = Self.sky(14).stars.map(\.place)
        #expect(places == (0..<5).map(NightSky.Place.practice) + (0..<7).map(NightSky.Place.constellation)
            + [.scattered(0), .scattered(1)])
    }

    @Test func invalidMeasurementsAreNotStarsAndDoNotUseAPlace() {
        var all = (0..<6).map { Self.measurement($0) }
        all.insert(Self.measurement(2, isValid: false), at: 2)
        all.append(Self.measurement(9, medianRTms: nil))
        let sky = NightSky(measurements: all)
        #expect(sky.stars.count == 6)
        #expect(sky.stars.last?.place == .constellation(0))
    }

    @Test func inputOrderDoesNotMatter() {
        let all = (0..<13).map { Self.measurement($0) }
        #expect(NightSky(measurements: all) == NightSky(measurements: all.reversed()))
    }

    /// 자리는 결과를 보지 않는다 — 빠른 날과 느린 날이 같은 자리에 놓인다(별은 평가하지 않는다).
    @Test func resultsDoNotChangeWhereAStarGoes() {
        let fast = (0..<13).map { Self.measurement($0, medianRTms: 220) }
        let slow = fast.map { entry in
            (id: entry.id, sample: StarSample(
                startedAt: entry.sample.startedAt, medianRTms: 480, lapseCount: 6, isValid: true
            ))
        }
        #expect(NightSky(measurements: fast).stars == NightSky(measurements: slow).stars)
    }

    @Test func onlyTheLatestScatteredStarsAreShownAndTheyStayInPlace() {
        let nineteen = Self.sky(5 + 7 + 7)
        #expect(nineteen.visibleStars.count == 19)

        let more = Self.sky(5 + 7 + 9)
        #expect(more.visibleStars.count == 19)
        #expect(more.visibleStars.last == more.stars.last)
        // 보이는 흩어진 별들은 서로 다른 자리에 있고, 번호가 같은 별의 자리는 별이 늘어도 그대로다.
        let positions = more.visibleStars.map { SkyLayout.position(of: $0.place, in: more) }
        #expect(Set(positions).count == positions.count)
        #expect(SkyLayout.position(of: .scattered(3), in: more) == SkyLayout.position(of: .scattered(3), in: nineteen))
    }

    /// 기준까지 채우고 12일째에 실험을 시작해 별 `count`개를 모은 뒤, 평소 별 `after`개를 더 잰 하늘.
    private static func experimentSky(_ constellation: CatalogConstellation, stars count: Int, after: Int = 0) -> NightSky {
        let id = UUID()
        let all = (0..<12).map { measurement($0) }
            + (12..<(12 + count)).map { measurement($0, experimentID: id) }
            + (0..<after).map { measurement(12 + count + $0) }
        return NightSky(measurements: all, experiment: .init(
            id: id, startedAt: start.addingTimeInterval(12 * 86_400 - 1), constellation: constellation
        ))
    }

    /// 실험의 하늘에는 그 별자리와 그 뒤의 별만 있다 — 연습 별과 기준의 별은 지난 별자리에 있다.
    @Test(arguments: ConstellationCatalog.offered)
    func anExperimentSkyHasItsConstellationAndLaterStars(constellation: CatalogConstellation) {
        let places = constellation.shape.stars.count
        #expect(Self.experimentSky(constellation, stars: 0).stars.isEmpty)

        let drawing = Self.experimentSky(constellation, stars: 3)
        #expect(drawing.stars.map(\.place) == (0..<3).map(NightSky.Place.constellation))
        #expect(!drawing.isFull)

        let full = Self.experimentSky(constellation, stars: places, after: 2)
        #expect(full.isFull)
        #expect(full.stars.map(\.place) == (0..<places).map(NightSky.Place.constellation) + [.scattered(0), .scattered(1)])
        #expect(full.constellationOnly.stars == Array(full.stars.prefix(places)))
    }

    /// 지운 실험의 별은 기준 하늘에 평소 별로 나타나지 않는다.
    @Test func starsOfADeletedExperimentAreNotUsualStars() {
        let all = (0..<8).map { Self.measurement($0) } + (8..<14).map { Self.measurement($0, experimentID: UUID()) }
        let sky = NightSky(measurements: all)
        #expect(sky.stars.count == 8)
        #expect(sky.filledCount == 3)
    }

    /// 어느 별이든 그 자리를 누르면 그 별이 나온다 — 오리온 허리띠처럼 붙은 별도, 조금 빗나가게 눌러도.
    @Test(arguments: ConstellationCatalog.all)
    func tappingAStarFindsThatStar(constellation: CatalogConstellation) {
        let sky = Self.experimentSky(constellation, stars: constellation.shape.stars.count, after: 7)
        for star in sky.visibleStars {
            let place = SkyLayout.position(of: star.place, in: sky)
            #expect(sky.star(near: place)?.id == star.id)
            // 375pt 폭에서 약 10pt 빗나간 누르기.
            for (dx, dy) in [(2.7, 0.0), (-2.7, 0), (0, 2.7), (0, -2.7)] {
                #expect(sky.star(near: .init(x: place.x + dx, y: place.y + dy))?.id == star.id)
            }
        }
        #expect(sky.star(near: .init(x: -20, y: -20)) == nil)
    }

    /// 흩어진 별과 연습 별은 다른 모든 별에서 44pt 이상 떨어져 있고, 어느 별도 하늘 밖으로 나가지 않는다.
    @Test(arguments: ConstellationCatalog.offered)
    func starsAroundAnExperimentKeepTheirDistance(constellation: CatalogConstellation) {
        let places = constellation.shape.stars.count
        let sky = Self.experimentSky(constellation, stars: places, after: 7)
        let positions = sky.visibleStars.map { SkyLayout.position(of: $0.place, in: sky) }
        #expect(positions.count == places + 7)
        let margin = SkyLayout.minimumSpacing / 2
        for (index, a) in positions.enumerated() {
            #expect((margin...(SkyLayout.width - margin)).contains(a.x), "별 \(index)")
            #expect((margin...(SkyLayout.height - margin)).contains(a.y), "별 \(index)")
            for (other, b) in positions.enumerated() where other > index && other >= places {
                #expect(hypot(a.x - b.x, a.y - b.y) >= SkyLayout.minimumSpacing, "별 \(index)와 \(other)")
            }
        }
    }

    /// 기준의 하늘에서는 별자리 안의 별끼리도 44pt 이상 떨어져 있다.
    @Test func everyPlaceOfTheBaselineSkyIsFarApart() {
        let sky = Self.sky(5 + 7 + 7)
        let positions = sky.visibleStars.map { SkyLayout.position(of: $0.place, in: sky) }
        let margin = SkyLayout.minimumSpacing / 2
        for (index, a) in positions.enumerated() {
            #expect((margin...(SkyLayout.width - margin)).contains(a.x), "별 \(index)")
            #expect((margin...(SkyLayout.height - margin)).contains(a.y), "별 \(index)")
            for (other, b) in positions.enumerated() where other > index {
                #expect(hypot(a.x - b.x, a.y - b.y) >= SkyLayout.minimumSpacing, "별 \(index)와 \(other)")
            }
        }
    }
}
