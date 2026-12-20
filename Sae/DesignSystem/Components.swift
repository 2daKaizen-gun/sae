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

/// 冴え度 카드 — 큰 숫자 하나와, **그 숫자를 만든 근거**를 같은 카드 안에 둔다(제2조 2항).
///
/// 숫자 색은 브랜드 색 하나다. 점수 구간별 색은 쓰지 않는다(`SaeTheme` 참고).
/// 근거·결측 안내는 호출부가 `details`로 넣는다 — 숫자만 떨어져 있는 카드는 만들지 않는다.
struct ScoreCard<Details: View>: View {
    let score: Int
    @ViewBuilder var details: Details

    var body: some View {
        SaeCard {
            // 라벨과 숫자를 VoiceOver에 한 요소로 묶는다("Sae score, 92"). 숫자에 긴 접근성 라벨을 따로 붙이면
            // 화면에 보이는 "92"보다 라벨이 길어 자동 점검이 잘린 텍스트로 본다(#24).
            VStack(alignment: .leading, spacing: SaeTheme.Spacing.s) {
                Text("score.label")
                    .font(SaeTheme.Typography.cardTitle)
                    .foregroundStyle(SaeTheme.Palette.secondaryText)
                Text(score, format: .number)
                    .font(SaeTheme.Typography.score)
                    .foregroundStyle(SaeTheme.Palette.brand)
            }
            .accessibilityElement(children: .combine)
            details
        }
    }
}

/// 점수 원 — 앱 전체의 공통 모양. 홈·결과의 점수, 테스트의 자극, 앱 아이콘이 같은 "원 안의 내용"이다.
///
/// 남색 면(`SaeTheme.Night`) 위에 놓는다. `progress`(0...1)만큼 달빛 색 호를 그리고, 없으면 빈 고리만 둔다
/// (오늘 아직 재지 않았을 때 — 어제 점수를 오늘처럼 보이지 않는다, 제2조). 호의 색은 점수와 상관없이 늘 같다.
///
/// 지름은 `@ScaledMetric`이라 글자 크기를 키우면 원도 커진다. 화면을 넘지 않도록 `maxDiameter`에서 멈춘다.
/// 내용이 원보다 커지면(가장 큰 글자 크기) 원이 내용에 맞춰 늘어난다 — 글자를 자르지 않는다.
struct ScoreRing<Content: View>: View {
    /// 채울 비율. `nil`이면 빈 고리.
    let progress: Double?
    var lineWidth: CGFloat = 10
    var maxDiameter: CGFloat = 320
    @ViewBuilder var content: Content

    @ScaledMetric(relativeTo: .largeTitle) private var diameter: CGFloat = 220

    init(progress: Double?, diameter: CGFloat = 220, lineWidth: CGFloat = 10, maxDiameter: CGFloat = 320,
         @ViewBuilder content: () -> Content) {
        self.progress = progress
        self.lineWidth = lineWidth
        self.maxDiameter = maxDiameter
        self.content = content()
        _diameter = ScaledMetric(wrappedValue: diameter, relativeTo: .largeTitle)
    }

    var body: some View {
        let side = min(diameter, maxDiameter)
        content
            .padding(lineWidth * 2)
            .frame(minWidth: side, minHeight: side)
            .background {
                ZStack {
                    Circle().stroke(SaeTheme.Night.track, lineWidth: lineWidth)
                    if let progress {
                        Circle()
                            .trim(from: 0, to: max(0, min(1, progress)))
                            .stroke(SaeTheme.Night.text, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                }
                .padding(lineWidth / 2)
                .accessibilityHidden(true)
            }
    }
}

/// 점수 원 안의 숫자와 라벨 — "사에 점수 / 72". VoiceOver에는 한 요소("Sae score, 72")로 읽힌다.
struct ScoreRingLabel: View {
    let score: Int
    var numberSize: CGFloat = 72

    @ScaledMetric(relativeTo: .largeTitle) private var scaledSize: CGFloat = 72

    init(score: Int, numberSize: CGFloat = 72) {
        self.score = score
        self.numberSize = numberSize
        _scaledSize = ScaledMetric(wrappedValue: numberSize, relativeTo: .largeTitle)
    }

    var body: some View {
        VStack(spacing: SaeTheme.Spacing.xs) {
            Text("score.label")
                .font(.footnote)
                .foregroundStyle(SaeTheme.Night.secondaryText)
            Text(score, format: .number)
                .font(.system(size: scaledSize, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(SaeTheme.Night.text)
        }
        .multilineTextAlignment(.center)
        .accessibilityElement(children: .combine)
    }
}

/// 남색 면 위의 주 버튼 — 시안 채움, 남색 글자(9.94:1). 화면마다 하나만 쓴다.
struct NightPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(SaeTheme.Palette.onStimulus)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, SaeTheme.Spacing.l)
            .background(SaeTheme.Palette.stimulus, in: RoundedRectangle(cornerRadius: SaeTheme.Radius.button))
            .opacity(configuration.isPressed ? 0.8 : 1)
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
                .strokeBorder(Color.secondary.opacity(0.3), lineWidth: 1)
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
            ScoreCard(score: 60) {
                MetricRow(title: "score.label", value: "60")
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

#Preview("Score ring") {
    VStack(spacing: SaeTheme.Spacing.xl) {
        ScoreRing(progress: 0.72) { ScoreRingLabel(score: 72) }
        ScoreRing(progress: nil, diameter: 160) {
            Text("home.not_measured").foregroundStyle(SaeTheme.Night.text)
        }
        Button("home.measure") {}.buttonStyle(NightPrimaryButtonStyle())
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(SaeTheme.Night.ground)
}
