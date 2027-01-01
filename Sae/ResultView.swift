import SwiftUI
import SwiftData
import SaeSky
import SaeTiming

/// 세션 결과 화면 — 측정이 **끝난 뒤**에만 뜬다. 사용자 흐름에서는 테스트 화면(`TestView`)이 같은 자리에서
/// 이 화면으로 바뀌고, 타이밍 랩과 데모(DEBUG)에서는 시트로 뜬다.
///
/// 이 화면이 뜰 때 `CADisplayLink`는 이미 멈춰 있다(`PVTSessionRunner.finishSession`). 그래서 화면 전환
/// 애니메이션·레이아웃이 측정을 오염시킬 수 없다(제1조 1항).
///
/// 보여주는 순서가 곧 설명 순서다: 오늘의 별 → 점수 → さえちゃん 한마디 → 그 점수를 만든 원지표 → 빠진 신호 →
/// 점수 밖의 참고 지표(HRV·손떨림, 접힌 섹션).
/// 무효 세션은 별이 되지 않는다 — 별과 점수 자리에 **점수가 없다는 사실과 이유**를 둔다(제2조 — 가짜 숫자보다 빈칸).
struct ResultView: View {
    let result: PVTSessionResult
    /// "완료"를 누르면 할 일. 없으면 이 화면을 닫는다(시트로 뜬 경우).
    var onDone: (() -> Void)? = nil
    /// 지난 측정의 근거를 다시 보는 중인가(별 카드에서). 심박 변이도와 손떨림은 **지금** 값을 읽거나 재는 자리라,
    /// 지난 측정 옆에 두면 그날의 값처럼 보인다 — 숨긴다(제2조).
    var isReview = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \PVTSession.startedAt) private var sessions: [PVTSession]
    @Query private var experiments: [Experiment]
    /// 방금 다 채운 별자리를 시트로 보고 있는가.
    @State private var isShowingFinished = false

    /// 건강 앱 접근을 한 번 요청했는가. 요청 전에는 이유와 버튼만 보인다(제3조 3항).
    @AppStorage("hrv.accessRequested") private var hrvAccessRequested = false
    @State private var hrvOutcome: HealthKitHRV.Outcome?
    @State private var didHRVFail = false

    /// 참고 지표(HRV·손떨림) 섹션을 펼쳤는가. 점수 밖이라 접어 두고, 제목에 점수 밖이라는 사실을 먼저 쓴다(제2조).
    @State private var isReferenceExpanded = false

    var body: some View {
        let sae = SaeScorer.score(from: result.summary, validity: result.validity)
        ScrollView {
            VStack(alignment: .leading, spacing: SaeTheme.Spacing.xl) {
                if let sae {
                    starPanel
                    scoreCard(sae)
                } else {
                    invalidPanel
                }
                // さえちゃん이 먼저 말하고, 그 아래에 숫자 전부가 그대로 있다(제4조 — 톤과 숫자는 분리된 계층).
                VoiceCard(result: result, isPast: isReview && !Calendar.current.isDateInToday(result.startedAt))
                if let sae { evidenceSection(sae) }
                if !isReview { referenceSection }
            }
            .padding(SaeTheme.Spacing.l)
        }
        .background(SaeTheme.Palette.background)
        .navigationTitle("result.title")
        .navigationBarTitleDisplayMode(.inline)
        // 내비게이션 바는 시스템 그대로 둔다. 바를 남색으로 칠하면 라이트 모드에서 시트가 뜨는 동안 제목 대비가
        // 자동 점검에 걸렸다 — 남색 면은 바 아래의 카드로 둔다.
        .toolbar {
            if !isReview { // 지난 측정은 카드 안에서 열려, 뒤로 가기가 이미 있다
                ToolbarItem(placement: .confirmationAction) {
                    Button { if let onDone { onDone() } else { dismiss() } } label: { Text("result.done") }
                }
            }
        }
        // 이미 동의를 구한 사용자에게만 자동으로 읽는다. 측정은 이미 끝났다.
        .task { if hrvAccessRequested, !isReview { await readHRV() } }
    }

    // MARK: 별과 점수

    /// 오늘의 별 — 크게 하나, 그 아래 밤하늘에서 놓인 자리.
    ///
    /// 자리는 **저장된 측정에서** 찾는다. 저장에 실패했으면 찾을 수 없고, 별만 보이고 자리에 들어갔다고 말하지 않는다.
    private var starPanel: some View {
        VStack(spacing: SaeTheme.Spacing.m) {
            if let shape = StarShape(outcomes: result.trials.map(\.outcome)) {
                RayStarView(shape: shape).frame(width: 150, height: 150)
            }
            if let session = sessions.last(where: { $0.startedAt == result.startedAt }) {
                let sky = NightSky(sessions: sessions, experiments: experiments)
                if let star = sky.star(for: session.id) {
                    NightSkyCanvas(sky: sky, shapes: sky.shapes(from: sessions), selected: star.id)
                        .frame(maxWidth: 190)
                    Text(placedText(star, in: sky))
                        .font(.subheadline)
                        .foregroundStyle(SaeTheme.Night.text)
                        .fixedSize(horizontal: false, vertical: true)
                    if finishedJustNow(star, in: sky), !isReview { finishedButton(sky) }
                }
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(SaeTheme.Spacing.l)
        .background { SpaceBackground() }
        .clipShape(RoundedRectangle(cornerRadius: SaeTheme.Radius.card))
    }

    /// 이 측정이 별자리의 마지막 자리를 채웠는가.
    private func finishedJustNow(_ star: NightSky.Star, in sky: NightSky) -> Bool {
        star.place == .constellation(sky.constellation.shape.stars.count - 1)
    }

    /// 다 채운 별자리로 가는 버튼. 점수가 먼저고, 결론은 사용자가 열 때만 보인다.
    ///
    /// 밀어 넣는 화면이 아니라 시트로 연다 — 테스트 화면(`TestView`)은 다시 나타날 때 측정을 시작하므로, 이 화면을
    /// 덮었다가 돌아오면 안 된다.
    private func finishedButton(_ sky: NightSky) -> some View {
        Button { isShowingFinished = true } label: {
            Text(sky.experimentID == nil ? "home.open" : "home.open_finished")
        }
        .buttonStyle(NightPrimaryButtonStyle())
        .sheet(isPresented: $isShowingFinished) {
            NavigationStack {
                ConstellationView(experimentID: sky.experimentID)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button { isShowingFinished = false } label: { Text("result.done") }
                        }
                    }
            }
        }
    }

    private func placedText(_ star: NightSky.Star, in sky: NightSky) -> String {
        switch star.place {
        case .practice(let index):
            String(format: String(localized: "result.placed_practice"), index + 1, sky.practiceGoal)
        case .constellation(let index):
            String(
                format: String(localized: "result.placed_constellation"),
                sky.constellationName, index + 1, sky.constellation.shape.stars.count
            )
        case .scattered:
            String(localized: "result.placed_scattered")
        }
    }

    private func scoreCard(_ sae: SaeScore) -> some View {
        SaeCard {
            Text(String(format: String(localized: "star.score"), sae.score))
                .font(.title.bold().monospacedDigit())
            Text(String(
                format: String(localized: "score.evidence"), sae.evidence.lapseCount, sae.evidence.medianRTms
            ))
            .font(SaeTheme.Typography.metric)
            .foregroundStyle(SaeTheme.Palette.secondaryText)
        }
    }

    /// 무효 세션 — **점수가 없다는 사실과 이유**만(제2조 — 가짜 숫자보다 빈칸).
    private var invalidPanel: some View {
        VStack(spacing: SaeTheme.Spacing.m) {
            Text("score.unavailable")
                .font(.headline)
                .foregroundStyle(SaeTheme.Night.text)
            Text(result.validity.localizedDescription)
                .font(.subheadline)
                .foregroundStyle(SaeTheme.Night.problem)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(SaeTheme.Spacing.xl)
        .background(SaeTheme.Night.ground, in: RoundedRectangle(cornerRadius: SaeTheme.Radius.card))
    }

    /// 점수를 만든 원지표 — 숫자 전부를 그대로 공개한다(제2조 2항).
    private func evidenceSection(_ sae: SaeScore) -> some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.s) {
            Text("result.evidence_title")
                .font(SaeTheme.Typography.sectionTitle)
                .foregroundStyle(SaeTheme.Palette.secondaryText)
                .accessibilityAddTraits(.isHeader)
            SaeCard {
                MetricRow(title: "result.arousal", value: sae.arousal.score.formatted(.number.precision(.fractionLength(1))))
                Divider()
                MetricRow(title: "result.lapses", value: "\(sae.evidence.lapseCount)")
                MetricRow(title: "result.median", value: milliseconds(sae.evidence.medianRTms))
                MetricRow(title: "result.fastest", value: milliseconds(sae.evidence.fastest10PctMeanRTms))
                MetricRow(title: "result.false_starts", value: "\(sae.evidence.falseStartCount)")
            }
            // 결측 신호를 숨기지 않는다 — MVP 점수는 PVT 단독이다(제2조 3항).
            NoticeText(text: Text("score.missing_signals"))
        }
    }

    /// 점수 밖의 참고 지표 — HRV와 손떨림. 접혀 있고, 펼치면 지금까지와 같은 블록이 나온다.
    private var referenceSection: some View {
        DisclosureGroup(isExpanded: $isReferenceExpanded) {
            VStack(spacing: SaeTheme.Spacing.l) {
                hrvSection
                // 손떨림도 점수 밖 참고 지표 — 사용자가 시작하고, 측정이 끝난 뒤에만 기록한다(제1조).
                TremorBlock()
            }
            .padding(.top, SaeTheme.Spacing.m)
        } label: {
            Text("result.reference_title")
                .font(.subheadline)
                .foregroundStyle(Color.primary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(SaeTheme.Spacing.l)
        .background(SaeTheme.Palette.surface, in: RoundedRectangle(cornerRadius: SaeTheme.Radius.card))
        .overlay(
            RoundedRectangle(cornerRadius: SaeTheme.Radius.card).strokeBorder(SaeTheme.Palette.hairline, lineWidth: 1)
        )
    }

    private func milliseconds(_ value: Double) -> String {
        "\(value.formatted(.number.precision(.fractionLength(0)))) ms"
    }

    // MARK: HRV (참고 지표 — 점수 밖)

    private var hrvSection: some View {
        ReferenceBlock(title: "hrv.title") {
            // 실패를 먼저 본다 — 권한 요청 자체가 실패하면 `hrvAccessRequested`가 false로 남아, 아래 "요청 전" 분기가
            // 실패 문구를 가렸다(#31). 실패했으면 실패했다고 말한다(제2조).
            if didHRVFail {
                NoticeText(text: Text("hrv.failed"), isProblem: true)
            } else if !hrvAccessRequested {
                NoticeText(text: Text("hrv.explain"))
                Button {
                    Task {
                        do {
                            try await HealthKitHRV.requestReadAccess()
                            hrvAccessRequested = true
                            await readHRV()
                        } catch {
                            didHRVFail = true
                        }
                    }
                } label: {
                    Text("hrv.read_button")
                        .foregroundStyle(Color.primary) // 틴트 바탕 위 브랜드색 글자는 AA 미달(3.88:1, #24)
                }
                .buttonStyle(.bordered)
            } else if let hrvOutcome {
                switch hrvOutcome {
                case .unavailable:
                    NoticeText(text: Text("hrv.unavailable"))
                case .none:
                    NoticeText(text: Text("hrv.none"))
                case .reading(let sample):
                    Text(String(
                        format: String(localized: "hrv.value"),
                        sample.sdnnMs,
                        sample.measuredAt.shown(date: .abbreviated, time: .shortened)
                    ))
                    .font(SaeTheme.Typography.metric)
                }
            }
        }
    }

    private func readHRV() async {
        do {
            hrvOutcome = try await HealthKitHRV.refresh(in: modelContext)
            didHRVFail = false
        } catch {
            didHRVFail = true
        }
    }
}
