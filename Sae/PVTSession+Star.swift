import Foundation
import SaeSky
import SaeTiming

/// 저장된 측정을 별로 — 원자료(`trials`)에서 다시 계산한다. 별도 점수도 따로 저장하지 않는다(ROADMAP §3-5).
extension PVTSession {
    /// trial 판정을 저장된 값에서 되살린다. 반응시간은 저장할 때 이미 보정이 적용된 값이다.
    var outcomes: [TrialOutcome] {
        trials.sorted { $0.index < $1.index }.map { trial in
            if trial.isFalseStart { return .falseStart }
            guard let reactionTime = trial.reactionTimeMs else { return .noResponse }
            return trial.isLapse ? .lapse(reactionTimeMs: reactionTime) : .valid(reactionTimeMs: reactionTime)
        }
    }

    /// 밤하늘과 실험 판정이 읽는 값.
    var starSample: StarSample {
        StarSample(
            startedAt: startedAt, medianRTms: medianRTms, lapseCount: lapseCount, isValid: isValid,
            experimentID: experimentID
        )
    }

    /// 결과 화면이 받는 모양으로. 시각은 측정 시작을 0으로 본 값이며 **표시에도 계산에도 쓰지 않는다** —
    /// 반응시간은 저장된 판정에 이미 들어 있다(timing-engine §2).
    var result: PVTSessionResult {
        let outcomes = outcomes
        let summary = PVTSessionSummary.make(from: outcomes)
        let records = zip(trials.sorted { $0.index < $1.index }, outcomes).map { trial, outcome in
            TrialRecord(
                index: trial.index,
                interStimulusMs: trial.interStimulusMs,
                onsetTime: trial.stimulusAt?.timeIntervalSince(startedAt),
                responseTime: trial.respondedAt?.timeIntervalSince(startedAt),
                outcome: outcome
            )
        }
        return PVTSessionResult(
            startedAt: startedAt,
            startTime: 0,
            endTime: Double(durationMs) / 1_000,
            displayRefreshHz: displayRefreshHz,
            calibrationOffsetMs: calibrationOffsetMs,
            trials: records,
            summary: summary,
            validity: isValid ? .valid : SessionValidator.evaluate(summary)
        )
    }

    var starShape: StarShape? { StarShape(outcomes: outcomes) }

    /// 이 측정의 冴え度. 무효면 `nil`.
    ///
    /// `DailyScore`는 하루에 하나라 같은 날 여러 번 재면 마지막 것만 남는다. 별은 측정마다 하나이므로 원자료에서
    /// 같은 채점기로 다시 계산한다.
    var saeScore: SaeScore? {
        guard isValid else { return nil }
        return SaeScorer.score(from: PVTSessionSummary.make(from: outcomes), validity: .valid)
    }
}

extension StarShape {
    /// 순서대로의 trial 판정으로 별을 만든다. false start는 자극이 없었으므로 빛줄기가 되지 않는다.
    init?(outcomes: [TrialOutcome]) {
        self.init(reactionTimesMs: outcomes.filter { $0 != .falseStart }.map(\.reactionTimeMs))
    }
}

extension NightSky {
    /// 지금의 하늘 — 가장 최근 실험의 별자리. 실험이 없으면 기준 별자리다.
    init(sessions: [PVTSession], experiments: [Experiment]) {
        self.init(sessions: sessions, experiment: experiments.max { $0.startedAt < $1.startedAt })
    }

    /// 한 별자리의 하늘. `experiment`가 없으면 기준 별자리다.
    init(sessions: [PVTSession], experiment: Experiment?) {
        self.init(
            measurements: sessions.map { ($0.id, $0.starSample) },
            experiment: experiment.flatMap { experiment in
                experiment.constellation.map {
                    DrawnExperiment(id: experiment.id, startedAt: experiment.startedAt, constellation: $0)
                }
            }
        )
    }

    /// 보이는 별들의 모양 — 원자료에서 다시 그린다.
    func shapes(from sessions: [PVTSession]) -> [UUID: StarShape] {
        let visible = Set(visibleStars.map(\.id))
        return sessions.reduce(into: [:]) { shapes, session in
            if visible.contains(session.id) { shapes[session.id] = session.starShape }
        }
    }
}
