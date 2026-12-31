import SaeSky
import SaeTiming
import SwiftUI

/// 별을 눌렀을 때의 카드 — 그날의 점수와 근거, 사에짱 한 마디. 홈에서 점수가 나오는 곳은 여기뿐이다(ROADMAP §3-3).
///
/// 숫자는 저장된 원자료에서 다시 계산한다(`PVTSession.saeScore`). "근거 보기"는 측정 직후와 같은 결과 화면을 연다.
struct StarCard: View {
    let session: PVTSession
    /// 별의 자리 — "작은곰자리 4번째 별".
    let placeName: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .title2) private var starSide: CGFloat = 84
    @State private var isShowingEvidence = false
    @State private var detent = PresentationDetent.medium

    private var result: PVTSessionResult { session.result }
    /// 오늘의 측정이 아니면 사에짱은 지난 측정의 말로 말한다.
    private var isPast: Bool { !Calendar.current.isDateInToday(session.startedAt) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: SaeTheme.Spacing.xl) {
                    header
                    summary
                    VoiceCard(result: result, isPast: isPast)
                    Button {
                        detent = .large
                        isShowingEvidence = true
                    } label: {
                        HStack(spacing: SaeTheme.Spacing.xs) {
                            Text("star.evidence").multilineTextAlignment(.leading)
                            Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(SaeTheme.Spacing.l)
            }
            .background(SaeTheme.Palette.background)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $isShowingEvidence) {
                ResultView(result: result, isReview: true)
            }
        }
        .presentationDetents([.medium, .large], selection: $detent)
        // 큰 글자에서는 반쪽 시트에 거의 들어가지 않는다. 카드를 연 채로 글자를 키워도 따라 커진다.
        .onChange(of: typeSize, initial: true) { _, size in
            if size.isAccessibilitySize { detent = .large }
        }
    }

    /// 날짜와 닫기. 내비게이션 바 대신 카드 안에 둔다 — 바의 버튼은 반투명이라 뒤의 하늘에 따라 대비가 달라지고,
    /// 글자 크기도 따라 커지지 않는다.
    private var header: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: SaeTheme.Spacing.xs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        return layout {
            Text(session.startedAt.shown(date: .abbreviated, time: .shortened))
                .font(SaeTheme.Typography.cardTitle)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if !typeSize.isAccessibilitySize { Spacer() }
            Button { dismiss() } label: {
                Text("result.done")
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
        }
    }

    private var summary: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: SaeTheme.Spacing.m))
            : AnyLayout(HStackLayout(spacing: SaeTheme.Spacing.l))
        return layout {
            if let shape = session.starShape {
                RayStarView(shape: shape)
                    .padding(SaeTheme.Spacing.xs)
                    .frame(width: starSide, height: starSide)
                    .background { SpaceBackground() }
                    .clipShape(RoundedRectangle(cornerRadius: SaeTheme.Radius.card))
            }
            VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
                Text(placeName)
                    .font(.footnote)
                    .foregroundStyle(SaeTheme.Palette.secondaryText)
                if let sae = session.saeScore {
                    Text(String(format: String(localized: "star.score"), sae.score))
                        .font(.title2.bold().monospacedDigit())
                    Text(String(
                        format: String(localized: "score.evidence"), sae.evidence.lapseCount, sae.evidence.medianRTms
                    ))
                    .font(SaeTheme.Typography.metric)
                    .foregroundStyle(SaeTheme.Palette.secondaryText)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
