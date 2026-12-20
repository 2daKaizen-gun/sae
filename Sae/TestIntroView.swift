import SwiftUI
import SaeTiming

/// 테스트 안내 — 무엇을 하는지, 얼마나 걸리는지, 무엇이 세션을 무효로 만드는지를 **시작 전에** 말한다.
///
/// 안내에 적는 숫자는 코드의 값과 같아야 한다. trial 수는 `PVTSessionRunner.defaultTrialCount`에서,
/// 무효 기준은 `SessionValidator`에서 그대로 가져온다 — 문구에 숫자를 박아 두면 설정이 바뀔 때 안내만
/// 거짓이 된다(제2조).
/// 시간은 trial 수와 ISI로 정해지는 대략값이라 "약"을 붙인다.
struct TestIntroView: View {
    /// "시작" — 테스트 화면으로 가는 동작은 내비게이션을 가진 쪽이 정한다.
    var onStart: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SaeTheme.Spacing.l) {
                // 단계마다 테스트 화면에서 실제로 보게 될 모양을 그림으로 둔다.
                SaeCard {
                    step(.lit, text: Text("intro.step_tap"))
                    Divider()
                    step(.idle, text: Text("intro.step_wait"))
                    Divider()
                    step(.rounds, text: Text(String(
                        format: String(localized: "intro.step_length"), PVTSessionRunner.defaultTrialCount
                    )))
                    Divider()
                    step(.phone, text: Text("intro.step_conditions"))
                }

                // 무효 조건은 단계와 같은 크기로 — 작은 글씨에 묻히지 않게.
                Text(String(
                    format: String(localized: "intro.note_invalid"),
                    SessionValidator.defaultMaxFalseStarts, SessionValidator.defaultMinValidTrials
                ))
                .font(.subheadline)
                .foregroundStyle(SaeTheme.Palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

                Button(action: onStart) {
                    Text("intro.start")
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(SaeTheme.Palette.onBrand)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(SaeTheme.Spacing.l)
        }
        .background(SaeTheme.Palette.background)
        .navigationTitle("test.title")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func step(_ glyph: IntroGlyph.Kind, text: Text) -> some View {
        HStack(alignment: .center, spacing: SaeTheme.Spacing.m) {
            IntroGlyph(kind: glyph)
            text
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, SaeTheme.Spacing.xs)
    }
}

/// 안내 단계의 작은 그림 — 남색 칸 안에 테스트 화면의 모양을 줄여 그린다. 장식이라 VoiceOver는 건너뛴다.
struct IntroGlyph: View {
    enum Kind { case lit, idle, rounds, phone }
    let kind: Kind

    @ScaledMetric(relativeTo: .body) private var side: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(SaeTheme.Night.ground)
            .frame(width: side, height: side)
            .overlay {
                switch kind {
                case .lit:
                    Circle().fill(SaeTheme.Palette.stimulus).padding(side * 0.22)
                case .idle:
                    Circle().strokeBorder(SaeTheme.Night.idleStroke, lineWidth: 2).padding(side * 0.22)
                case .rounds:
                    ZStack {
                        ForEach(0..<12, id: \.self) { index in
                            let angle = Angle.degrees(Double(index) * 30 - 90)
                            Circle()
                                .fill(SaeTheme.Night.text)
                                .frame(width: side * 0.08, height: side * 0.08)
                                .offset(x: side * 0.3 * cos(angle.radians), y: side * 0.3 * sin(angle.radians))
                        }
                    }
                case .phone:
                    Image(systemName: "iphone")
                        .font(.system(size: side * 0.45))
                        .foregroundStyle(SaeTheme.Night.text)
                }
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    NavigationStack { TestIntroView(onStart: {}) }
}
