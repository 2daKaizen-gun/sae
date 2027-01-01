import Charts
import SaeSky
import SaeTiming
import SwiftData
import SwiftUI

/// 별자리 하나 — 그림과, 다 채웠으면 결론(ROADMAP §3-6의 4).
///
/// **결론이 무엇이든 같은 구성, 같은 색, 같은 사에짱의 말이다**(§3-1). "달랐다"에만 보상이 있으면 효과를 찾고 싶은
/// 마음이 측정과 해석을 비튼다. 그만둔 별자리에는 결론이 없다 — 반쯤 모인 데이터로 판단하지 않는다.
struct ConstellationView: View {
    /// 볼 실험. 없으면 기준 별자리(작은곰자리)다.
    let experimentID: UUID?

    @Query(sort: \PVTSession.startedAt) private var sessions: [PVTSession]
    @Query private var experiments: [Experiment]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var selectedStar: PVTSession?
    @State private var isConfirmingDelete = false
    @State private var didFail = false

    private var experiment: Experiment? { experiments.first { $0.id == experimentID } }

    var body: some View {
        ScrollView {
            // 지우는 순간에는 실험이 이미 없다. 그때 기준 별자리로 바뀌어 보이지 않게 비워 둔다.
            if experimentID == nil || experiment != nil {
                let sky = NightSky(sessions: sessions, experiment: experiment).constellationOnly
                VStack(alignment: .leading, spacing: SaeTheme.Spacing.xl) {
                    header(sky)
                    NightSkyView(sky: sky, shapes: sky.shapes(from: sessions), selected: selectedStar?.id) { id in
                        selectedStar = sessions.first { $0.id == id }
                    }
                    .background { SpaceBackground() }
                    .clipShape(RoundedRectangle(cornerRadius: SaeTheme.Radius.card))

                    if let experiment {
                        if sky.isFull {
                            conclusion(of: experiment)
                            VoiceBubble(text: String(localized: "voice.finished.0"))
                        } else if experiment.stoppedAt != nil {
                            NoticeText(text: Text("home.experiment_stopped"))
                        }
                        if sky.isFull || experiment.stoppedAt != nil { deleteButton }
                    } else if sky.isFull {
                        baselineCard(sky)
                    }
                }
                .padding(SaeTheme.Spacing.l)
                .sheet(item: $selectedStar) { session in
                    StarCard(session: session, placeName: sky.star(for: session.id).map(sky.placeName) ?? "")
                }
            }
        }
        .background(SaeTheme.Palette.background)
        .navigationTitle("constellation_view.title")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(_ sky: NightSky) -> some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
            Text(sky.constellationName)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            Group {
                if let experiment { Text(verbatim: experiment.changeText) } else { Text("home.baseline_tag") }
                if let first = sky.stars.first?.startedAt, let last = sky.stars.last?.startedAt {
                    Text(verbatim: "\(first.shown(date: .abbreviated, time: .omitted)) – \(last.shown(date: .abbreviated, time: .omitted))")
                }
                Text(String(
                    format: String(localized: "home.star_count"), sky.filledCount, sky.constellation.shape.stars.count
                ))
            }
            .font(SaeTheme.Typography.metric)
            .foregroundStyle(SaeTheme.Palette.secondaryText)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// 작은곰자리의 결론은 "평소의 나"다 — 평소 값과 평소 흔들림.
    @ViewBuilder
    private func baselineCard(_ sky: NightSky) -> some View {
        let ids = Set(sky.stars.filter { if case .constellation = $0.place { true } else { false } }.map(\.id))
        let samples = sessions.filter { ids.contains($0.id) }.map(\.starSample)
        if case .ready(let baseline) = Baseline.choose(from: samples, before: .distantFuture) {
            SaeCard {
                MetricRow(title: "conclusion.baseline_median", value: ConclusionText.milliseconds(baseline.medianRTms))
                MetricRow(title: "conclusion.spread", value: "±" + ConclusionText.milliseconds(baseline.spreadMs))
                NoticeText(text: Text("conclusion.baseline_note"))
            }
        }
    }

    // MARK: 결론

    @ViewBuilder
    private func conclusion(of experiment: Experiment) -> some View {
        let verdict = ExperimentVerdict.conclude(
            experiment: experiment.id, startedAt: experiment.startedAt, measurements: sessions.map(\.starSample)
        )
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.m) {
            SaeCard {
                Text(ConclusionText.headline(for: verdict))
                    .font(SaeTheme.Typography.cardTitle)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                NoticeText(text: Text("conclusion.not_a_cause"))
            }
            if let comparison = verdict.comparison {
                SaeCard {
                    Text("conclusion.chart_title")
                        .font(SaeTheme.Typography.sectionTitle)
                        .foregroundStyle(SaeTheme.Palette.secondaryText)
                    ComparisonChart(comparison: comparison)
                    Divider()
                    ForEach(ConclusionText.rows(for: comparison)) { MetricRow(title: $0.title, value: $0.value) }
                    NoticeText(text: Text(ConclusionText.source(of: comparison.baseline)))
                    if comparison.baseline.isStale { NoticeText(text: Text("conclusion.stale")) }
                }
                NoticeText(text: Text("conclusion.rule"))
            }
        }
    }

    // MARK: 지우기

    private var deleteButton: some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.s) {
            Button(role: .destructive) { isConfirmingDelete = true } label: {
                Text("constellation_view.delete")
                    .foregroundStyle(SaeTheme.Palette.problem)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .font(.subheadline)
            .confirmationDialog(
                Text("constellation_view.delete_title"), isPresented: $isConfirmingDelete, titleVisibility: .visible
            ) {
                Button(role: .destructive, action: delete) { Text("data.confirm_delete") }
                Button(role: .cancel) {} label: { Text("data.confirm_cancel") }
            } message: {
                Text("constellation_view.delete_message")
            }
            if didFail { NoticeText(text: Text("data.delete_failed"), isProblem: true) }
        }
    }

    private func delete() {
        guard let experiment else { return }
        do {
            try ExperimentStore.delete(experiment, in: modelContext)
            dismiss()
        } catch {
            didFail = true
        }
    }
}

/// 결론의 글 — 판정 코어의 숫자를 그대로 옮긴다. 화면과 떼어 두어 앱 테스트가 숫자를 확인한다.
enum ConclusionText {
    struct Row: Identifiable {
        let id: String
        let title: LocalizedStringKey
        let value: String
    }

    /// 사실만 — 좋고 나쁨도, 원인도 말하지 않는다(제2조).
    static func headline(for verdict: ExperimentVerdict) -> String {
        switch verdict {
        case .differed(_, .faster): String(localized: "conclusion.faster")
        case .differed(_, .slower): String(localized: "conclusion.slower")
        case .withinUsualSpread: String(localized: "conclusion.within")
        case .notEnoughYet: String(localized: "conclusion.not_enough")
        }
    }

    static func rows(for comparison: ExperimentComparison) -> [Row] {
        let baseline = comparison.baseline
        let sign = comparison.differenceMs > 0 ? "+" : comparison.differenceMs < 0 ? "−" : ""
        let lapses = [baseline.meanLapses, comparison.experimentMeanLapses].map {
            $0.formatted(.number.precision(.fractionLength(1)).locale(AppLocale.shown))
        }
        return [
            Row(id: "baseline", title: "conclusion.baseline_median", value: milliseconds(baseline.medianRTms)),
            Row(id: "spread", title: "conclusion.spread", value: "±" + milliseconds(baseline.spreadMs)),
            Row(id: "experiment", title: "conclusion.experiment_median", value: milliseconds(comparison.experimentMedianRTms)),
            Row(id: "difference", title: "conclusion.difference", value: sign + milliseconds(abs(comparison.differenceMs))),
            Row(id: "lapses", title: "conclusion.lapses", value: lapses.joined(separator: " → ")),
        ]
    }

    static func source(of baseline: Baseline) -> String {
        let key: String.LocalizationValue = switch baseline.source {
        case .recentUsualStars: "conclusion.source_recent"
        case .baselineConstellation: "conclusion.source_first"
        }
        return String(format: String(localized: key), baseline.stars.count)
    }

    /// 소수 한 자리 — 차이와 흔들림 폭이 비슷할 때 반올림으로 같아 보이지 않게.
    static func milliseconds(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(1)).locale(AppLocale.shown))) ms"
    }
}

/// 두 기간의 값 — 별마다의 중앙값을 점으로, 평소 흔들림 폭을 띠로. 색은 어느 기간인지만 말한다.
struct ComparisonChart: View {
    let comparison: ExperimentComparison
    @ScaledMetric(relativeTo: .caption) private var rowHeight: CGFloat = 60

    private var rows: [(name: String, stars: [StarSample], median: Double, color: Color)] {
        [
            (String(localized: "conclusion.usual"), comparison.baseline.stars, comparison.baseline.medianRTms,
             SaeTheme.Palette.secondaryText),
            (String(localized: "conclusion.experiment"), comparison.experimentStars, comparison.experimentMedianRTms,
             SaeTheme.Palette.brand),
        ]
    }

    private var band: ClosedRange<Double> {
        let baseline = comparison.baseline
        return (baseline.medianRTms - baseline.spreadMs)...(baseline.medianRTms + baseline.spreadMs)
    }

    /// 모든 값과 띠가 들어오는 범위, 10 ms 단위로 넉넉히.
    private var domain: ClosedRange<Double> {
        let values = rows.flatMap { $0.stars.compactMap(\.medianRTms) } + [band.lowerBound, band.upperBound]
        let low = ((values.min() ?? 0) / 10).rounded(.down) * 10 - 10
        let high = ((values.max() ?? 0) / 10).rounded(.up) * 10 + 10
        return low...high
    }

    var body: some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
            let height = min(rowHeight, 110)
            HStack(alignment: .top, spacing: SaeTheme.Spacing.s) {
                // 이름은 그래프의 축에 맡기지 않는다 — 긴 이름(Experiment)이 그림 안으로 들어가 점과 겹쳤다.
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(rows, id: \.name) { Text($0.name).frame(height: height) }
                }
                .font(SaeTheme.Typography.notice)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                Chart {
                    RectangleMark(
                        xStart: .value("low", band.lowerBound), xEnd: .value("high", band.upperBound)
                    )
                    .foregroundStyle(SaeTheme.Palette.secondaryText.opacity(0.22))
                    ForEach(rows, id: \.name) { row in
                        ForEach(row.stars, id: \.startedAt) { star in
                            PointMark(x: .value("ms", star.medianRTms ?? 0), y: .value("period", row.name))
                                .foregroundStyle(row.color.opacity(0.55))
                                .symbolSize(36)
                        }
                        PointMark(x: .value("ms", row.median), y: .value("period", row.name))
                            .foregroundStyle(row.color)
                            .symbol { RoundedRectangle(cornerRadius: 1.5).fill(row.color).frame(width: 3, height: 30) }
                    }
                }
                .chartXScale(domain: domain)
                .chartYScale(domain: rows.map(\.name))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                        AxisGridLine()
                        AxisValueLabel(anchor: .top).foregroundStyle(SaeTheme.Palette.secondaryText) // 숫자를 눈금선 가운데에
                    }
                }
                .chartYAxis(.hidden)
                .chartPlotStyle { $0.frame(height: height * 2) }
            }
            // 그림의 내용은 바로 아래 줄들이 숫자로 모두 말한다.
            .accessibilityHidden(true)
            NoticeText(text: Text("conclusion.chart_note"))
        }
    }
}
