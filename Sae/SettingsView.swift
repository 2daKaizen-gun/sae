import SwiftUI

/// 화면 모드 — 다크가 기본이고, 라이트는 사용자가 고를 때만(ROADMAP §3-3). 시스템 설정은 따라가지 않는다.
enum Appearance: String, CaseIterable {
    case dark, light

    /// 고른 값이 저장되는 키.
    static let storageKey = "appearance"

    /// 앱의 모든 창에 적용한다. 같은 창에 뜨는 시트도 함께 바뀐다.
    ///
    /// `preferredColorScheme`을 쓰지 않는 이유: 라이트에서 상태바 글자까지 검정으로 고정해, 남색 바 위의 시각이
    /// 보이지 않았다. 창에 정하면 화면마다의 `toolbarColorScheme`이 그대로 듣는다.
    @MainActor
    func applyToWindows() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows {
                window.overrideUserInterfaceStyle = self == .dark ? .dark : .light
            }
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .dark: "settings.appearance_dark"
        case .light: "settings.appearance_light"
        }
    }
}

/// 설정 — 화면 모드와, 이 기기에 저장된 기록으로 가는 입구. 홈에서 시트로 뜬다.
///
/// 아직 만들지 않은 기능(알림·수면 데이터)의 자리는 보이지 않는다.
struct SettingsView: View {
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.dark
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: SaeTheme.Spacing.xl) {
                    VStack(alignment: .leading, spacing: SaeTheme.Spacing.s) {
                        Text("settings.appearance")
                            .font(SaeTheme.Typography.sectionTitle)
                            .foregroundStyle(SaeTheme.Palette.secondaryText)
                            .accessibilityAddTraits(.isHeader)
                        SaeCard {
                            ForEach(Appearance.allCases, id: \.self) { option in
                                if option != Appearance.allCases.first { Divider() }
                                row(option)
                            }
                        }
                        NoticeText(text: Text("settings.appearance_note"))
                    }

                    // 이 기기에 저장된 기록 보기·지우기(제3조).
                    SaeCard {
                        NavigationLink {
                            DataView()
                        } label: {
                            HStack {
                                Text("data.link").multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                    }
                }
                .padding(SaeTheme.Spacing.l)
            }
            .background(SaeTheme.Palette.background)
            .navigationTitle("settings.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Text("result.done") }
                }
            }
        }
    }

    /// 분할 컨트롤 대신 체크 표시가 있는 줄 — 글자 크기를 키우면 함께 커진다.
    private func row(_ option: Appearance) -> some View {
        Button {
            appearance = option
        } label: {
            HStack {
                Text(option.title)
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.leading)
                Spacer()
                if option == appearance {
                    Image(systemName: "checkmark")
                        .foregroundStyle(SaeTheme.Palette.brand)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(option == appearance ? .isSelected : [])
    }
}

#Preview {
    SettingsView()
}
