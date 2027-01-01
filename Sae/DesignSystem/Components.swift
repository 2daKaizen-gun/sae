import SwiftUI

/// 카드 — 화면의 정보 묶음 단위. 표면 색·여백·모서리를 토큰으로만 정한다.
struct SaeCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.s) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SaeTheme.Spacing.l)
        .background(SaeTheme.Palette.surface, in: RoundedRectangle(cornerRadius: SaeTheme.Radius.card))
    }
}

/// 고리 — 앱 아이콘과 같은 모양. 첫 실행 안내에서 쓴다. 남색 면(`SaeTheme.Night`) 위에 놓는다.
///
/// 지름은 `@ScaledMetric`이라 글자 크기를 키우면 고리도 커진다. 화면을 넘지 않도록 320pt에서 멈춘다.
struct BrandRing<Content: View>: View {
    private let lineWidth: CGFloat
    private let content: Content
    @ScaledMetric(relativeTo: .largeTitle) private var diameter: CGFloat = 132

    init(diameter: CGFloat, lineWidth: CGFloat, @ViewBuilder content: () -> Content) {
        self.lineWidth = lineWidth
        self.content = content()
        _diameter = ScaledMetric(wrappedValue: diameter, relativeTo: .largeTitle)
    }

    var body: some View {
        content
            .frame(width: min(diameter, 320), height: min(diameter, 320))
            .background {
                Circle().stroke(SaeTheme.Night.track, lineWidth: lineWidth).padding(lineWidth / 2)
            }
            .accessibilityHidden(true)
    }
}

/// 남색 면 위의 주 버튼 — 시안 채움, 남색 글자(9.94:1). 화면마다 하나만 쓴다.
struct NightPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(SaeTheme.Palette.onStimulus)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, SaeTheme.Spacing.l)
            .background(SaeTheme.Palette.stimulus, in: RoundedRectangle(cornerRadius: SaeTheme.Radius.button))
            .opacity(!isEnabled ? 0.45 : configuration.isPressed ? 0.8 : 1)
            .contentShape(RoundedRectangle(cornerRadius: SaeTheme.Radius.button))
    }
}

/// 앱 이름 「冴え」 로고 — 명조. 남색 면 위에 쓴다.
struct SaeLogo: View {
    var body: some View {
        Text(verbatim: "冴え")
            .font(SaeTheme.Typography.logo)
            .tracking(2)
            .foregroundStyle(SaeTheme.Night.text)
            .accessibilityLabel(Text("app.title"))
            .accessibilityAddTraits(.isHeader)
    }
}

/// 지표 한 줄 — 이름과 값. 값은 고정폭 숫자라 줄끼리 자릿수가 맞는다.
///
/// 접근성 글자 크기(AX1~AX5)에서는 이름 위, 값 아래로 **세로로** 놓는다. 가로로 두면 이름이 단어 중간에서
/// 끊긴다("reac-tion time", #24). 보통 크기에서는 그대로 한 줄이다.
struct MetricRow: View {
    let title: LocalizedStringKey
    let value: String

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let stacked = typeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: SaeTheme.Spacing.xs))
            : AnyLayout(HStackLayout())
        layout {
            Text(title)
            if !stacked { Spacer() }
            Text(value)
                .foregroundStyle(SaeTheme.Palette.secondaryText)
        }
        .font(SaeTheme.Typography.metric)
    }
}

/// 참고 블록 — 점수에 들어가지 않는 정보(HRV 등)를 담는다.
///
/// 점수 카드와 **시각적으로 다르게**(테두리만, 채움 없음) 그려 "이건 점수가 아니다"를 모양으로도
/// 말한다. 제목에 참고용이라는 사실이 먼저 온다(제2조).
struct ReferenceBlock<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
            Text(title)
                .font(SaeTheme.Typography.cardTitle)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SaeTheme.Spacing.l)
        .overlay(
            RoundedRectangle(cornerRadius: SaeTheme.Radius.card)
                .strokeBorder(SaeTheme.Palette.hairline, lineWidth: 1)
        )
    }
}

/// 안내 문구 — 한계·결측·실패를 말하는 작은 글씨. 문제일 때만 경고색을 쓴다.
struct NoticeText: View {
    let text: Text
    var isProblem = false

    var body: some View {
        text
            .font(SaeTheme.Typography.notice)
            .foregroundStyle(isProblem ? SaeTheme.Palette.problem : SaeTheme.Palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: SaeTheme.Spacing.l) {
            SaeCard {
                MetricRow(title: "result.lapses", value: "1")
                NoticeText(text: Text("score.missing_signals"))
            }
            ReferenceBlock(title: "hrv.title") {
                NoticeText(text: Text("hrv.none"))
            }
        }
        .padding()
    }
    .background(SaeTheme.Palette.background)
}
