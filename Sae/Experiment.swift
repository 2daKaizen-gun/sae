import Foundation
import SaeSky
import SaeTiming
import SwiftData

/// 실험 하나 = 별자리 하나(ROADMAP §3-3) — 무엇을 바꿨고, 어떤 모양이고, 언제 시작했는가.
///
/// 저장하는 것은 **다시 계산할 수 없는 것**뿐이다. 채운 별 수와 완성 여부, 결론은 측정에서 매번 계산한다 —
/// 저장하면 측정과 어긋날 수 있다(제2조). 작은곰자리(기준)는 실험이 아니므로 여기 없다: 연습 뒤의 처음 평소 별이
/// 곧 기준이라, v1에서 쌓인 측정도 옮기는 작업 없이 그대로 들어간다.
@Model
final class Experiment {
    var id: UUID
    /// 바꿀 것을 후보에서 골랐으면 그 이름(`ExperimentIdea`). 문장이 아니라 이름을 저장해 화면 언어를 따른다.
    var ideaKey: String?
    /// 바꿀 것을 직접 적었으면 그 글.
    var ownWords: String?
    /// 별자리 모양 — 카탈로그의 고정된 키(`ConstellationCatalog`).
    var shapeKey: String
    /// 시작한 시각. 이 뒤의 측정만 이 실험의 별이 된다(ROADMAP §3-2 X3).
    var startedAt: Date
    /// 다 채우기 전에 그만둔 시각. 그만둔 별자리는 미완성으로 남고 결론이 없다.
    var stoppedAt: Date?

    init(id: UUID = UUID(), change: ExperimentChange, shapeKey: String, startedAt: Date) {
        self.id = id
        switch change {
        case .idea(let idea): ideaKey = idea.rawValue
        case .own(let words): ownWords = words
        }
        self.shapeKey = shapeKey
        self.startedAt = startedAt
    }

    var constellation: CatalogConstellation? { ConstellationCatalog.constellation(for: shapeKey) }
}

/// 바꿔 볼 것의 후보 — 사용자가 고르는 선택지일 뿐 앱이 권하지 않는다(ROADMAP §3-3, 2026-12-30 확정).
///
/// 이름은 저장되므로 한 번 내보낸 뒤에는 바꾸지 않는다.
enum ExperimentIdea: String, CaseIterable {
    case earlierBed
    case noAfternoonCoffee
    case walkAfterLunch
    case shortNap
    case screensOff
}

extension ExperimentIdea {
    /// 화면 언어로 된 이름.
    var title: String { String(localized: String.LocalizationValue(titleKey)) }
    var titleKey: String { "experiment.idea.\(rawValue)" }
}

extension Experiment {
    /// 무엇을 바꿨는가 — 화면에 보일 말. 직접 적은 글은 적은 그대로 보인다.
    var changeText: String { ideaKey.flatMap(ExperimentIdea.init)?.title ?? ownWords ?? "" }
}

/// 이번에 바꿀 것 하나.
enum ExperimentChange: Equatable {
    case idea(ExperimentIdea)
    case own(String)
}

/// 실험의 시작·그만두기·지우기, 그리고 지금 어느 실험을 그리고 있는가.
@MainActor
enum ExperimentStore {
    enum StartError: Error {
        /// 기준 별자리를 아직 다 채우지 않았다 — 기준이 없으면 어떤 실험도 결론을 낼 수 없다.
        case baselineNotReady
        /// 이미 그리는 별자리가 있다. 둘을 겹치면 어느 쪽 효과인지 가를 수 없다.
        case alreadyDrawing
        /// 카탈로그에 없는 모양.
        case unknownShape
    }

    static func start(
        _ change: ExperimentChange, shapeKey: String, at now: Date = Date(), in context: ModelContext
    ) throws {
        guard ConstellationCatalog.constellation(for: shapeKey) != nil else { throw StartError.unknownShape }
        let samples = try context.fetch(FetchDescriptor<PVTSession>()).map(\.starSample)
        guard hasBaseline(samples, before: now) else { throw StartError.baselineNotReady }
        guard try drawing(at: now, in: context) == nil else { throw StartError.alreadyDrawing }
        context.insert(Experiment(change: change, shapeKey: shapeKey, startedAt: now))
        try saveOrRollback(context)
    }

    static func stop(_ experiment: Experiment, at now: Date = Date(), in context: ModelContext) throws {
        experiment.stoppedAt = now
        try saveOrRollback(context)
    }

    /// 별자리만 지운다. 측정과 점수는 남고, 측정의 `experimentID`도 그대로 둔다 — 무언가를 바꾼 기간의 측정이라
    /// 별자리가 없어져도 평소 별이 되지 않는다.
    static func delete(_ experiment: Experiment, in context: ModelContext) throws {
        context.delete(experiment)
        try saveOrRollback(context)
    }

    /// 기준을 낼 만큼 평소 별이 모였는가.
    static func hasBaseline(_ samples: [StarSample], before now: Date = Date()) -> Bool {
        if case .ready = Baseline.choose(from: PracticeSplit.split(samples).counted, before: now) { true } else { false }
    }

    /// 그 시각에 측정을 시작하면 별이 들어갈 실험. 그만뒀거나 자리가 다 찼으면 없다.
    static func drawing(at moment: Date, in context: ModelContext) throws -> Experiment? {
        var latest = FetchDescriptor<Experiment>(
            predicate: #Predicate { $0.startedAt <= moment },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        latest.fetchLimit = 1
        guard let experiment = try context.fetch(latest).first, experiment.stoppedAt == nil,
              let places = experiment.constellation?.shape.stars.count
        else { return nil }
        let id: UUID? = experiment.id
        let own = try context.fetch(FetchDescriptor<PVTSession>(predicate: #Predicate { $0.experimentID == id }))
        return own.count(where: \.starSample.isStar) < places ? experiment : nil
    }

    private static func saveOrRollback(_ context: ModelContext) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
