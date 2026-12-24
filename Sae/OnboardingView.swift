import SwiftUI

/// 첫 실행 안내 — さえちゃん의 자기소개와, 이 앱이 **무엇이고 무엇이 아닌지**.
///
/// 세 가지를 시작 전에 말한다(character-voice §7 "첫 사용"):
/// 1. 무엇을 재는가 — 약 80초 반응시간 테스트로 오늘의 각성도를 숫자로.
/// 2. 무엇이 아닌가 — 의학적 진단이 아니고, 수면 시간을 알려 주지 않는다(제2조 4항).
/// 3. 데이터는 어디에 — 이 기기 안에만. 서버·광고·추적 없음(제3조).
///
/// 넘기는 페이지 대신 한 화면에 둔다 — 세 문단이면 충분하고, 건너뛴 페이지에 중요한 말이
/// 묻히지 않는다(제7조).
struct OnboardingView: View {
    var onFinish: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                greeting
                VStack(alignment: .leading, spacing: SaeTheme.Spacing.xl) {
                    item(symbol: "timer", title: "onboarding.what_title", body: "onboarding.what_body")
                    item(symbol: "cross.case", title: "onboarding.not_title", body: "onboarding.not_body")
                    item(symbol: "lock.iphone", title: "onboarding.privacy_title", body: "onboarding.privacy_body")
                }
                .padding(SaeTheme.Spacing.xl)
            }
        }
        // 시작 버튼은 스크롤 끝이 아니라 화면 아래에 고정한다. 스크롤 끝에 두면 첫 화면에서 버튼이 홈 인디케이터에
        // 반쯤 걸려 보였고, 접근성 점검이 가려진 글자의 대비를 실패로 잡았다.
        .safeAreaInset(edge: .bottom) {
            Button(action: onFinish) {
                Text("onboarding.start")
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(SaeTheme.Palette.onBrand)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, SaeTheme.Spacing.xl)
            .padding(.vertical, SaeTheme.Spacing.m)
            .background(SaeTheme.Palette.background)
        }
        .background(SaeTheme.Palette.background)
    }

    /// 남색 면 — 아이콘과 같은 원(고리 안의 점)과 さえちゃん의 인사.
    private var greeting: some View {
        VStack(spacing: SaeTheme.Spacing.l) {
            ScoreRing(progress: nil, diameter: 132, lineWidth: 6) {
                Circle()
                    .fill(SaeTheme.Palette.stimulus)
                    .frame(width: 28, height: 28)
                    .accessibilityHidden(true)
            }
            VStack(spacing: SaeTheme.Spacing.xs) {
                Text("voice.name")
                    .font(SaeTheme.Typography.sectionTitle)
                    .foregroundStyle(SaeTheme.Night.secondaryText)
                Text("onboarding.hello")
                    .font(.title2.bold())
                    .foregroundStyle(SaeTheme.Night.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, SaeTheme.Spacing.xl)
        .padding(.top, SaeTheme.Spacing.xxl)
        .padding(.bottom, SaeTheme.Spacing.xl)
        .background { SaeTheme.Night.ground.padding(.top, -1000) }
    }

    /// 아이콘이 있는 한 항목 — 카드 세 개 대신 목록 한 줄.
    private func item(symbol: String, title: LocalizedStringKey, body: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: SaeTheme.Spacing.m) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(SaeTheme.Palette.brand)
                .frame(minWidth: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
                Text(title)
                    .font(SaeTheme.Typography.cardTitle)
                    .accessibilityAddTraits(.isHeader)
                Text(body)
                    .foregroundStyle(SaeTheme.Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
