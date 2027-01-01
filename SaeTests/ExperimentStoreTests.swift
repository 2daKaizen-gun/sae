import Foundation
import SaeSky
import SaeTiming
import SwiftData
import Testing
@testable import Sae

/// 실험과 그 별 — 어떤 측정이 어느 실험에 속하는가(ROADMAP §3-2 X3, §3-3).
@MainActor
struct ExperimentStoreTests {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }

    init() throws {
        container = try MeasurementData.inMemoryContainer()
    }

    private static let start = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_800_000_000))
    private static func day(_ number: Int, hour: Double = 8) -> Date {
        start.addingTimeInterval(Double(number) * 86_400 + hour * 3_600)
    }

    private func measure(_ days: Range<Int>, valid: Bool = true) throws {
        for day in days {
            try PVTSessionStore.save(PVTSessionStoreTests.result(valid: valid, startedAt: Self.day(day)), in: context)
        }
    }

    private func sessions() throws -> [PVTSession] {
        try context.fetch(FetchDescriptor<PVTSession>(sortBy: [SortDescriptor(\.startedAt)]))
    }

    private func experiments() throws -> [Experiment] { try context.fetch(FetchDescriptor<Experiment>()) }

    /// 연습 5 + 기준 7 뒤에 백조자리(별 8개)를 시작한 상태.
    private func startCygnus() throws -> Experiment {
        try measure(0..<12)
        try ExperimentStore.start(.idea(.earlierBed), shapeKey: "cygnus", at: Self.day(12, hour: 0), in: context)
        return try #require(try experiments().first)
    }

    @Test func onlyMeasurementsAfterTheStartBelongToTheExperiment() throws {
        let experiment = try startCygnus()
        try measure(12..<15)
        #expect(try sessions().map(\.experimentID) == Array(repeating: nil, count: 12) + Array(repeating: experiment.id, count: 3))
    }

    /// 자리가 다 차면 다음 측정은 평소 별이다. 무효 측정은 자리를 쓰지 않는다.
    @Test func aFullConstellationTakesNoMoreStars() throws {
        let experiment = try startCygnus()
        try measure(12..<15)
        try measure(15..<17, valid: false)
        try measure(17..<22)
        #expect(try ExperimentStore.drawing(at: Self.day(22), in: context) == nil)
        try measure(22..<23)

        let own = try sessions().filter { $0.experimentID == experiment.id }
        #expect(own.count(where: \.starSample.isStar) == 8)
        #expect(try sessions().last?.experimentID == nil)
    }

    @Test func measurementsAfterStoppingAreUsualAgain() throws {
        let experiment = try startCygnus()
        try measure(12..<14)
        try ExperimentStore.stop(experiment, at: Self.day(14, hour: 0), in: context)
        try measure(14..<15)
        #expect(try sessions().suffix(3).map(\.experimentID) == [experiment.id, experiment.id, nil])
    }

    @Test func anExperimentNeedsABaselineFirst() throws {
        try measure(0..<11)
        #expect(throws: ExperimentStore.StartError.baselineNotReady) {
            try ExperimentStore.start(.idea(.shortNap), shapeKey: "leo", at: Self.day(11), in: context)
        }
        #expect(try experiments().isEmpty)
    }

    @Test func onlyOneExperimentAtATime() throws {
        let experiment = try startCygnus()
        #expect(throws: ExperimentStore.StartError.alreadyDrawing) {
            try ExperimentStore.start(.own("차 마시기"), shapeKey: "leo", at: Self.day(13), in: context)
        }
        try ExperimentStore.stop(experiment, at: Self.day(13), in: context)
        try ExperimentStore.start(.own("차 마시기"), shapeKey: "leo", at: Self.day(14), in: context)
        #expect(try ExperimentStore.drawing(at: Self.day(15), in: context)?.ownWords == "차 마시기")
    }

    @Test func aShapeOutsideTheCatalogueIsRefused() throws {
        try measure(0..<12)
        #expect(throws: ExperimentStore.StartError.unknownShape) {
            try ExperimentStore.start(.idea(.shortNap), shapeKey: "no-such-shape", at: Self.day(12), in: context)
        }
    }

    /// 별자리를 지워도 측정과 점수는 남고, 그 측정은 평소 기준에 들어오지 않는다.
    @Test func deletingAConstellationKeepsItsMeasurementsOutOfTheBaseline() throws {
        let experiment = try startCygnus()
        try measure(12..<20)
        let before = try MeasurementData.counts(in: context)
        try ExperimentStore.delete(experiment, in: context)

        var after = try MeasurementData.counts(in: context)
        #expect(after.experiments == 0)
        after.experiments = before.experiments
        #expect(after == before)

        let counted = PracticeSplit.split(try sessions().map(\.starSample)).counted
        guard case .ready(let baseline) = Baseline.choose(from: counted, before: Self.day(20)) else {
            Issue.record("기준이 있어야 한다"); return
        }
        #expect(baseline.stars.map(\.startedAt) == (5..<12).map { Self.day($0) })
    }
}
