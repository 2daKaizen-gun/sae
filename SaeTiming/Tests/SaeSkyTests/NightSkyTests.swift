import Foundation
import SaeTiming
import Testing
@testable import SaeSky

/// 측정이 어느 자리의 별이 되는가 — 연습 5 → 작은곰자리 7 → 흩어진 별.
struct NightSkyTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private static func measurement(
        _ day: Int, medianRTms: Double? = 300, lapses: Int = 0, isValid: Bool = true
    ) -> (id: UUID, sample: StarSample) {
        (UUID(), StarSample(
            startedAt: start.addingTimeInterval(Double(day) * 86_400),
            medianRTms: medianRTms, lapseCount: lapses, isValid: isValid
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

    /// 가장 좁은 iPhone에서도 모든 별을 따로 누를 수 있고, 하늘 밖으로 나가지 않는다.
    @Test func everyPlaceCanBeTappedOnTheNarrowestPhone() {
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
