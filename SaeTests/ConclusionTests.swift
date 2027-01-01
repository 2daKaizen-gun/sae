import Foundation
import SaeTiming
import SwiftData
import Testing
@testable import Sae

/// 완성 화면의 숫자와 글 — 저장했다 꺼낸 측정에서 나온 결론이 설계 문서의 계산 예시와 같아야 한다(score-algorithm §8-2).
@MainActor
struct ConclusionTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        container = try MeasurementData.inMemoryContainer()
    }

    private static let start = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_800_000_000))
    private static func day(_ number: Int) -> Date { start.addingTimeInterval(Double(number) * 86_400 + 8 * 3_600) }

    private func measure(_ medians: [Double], from first: Int) throws {
        for (offset, median) in medians.enumerated() {
            let outcomes = (0..<12).map { TrialOutcome.valid(reactionTimeMs: median + Double($0 * 2 - 11)) }
            let summary = PVTSessionSummary.make(from: outcomes)
            let trials = outcomes.enumerated().map { index, outcome in
                TrialRecord(index: index, interStimulusMs: 3_000, onsetTime: Double(index) * 5,
                            responseTime: Double(index) * 5 + 0.3, outcome: outcome)
            }
            try PVTSessionStore.save(PVTSessionResult(
                startedAt: Self.day(first + offset), startTime: 0, endTime: 80, displayRefreshHz: 60,
                calibrationOffsetMs: 0, trials: trials, summary: summary, validity: SessionValidator.evaluate(summary)
            ), in: context)
        }
    }

    private func verdict(trial: [Double]) throws -> ExperimentVerdict {
        try measure([350, 350, 350, 350, 350], from: 0)
        try measure([290, 300, 300, 310, 310, 320, 330], from: 5)
        try ExperimentStore.start(.idea(.earlierBed), shapeKey: "cygnus", at: Self.day(12).addingTimeInterval(-60), in: context)
        try measure(trial, from: 12)
        let experiment = try #require(try context.fetch(FetchDescriptor<Experiment>()).first)
        return ExperimentVerdict.conclude(
            experiment: experiment.id, startedAt: experiment.startedAt,
            measurements: try context.fetch(FetchDescriptor<PVTSession>()).map(\.starSample)
        )
    }

    @Test func theScreenShowsTheNumbersOfTheWorkedExample() throws {
        let verdict = try verdict(trial: [290, 295, 288, 300, 292, 285, 297, 292])
        #expect(ConclusionText.headline(for: verdict) == String(localized: "conclusion.faster"))
        let comparison = try #require(verdict.comparison)
        #expect(comparison.experimentStars.count == 8)

        // 소수점 기호는 언어마다 다를 수 있어 같은 형식으로 견준다.
        let values = Dictionary(uniqueKeysWithValues: ConclusionText.rows(for: comparison).map { ($0.id, $0.value) })
        #expect(values["baseline"] == ConclusionText.milliseconds(310))
        #expect(values["spread"] == "±" + ConclusionText.milliseconds(13.4519)) // √180.952
        #expect(values["experiment"] == ConclusionText.milliseconds(292))
        #expect(values["difference"] == "−" + ConclusionText.milliseconds(18))
    }

    @Test func aSmallDifferenceIsWithinTheUsualSpread() throws {
        let verdict = try verdict(trial: [302, 307, 300, 312, 304, 297, 309, 304])
        #expect(ConclusionText.headline(for: verdict) == String(localized: "conclusion.within"))
    }

    @Test func aSlowerPeriodIsSaidAsAFact() throws {
        let verdict = try verdict(trial: [335, 340, 333, 345, 337, 330, 342, 337])
        #expect(ConclusionText.headline(for: verdict) == String(localized: "conclusion.slower"))
        #expect(ConclusionText.rows(for: try #require(verdict.comparison)).first { $0.id == "difference" }?.value.hasPrefix("+") == true)
    }

    /// 결론이 무엇이든 보이는 줄은 같다.
    @Test func everyConclusionHasTheSameRows() throws {
        let faster = try #require(try verdict(trial: [290, 295, 288, 300, 292, 285, 297, 292]).comparison)
        #expect(ConclusionText.rows(for: faster).map(\.id) == ["baseline", "spread", "experiment", "difference", "lapses"])
    }
}
