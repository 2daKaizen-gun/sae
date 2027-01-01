import SaeSky
import SwiftData
import SwiftUI

/// 다음 별자리 고르기 — ① 바꿀 것 하나 ② 별자리 모양(ROADMAP §3-3).
///
/// **먼저 정하고 시작한다**(§3-2 X3): 시작을 누른 뒤의 측정만 이 실험의 별이 된다. 앱은 무엇도 미리 골라 두거나
/// 권하지 않는다 — 처방이 아니라 사용자가 궁금한 것을 재 보는 자리다(제2조).
struct NewConstellationView: View {
    /// 지금 고른 것. 직접 적기는 글이 비어 있으면 아직 고르지 않은 것과 같다.
    enum Choice: Hashable {
        case idea(ExperimentIdea)
        case own
    }

    @State var choice: Choice?
    @State var shapeKey: String?
    @State private var ownWords = ""
    @State private var didFail = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @FocusState private var isWriting: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: SaeTheme.Spacing.xl) {
                    changeSection
                    shapeSection
                    startSection
                }
                .padding(SaeTheme.Spacing.l)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(SaeTheme.Palette.background)
            .navigationTitle("new.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // 다른 시트와 같이 오른쪽에 둔다. 왼쪽에 두면 버튼의 그림자가 바로 아래 첫 제목에 드리운다.
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: { Text("new.cancel") }
                }
            }
        }
    }

    // MARK: ① 바꿀 것

    private var changeSection: some View {
        section("new.step_change", note: "new.change_note") {
            ForEach(ExperimentIdea.allCases, id: \.self) { idea in
                row(isSelected: choice == .idea(idea)) {
                    choice = .idea(idea)
                    isWriting = false
                } label: {
                    Text(idea.title)
                }
                Divider()
            }
            row(isSelected: choice == .own) {
                choice = .own
                isWriting = true
            } label: {
                Text("new.own")
            }
            if choice == .own {
                TextField("new.own", text: $ownWords, prompt: Text("new.own_prompt"), axis: .vertical)
                    .focused($isWriting)
                    .padding(SaeTheme.Spacing.m)
                    .frame(minHeight: 44)
                    .background(SaeTheme.Palette.background, in: RoundedRectangle(cornerRadius: SaeTheme.Radius.button))
                    .overlay(
                        RoundedRectangle(cornerRadius: SaeTheme.Radius.button)
                            .strokeBorder(SaeTheme.Palette.secondaryText, lineWidth: 1)
                    )
                    .onChange(of: ownWords) { _, words in
                        // 홈 카드 한두 줄에 들어갈 길이. 줄바꿈은 입력을 마친 것으로 본다.
                        if words.contains(where: \.isNewline) { isWriting = false }
                        ownWords = String(words.filter { !$0.isNewline }.prefix(Self.ownWordsLimit))
                    }
            }
        }
    }

    static let ownWordsLimit = 40

    private var change: ExperimentChange? {
        switch choice {
        case .idea(let idea): return .idea(idea)
        case .own:
            let words = ownWords.trimmingCharacters(in: .whitespacesAndNewlines)
            return words.isEmpty ? nil : .own(words)
        case nil: return nil
        }
    }

    // MARK: ② 모양

    private var shapeSection: some View {
        section("new.step_shape", note: "new.shape_note") {
            ForEach(ConstellationCatalog.offered, id: \.key) { entry in
                if entry.key != ConstellationCatalog.offered.first?.key { Divider() }
                row(isSelected: shapeKey == entry.key) {
                    shapeKey = entry.key
                    isWriting = false
                } label: {
                    HStack(spacing: SaeTheme.Spacing.l) {
                        ConstellationFigure(shape: entry.shape)
                            .frame(width: 76, height: 76)
                        VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
                            Text(entry.name)
                            Text(String(format: String(localized: "new.star_count"), entry.shape.stars.count))
                                .font(SaeTheme.Typography.metric)
                                .foregroundStyle(SaeTheme.Palette.secondaryText)
                        }
                    }
                }
            }
        }
    }

    // MARK: 시작

    private var startSection: some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.m) {
            NoticeText(text: Text("new.start_note"))
            if didFail { NoticeText(text: Text("new.failed"), isProblem: true) }
            Button(action: start) { Text("new.start") }
                .buttonStyle(NightPrimaryButtonStyle())
                .disabled(change == nil || shapeKey == nil)
        }
    }

    private func start() {
        guard let change, let shapeKey else { return }
        do {
            try ExperimentStore.start(change, shapeKey: shapeKey, in: modelContext)
            dismiss()
        } catch {
            didFail = true
        }
    }

    // MARK: 조각

    private func section(
        _ title: LocalizedStringKey, note: LocalizedStringKey, @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.s) {
            Text(title)
                .font(SaeTheme.Typography.cardTitle)
                .accessibilityAddTraits(.isHeader)
            NoticeText(text: Text(note))
            SaeCard(content: content)
        }
    }

    /// 체크 표시가 있는 줄 — 설정의 화면 모드와 같은 모양.
    private func row(
        isSelected: Bool, action: @escaping () -> Void, @ViewBuilder label: () -> some View
    ) -> some View {
        Button(action: action) {
            HStack {
                label()
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.leading)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(SaeTheme.Palette.brand)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 별자리의 생김새만 — 고를 때 보는 작은 그림. 아직 잰 별이 없으므로 빛줄기 별이 아니라 점으로 그린다.
struct ConstellationFigure: View {
    let shape: ConstellationShape

    var body: some View {
        Canvas { context, size in
            let unit = min(size.width, size.height) / 100
            let places = shape.stars.map { CGPoint(x: $0.x * unit, y: $0.y * unit) }
            var lines = Path()
            for line in shape.lines {
                lines.move(to: places[line.from])
                lines.addLine(to: places[line.to])
            }
            context.stroke(lines, with: .color(SaeTheme.Night.constellationLine), lineWidth: 1)
            for place in places {
                context.fill(RayStar.circle(place, unit * 3.4), with: .color(SaeTheme.Night.text))
            }
        }
        .background(SaeTheme.Night.skyTop)
        .clipShape(RoundedRectangle(cornerRadius: SaeTheme.Radius.button))
        .accessibilityHidden(true)
    }
}

extension CatalogConstellation {
    /// 화면 언어로 된 이름 하나.
    var name: String { String(localized: String.LocalizationValue(nameKey)) }
}
