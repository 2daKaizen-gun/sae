import Foundation
import SwiftData
import Testing
import SaeSky
import SaeTiming
@testable import Sae

/// 저장된 측정 → 별. 저장했다 꺼내도 별과 점수가 처음 결과와 같아야 한다.
@MainActor
struct SessionStarTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        container = try ModelContainer(
            for: PVTSession.self, DailyScore.self, HRVReading.self, TremorReading.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private static func result(_ outcomes: [TrialOutcome], indices: [Int]? = nil) -> PVTSessionResult {
        let summary = PVTSessionSummary.make(from: outcomes)
        let trials = outcomes.enumerated().map { offset, outcome in
            TrialRecord(
                index: indices?[offset] ?? offset,
                interStimulusMs: 3_000,
                onsetTime: outcome == .falseStart ? nil : Double(offset) * 5,
                responseTime: outcome.reactionTimeMs.map { Double(offset) * 5 + $0 / 1_000 },
                outcome: outcome
            )
        }
        return PVTSessionResult(
            startedAt: Date(), startTime: 0, endTime: 80, displayRefreshHz: 60, calibrationOffsetMs: 0,
            trials: trials, summary: summary, validity: SessionValidator.evaluate(summary)
        )
    }

    private func saved(_ result: PVTSessionResult) throws -> PVTSession {
        try PVTSessionStore.save(result, in: context)
        return try #require(try context.fetch(FetchDescriptor<PVTSession>()).first)
    }

    @Test func aStoredSessionGivesTheSameStarAndScore() throws {
        let result = PVTSessionStoreTests.result(valid: true, lapses: 2)
        let session = try saved(result)

        #expect(session.starShape == StarShape(outcomes: result.trials.map(\.outcome)))
        #expect(session.starShape?.rays.count == 12)
        #expect(session.saeScore == SaeScorer.score(from: result.summary, validity: result.validity))
        #expect(session.saeScore?.score == (try context.fetch(FetchDescriptor<DailyScore>())).first?.score)
    }

    /// false start는 다음 자극과 같은 순번으로 저장된다. 빛줄기는 그래도 자극 12개뿐이고, 무응답 자리는 비어 있다.
    @Test func falseStartsAreNotRaysAndMissesStayEmpty() throws {
        var outcomes = (0..<11).map { TrialOutcome.valid(reactionTimeMs: 280 + Double($0) * 5) }
        outcomes.append(.noResponse)
        outcomes.insert(.falseStart, at: 3)
        let session = try saved(Self.result(outcomes, indices: [0, 1, 2, 3, 3, 4, 5, 6, 7, 8, 9, 10, 11]))

        let shape = try #require(session.starShape)
        #expect(shape.rays.count == 12)
        #expect(shape.rays.last == .some(nil))
        #expect(shape.rays.compactMap { $0 }.count == 11)
        #expect(session.saeScore?.evidence.falseStartCount == 1)
    }

    @Test func anInvalidSessionIsNeitherAStarNorAScore() throws {
        let session = try saved(PVTSessionStoreTests.result(valid: false))
        #expect(session.saeScore == nil)
        #expect(NightSky(sessions: [session]).stars.isEmpty)
    }

    /// 같은 날 두 번 재면 하루 점수는 하나지만 별은 둘이다.
    @Test func twoMeasurementsInADayAreTwoStars() throws {
        let now = Date()
        try PVTSessionStore.save(PVTSessionStoreTests.result(valid: true, startedAt: now), in: context)
        try PVTSessionStore.save(PVTSessionStoreTests.result(valid: true, startedAt: now.addingTimeInterval(1)), in: context)
        #expect(try context.fetchCount(FetchDescriptor<DailyScore>()) == 1)
        #expect(NightSky(sessions: try context.fetch(FetchDescriptor<PVTSession>())).stars.count == 2)
    }
}
