#if DEBUG
import Foundation
import SwiftData
import SaeTiming

/// 화면 검증용 데모 데이터 — **DEBUG 빌드에서, 데모 실행 인자가 있을 때만** 쓴다.
///
/// - `-trendDemo`: 데모 저장소 + 추이 화면으로 바로 진입
/// - `-homeDemo`: 데모 저장소 + 홈(`-demoStars N`으로 별 수를 조절)
/// - `-demoExperiment N`(위의 것들과 함께): 기준까지 채운 뒤 실험을 시작해 별 N개(`-demoShape 키`로 모양)
/// - `-starDemo`: 데모 저장소 + 홈에서 마지막 별의 카드를 연 상태
/// - `-chooseDemo`: 데모 저장소(기준까지 채움) + 다음 별자리 고르기
/// - `-constellationDemo`: 다 채운 백조자리의 결론. 숫자는 `score-algorithm.md` §8-2의 예시와 같다.
///   `-demoVerdict within|slower`로 다른 결론, `-demoVerdict stopped`로 그만둔 별자리
/// - `-resultDemo`: 데모 저장소 + 유효 세션의 결과 화면(`-demoLapses N`·`-demoInvalid`·`-demoNoHistory`로 조절)
///
/// 여러 날의 기록이나 12번을 제때 누른 유효 세션은 실제로 만들기 어렵다. 그래서 시뮬레이터에서
/// 화면을 확인하려면 데이터를 만들어야 한다. 대신 두 가지를 지킨다:
/// 1. **메모리에만 둔다.** 기기의 실제 저장소(`default.store`)에는 한 줄도 쓰지 않는다.
/// 2. 점수를 손으로 적지 않는다. 가짜 trial을 **실제 저장 경로(`PVTSessionStore`)와 채점기**에 넣어,
///    화면의 별·점수·근거(lapse·중앙값)가 서로 맞게 한다. 릴리스 빌드에는 이 파일이 없다.
enum DemoData {
    private static let arguments = ["-trendDemo", "-homeDemo", "-resultDemo", "-starDemo", "-chooseDemo", "-constellationDemo"]

    /// 데모 저장소를 쓸지.
    static var isRequested: Bool { arguments.contains(where: CommandLine.arguments.contains) }
    static var opensTrend: Bool { CommandLine.arguments.contains("-trendDemo") }
    static var opensStar: Bool { CommandLine.arguments.contains("-starDemo") }
    static var opensChooser: Bool { CommandLine.arguments.contains("-chooseDemo") }
    static var opensConstellation: Bool { CommandLine.arguments.contains("-constellationDemo") }
    static var opensResult: Bool { CommandLine.arguments.contains("-resultDemo") }

    /// 측정 10개 = 연습 별 5 + 기준 별자리의 별 5. 오늘부터 며칠 전인지 · lapse 수 · 가장 빠른 RT(ms). 빠진 날(2, 5, 6, 10일 전)은 빈칸이다.
    private static let days: [(daysAgo: Int, lapses: Int, fastestMs: Double)] = [
        (13, 1, 250), (12, 0, 240), (11, 2, 270), (9, 3, 290), (8, 1, 260),
        (7, 0, 235), (4, 4, 300), (3, 2, 275), (1, 1, 255), (0, 0, 245),
    ]

    /// 한 번만 만든다 — `App.body`가 다시 평가될 때마다 새 저장소가 생기면 데이터가 초기화된다.
    @MainActor static let container: ModelContainer = makeContainer()

    @MainActor
    private static func makeContainer() -> ModelContainer {
        let container = try! MeasurementData.inMemoryContainer()
        let context = container.mainContext
        let today = Calendar.current.startOfDay(for: Date())
        if opensConstellation {
            fillConclusion(until: today, in: context)
            return container
        }

        // `-demoNoHistory`: 기록 없는 상태(첫 측정 대사 확인용).
        // `-demoStars N`: 어제까지 날마다 하나씩, 유효한 측정 N개(하늘이 찼을 때의 모습 확인용).
        let args = CommandLine.arguments
        let experimentStars = value(of: "-demoExperiment").flatMap(Int.init)
        let starCount = value(of: "-demoStars").flatMap(Int.init) ?? (opensChooser ? 12 : experimentStars.map { 12 + $0 })
        let specs = if args.contains("-demoNoHistory") {
            [(daysAgo: Int, lapses: Int, fastestMs: Double)]()
        } else if let starCount {
            (0..<max(starCount, 0)).reversed().map { i in
                (daysAgo: i + 1, lapses: days[i % days.count].lapses, fastestMs: days[i % days.count].fastestMs)
            }
        } else {
            days
        }
        for (index, spec) in specs.enumerated() where !(opensResult && spec.daysAgo == 0) {
            guard let day = Calendar.current.date(byAdding: .day, value: -spec.daysAgo, to: today) else { continue }
            if let experimentStars, index == specs.count - experimentStars { startExperiment(at: day, in: context) }
            // 실제 저장 경로를 그대로 쓴다 — 세션·trial·하루 점수가 앱이 남기는 것과 같은 모양이 된다.
            try! PVTSessionStore.save(
                result(outcomes: outcomes(lapses: spec.lapses, fastestMs: spec.fastestMs, seed: spec.daysAgo),
                       startedAt: morning(of: day)),
                in: context
            )
        }
        if experimentStars == 0 { startExperiment(at: today, in: context) }
        // 결과 화면은 방금 끝난 측정이 저장된 상태에서 뜬다. 앱과 같게 저장해 두어 별의 자리가 나오게 한다.
        if opensResult { try! PVTSessionStore.save(sampleResult, in: context) }
        return container
    }

    /// 실행 인자 바로 뒤의 값.
    private static func value(of argument: String) -> String? {
        let args = CommandLine.arguments
        return args.firstIndex(of: argument).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil }
    }

    @MainActor
    private static func startExperiment(at day: Date, in context: ModelContext) {
        try! ExperimentStore.start(.idea(.earlierBed), shapeKey: value(of: "-demoShape") ?? "cygnus", at: day, in: context)
    }

    /// 연습 5 + 기준 7 + 백조자리 8. 중앙값은 설계 문서의 계산 예시와 같다(기준 310 ±13.45, 실험 292).
    @MainActor
    private static func fillConclusion(until today: Date, in context: ModelContext) {
        let verdict = value(of: "-demoVerdict")
        let shift: Double = switch verdict { case "within": 12; case "slower": 45; default: 0 }
        let usual: [Double] = [350, 340, 345, 335, 330, 290, 300, 310, 330, 300, 320, 310]
        let trial = [290.0, 295, 288, 300, 292, 285, 297, 292].map { $0 + shift }
        let medians = usual + (verdict == "stopped" ? Array(trial.prefix(4)) : trial)
        for (index, median) in medians.enumerated() {
            guard let day = Calendar.current.date(byAdding: .day, value: index - medians.count, to: today) else { continue }
            if index == usual.count { startExperiment(at: day, in: context) }
            // 중앙값에서 위아래로 같은 만큼 벌어진 12개. 가장 느린 하나가 lapse가 되어도 중앙값은 그대로다.
            var ordered = (0..<12).map { TrialOutcome.valid(reactionTimeMs: median + Double($0 * 2 - 11) * 3) }
            if index % 3 == 0 { ordered[11] = .lapse(reactionTimeMs: 560) }
            let outcomes = ordered.indices.map { ordered[($0 * 5 + index) % 12] }
            try! PVTSessionStore.save(result(outcomes: outcomes, startedAt: morning(of: day)), in: context)
        }
        if verdict == "stopped", let experiment = try! context.fetch(FetchDescriptor<Experiment>()).first {
            try! ExperimentStore.stop(experiment, at: today, in: context)
        }
    }

    /// 12 trial: 응답은 가장 빠른 값에서 8ms씩 느려지고, lapse는 500ms를 넘긴다. 날마다 순서를 섞는다 —
    /// 빨라지는 순서대로 두면 모든 별이 같은 나선 모양이 된다.
    private static func outcomes(lapses: Int, fastestMs: Double, seed: Int) -> [TrialOutcome] {
        let ordered = (0..<(12 - lapses)).map { TrialOutcome.valid(reactionTimeMs: fastestMs + Double($0) * 8) }
            + (0..<lapses).map { TrialOutcome.lapse(reactionTimeMs: 560 + Double($0) * 40) }
        // 5와 12는 서로소라 순번이 겹치지 않는다.
        return ordered.indices.map { ordered[($0 * 5 + seed) % ordered.count] }
    }

    private static func result(outcomes: [TrialOutcome], startedAt: Date) -> PVTSessionResult {
        let summary = PVTSessionSummary.make(from: outcomes)
        let trials = outcomes.enumerated().map { index, outcome in
            let onset = Double(index) * 6 + 4
            return TrialRecord(
                index: index,
                interStimulusMs: 4_000,
                onsetTime: onset,
                responseTime: outcome.reactionTimeMs.map { onset + $0 / 1_000 },
                outcome: outcome
            )
        }
        return PVTSessionResult(
            startedAt: startedAt,
            startTime: 0,
            endTime: 78,
            displayRefreshHz: 60,
            calibrationOffsetMs: 0,
            trials: trials,
            summary: summary,
            validity: SessionValidator.evaluate(summary)
        )
    }

    /// 그날 아침 8시 12분. 오늘 아직 그 시각이 안 됐으면 지금으로 — 앞으로의 측정을 만들지 않는다.
    private static func morning(of day: Date) -> Date {
        min(day.addingTimeInterval(8 * 3_600 + 12 * 60), Date())
    }

    /// 유효한 12-trial 세션 결과 — 결과 화면 확인용. 판정·요약·타당도는 **실제 코어**가 낸다.
    ///
    /// `-demoLapses N`으로 랩스 수(0~12)를, `-demoInvalid`로 무효 세션을 만든다 — 대사 밴드별 화면 확인용.
    @MainActor static let sampleResult = makeSampleResult()

    private static func makeSampleResult() -> PVTSessionResult {
        let args = CommandLine.arguments
        let lapses = value(of: "-demoLapses").flatMap(Int.init).map { min(max($0, 0), 12) } ?? 1
        let responses = args.contains("-demoInvalid") ? 3 - min(lapses, 3) : 12 - lapses
        let ordered = (0..<responses).map { TrialOutcome.valid(reactionTimeMs: 255 + Double($0) * 9) }
            + (0..<lapses).map { TrialOutcome.lapse(reactionTimeMs: 540 + Double($0) * 30) }
        let outcomes = ordered.indices.map { ordered[($0 * 5) % ordered.count] }
        return result(outcomes: outcomes, startedAt: Date())
    }
}
#endif
