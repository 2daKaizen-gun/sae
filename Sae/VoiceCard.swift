import SwiftUI
import SwiftData
import SaeTiming
import SaeVoice

/// さえちゃん 한마디 — 결과 위에 얹는 **전달 계층**(제4조).
///
/// 어떤 문장을 쓸지는 `SaeVoice`가 정하고(테스트로 증명됨), 여기서는 그 문장을 String Catalog에서
/// 꺼내 **엔진의 숫자를 그대로** 끼워 넣기만 한다. 이 카드를 지워도 결과 화면의 숫자는 그대로 성립한다
/// (character-voice §1 — 분리된 계층).
struct VoiceCard: View {
    let result: PVTSessionResult
    /// 지난 날의 측정을 다시 보는 중인가 — 그때는 지난 측정의 말로 한다.
    var isPast = false

    @Query private var sessions: [PVTSession]
    @Query private var scores: [DailyScore]

    var body: some View {
        VoiceBubble(text: Self.text(for: line))
    }

    private var line: VoiceLine {
        let facts = SaeScorer.score(from: result.summary, validity: result.validity).map(VoiceLine.Facts.init)
        return SaeVoice.line(facts: facts, isFirstMeasurement: isFirstMeasurement, isPast: isPast, rotation: rotation)
    }

    private var isFirstMeasurement: Bool {
        Self.isFirstMeasurement(
            startedAt: result.startedAt,
            earlierSessions: sessions.map { (startedAt: $0.startedAt, isValid: $0.isValid) },
            scoreDays: scores.map(\.day)
        )
    }

    /// 이 세션 전에 유효한 측정이 한 번도 없었는가 — 저장소와 분리된 규칙(SaeTests가 증명).
    ///
    /// 앞선 유효 세션도, 앞선 날의 점수도 없을 때만 "첫 측정"이다. 같은 날 두 번째 측정은 첫 측정이 아니고,
    /// 무효 세션만 있었다면 아직 첫 측정이다.
    static func isFirstMeasurement(
        startedAt: Date,
        earlierSessions: [(startedAt: Date, isValid: Bool)],
        scoreDays: [Date],
        calendar: Calendar = .current
    ) -> Bool {
        let resultDay = calendar.startOfDay(for: startedAt)
        let earlierValid = earlierSessions.contains { $0.isValid && $0.startedAt < startedAt }
        let earlierDay = scoreDays.contains { $0 < resultDay }
        return !earlierValid && !earlierDay
    }

    /// 변주 번호 — 날짜에서 만든다. 같은 날엔 같은 문장, 날이 바뀌면 다른 문장(character-voice §8).
    private var rotation: Int {
        Calendar.current.ordinality(of: .day, in: .era, for: result.startedAt) ?? 0
    }

    /// 카탈로그 문장에 사실을 끼운다. 사실이 없는 대사(무효)는 숫자 자리가 없다.
    static func text(for line: VoiceLine) -> String {
        let template = String(localized: String.LocalizationValue(line.catalogKey))
        // 키가 카탈로그에 없으면 키 문자열이 그대로 나온다 — 개발 중에 바로 드러나게 한다.
        assert(template != line.catalogKey, "Missing String Catalog entry: \(line.catalogKey)")
        guard let facts = line.facts else { return template }
        return String(format: template, facts.score, facts.lapseCount)
    }
}

/// 사에짱의 말 한 줄 — 얼굴과 말풍선.
struct VoiceBubble: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: SaeTheme.Spacing.m) {
            SaeAvatar()
            VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
                Text("voice.name")
                    .font(SaeTheme.Typography.sectionTitle)
                    .foregroundStyle(SaeTheme.Palette.secondaryText)
                // 말풍선 — 왼쪽 위 모서리만 작게 해 사에짱 쪽에서 나온 말로 보이게 한다.
                Text(text)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, SaeTheme.Spacing.l)
                    .padding(.vertical, SaeTheme.Spacing.m)
                    .background(SaeTheme.Palette.surface, in: Self.bubble)
                    .overlay(Self.bubble.strokeBorder(SaeTheme.Palette.hairline, lineWidth: 1))
            }
        }
        .accessibilityElement(children: .combine)
    }

    private static let bubble = UnevenRoundedRectangle(
        topLeadingRadius: 4, bottomLeadingRadius: 18, bottomTrailingRadius: 18, topTrailingRadius: 18
    )
}

/// 사에짱 얼굴 자리 — 남색 원 안의 고리와 시안 점(앱 아이콘과 같은 모양). 장식이라 VoiceOver는 건너뛴다.
struct SaeAvatar: View {
    var body: some View {
        Circle()
            .fill(SaeTheme.Night.ground)
            .frame(width: 36, height: 36)
            .overlay {
                Circle().strokeBorder(SaeTheme.Night.text, lineWidth: 2).frame(width: 20, height: 20)
            }
            .overlay {
                Circle().fill(SaeTheme.Palette.stimulus).frame(width: 6, height: 6)
            }
            .accessibilityHidden(true)
    }
}
