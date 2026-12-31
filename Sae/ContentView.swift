import SwiftUI
import SwiftData
import SaeTiming

/// 앱 내 이동 목적지.
enum Route: Hashable {
    case timingLab
    case trend
    case testIntro
    case test
}

/// 홈 — 오늘의 冴え度(또는 아직 재지 않았다는 사실)와, 측정·추이로 가는 입구.
///
/// 오늘 점수는 `DailyScore`의 오늘 행, 즉 **그날의 마지막 유효 측정**이다(data-model). 없으면
/// 숫자 대신 "아직 측정하지 않았다"고 말한다 — 어제 점수를 오늘처럼 보이지 않는다(제2조).
///
/// 측정 버튼은 안내 → 테스트 → 결과로 이어지는 사용자용 흐름을 연다. 엔진 계측 화면(타이밍 랩)은
/// 개발용이라 **DEBUG 빌드에서만** 입구를 보인다.
struct ContentView: View {
    @State private var path: [Route] = []
    /// 첫 실행 안내를 마쳤는가. 한 번 보면 다시 뜨지 않는다.
    @AppStorage("onboarding.completed") private var onboardingCompleted = false
    @State private var isShowingSettings = false
    #if DEBUG
    /// `-resultDemo`로 띄우는 결과 화면(DemoData).
    @State private var isShowingDemoResult = false
    #endif
    @Query(sort: \DailyScore.day, order: .reverse) private var scores: [DailyScore]
    @Environment(\.dynamicTypeSize) private var typeSize

    /// 오늘 날짜의 점수.
    private var today: DailyScore? { Self.todaysScore(in: scores, now: Date()) }

    /// 오늘의 점수를 찾는 규칙 — 저장소와 분리해 SaeTests가 증명한다.
    ///
    /// `DailyScore.day`는 저장 당시 시간대의 자정이다. 정확히 같은 `Date`로 찾으면 시간대가 바뀐 뒤엔 오늘 점수가
    /// 사라진다. 저장 쪽(`PVTSessionStore`)이 "오늘의 [자정, 다음 자정) 안"으로 같은 날을 정하므로 같은 기준을 쓴다(#31).
    static func todaysScore(in scores: [DailyScore], now: Date, calendar: Calendar = .current) -> DailyScore? {
        scores.first { calendar.isDate($0.day, inSameDayAs: now) }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 0) {
                    nightPanel
                    weekSection
                }
            }
            .background(SaeTheme.Palette.background)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(SaeTheme.Night.ground, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { isShowingSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .tint(SaeTheme.Night.text)
                    .accessibilityLabel(Text("settings.open"))
                }
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .timingLab: TimingLabView()
                case .trend: TrendView()
                case .testIntro: TestIntroView(onStart: { path.append(.test) })
                case .test: TestView(onDone: { path = [] })
                }
            }
        }
        .sheet(isPresented: $isShowingSettings) { SettingsView() }
        // 첫 실행에만 뜬다. 개발용 자동 진입 인자로 띄운 실행에서는 가리지 않는다(시뮬 자동화).
        .fullScreenCover(isPresented: Binding(
            get: { !onboardingCompleted && !Self.isDevLaunch },
            set: { if !$0 { onboardingCompleted = true } }
        )) {
            OnboardingView { onboardingCompleted = true }
        }
        .onAppear {
            #if DEBUG
            // `-resetOnboarding`: 첫 실행 안내를 다시 보이게 한다.
            if CommandLine.arguments.contains("-resetOnboarding") { onboardingCompleted = false }
            // `-resetAppearance`: 화면 모드를 기본(다크)으로 되돌린다.
            if CommandLine.arguments.contains("-resetAppearance") {
                UserDefaults.standard.removeObject(forKey: Appearance.storageKey)
            }
            // 개발 확인용 실행 인자(시뮬 자동화). `-autolab`: 타이밍 랩에 바로 진입.
            if CommandLine.arguments.contains("-autolab") { path = [.timingLab] }
            // `-autotest`: 사용자용 테스트 화면에 바로 진입.
            if CommandLine.arguments.contains("-autotest") { path = [.test] }
            // `-autointro`: 테스트 안내 화면에 바로 진입.
            if CommandLine.arguments.contains("-autointro") { path = [.testIntro] }
            // 데모 인자(`DemoData`): 메모리 전용 데모 데이터로 추이 또는 결과 화면을 바로 연다.
            if DemoData.opensTrend { path = [.trend] }
            if DemoData.opensResult { isShowingDemoResult = true }
            #endif
        }
        #if DEBUG
        .sheet(isPresented: $isShowingDemoResult) {
            NavigationStack { ResultView(result: DemoData.sampleResult()) }
        }
        #endif
    }

    /// 개발용 자동 진입 인자로 띄운 실행인가(DEBUG 전용). 릴리스에서는 항상 `false`.
    private static var isDevLaunch: Bool {
        #if DEBUG
        let devArguments = ["-autolab", "-autotest", "-autointro"]
        return DemoData.isRequested || devArguments.contains(where: CommandLine.arguments.contains)
        #else
        return false
        #endif
    }

    /// 남색 면 — 로고·날짜, 오늘의 점수 원, 그 근거 한 줄, 측정 버튼. 이 화면의 주인공이다.
    private var nightPanel: some View {
        VStack(spacing: SaeTheme.Spacing.l) {
            HStack(alignment: .firstTextBaseline) {
                SaeLogo()
                Spacer()
                Text(Date(), format: .dateTime.month().day().weekday(.wide))
                    .font(.subheadline)
                    .foregroundStyle(SaeTheme.Night.secondaryText)
            }

            todayRing

            NavigationLink(value: Route.testIntro) {
                Text("home.measure")
            }
            .buttonStyle(NightPrimaryButtonStyle())
        }
        .padding(.horizontal, SaeTheme.Spacing.xl)
        .padding(.bottom, SaeTheme.Spacing.xl)
        // 위로 당겨 늘어난 자리까지 남색이 이어지도록, 면의 위쪽만 넉넉히 늘려 칠한다.
        .background { SaeTheme.Night.ground.padding(.top, -1000) }
    }

    /// 오늘의 점수 원. 오늘 유효한 측정이 없으면 빈 고리와 "아직"을 보인다 — 어제 점수를 오늘처럼 보이지 않는다(제2조).
    @ViewBuilder
    private var todayRing: some View {
        if let today {
            ScoreRing(progress: Double(today.score) / 100) {
                ScoreRingLabel(score: today.score)
            }
            VStack(spacing: SaeTheme.Spacing.xs) {
                Text(String(
                    format: String(localized: "score.evidence"), today.lapseCount, today.medianRTms
                ))
                .font(SaeTheme.Typography.metric)
                .foregroundStyle(SaeTheme.Night.text)
                Text("home.today_note")
                    .font(SaeTheme.Typography.notice)
                    .foregroundStyle(SaeTheme.Night.secondaryText)
            }
            .multilineTextAlignment(.center)
        } else {
            ScoreRing(progress: nil) {
                Text("home.not_measured")
                    .font(.headline)
                    .foregroundStyle(SaeTheme.Night.text)
                    .multilineTextAlignment(.center)
            }
            Text("home.not_measured_note")
                .font(SaeTheme.Typography.notice)
                .foregroundStyle(SaeTheme.Night.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// 본문 — 최근 7일, 추이로 가는 입구.
    private var weekSection: some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.m) {
            // 접근성 글자 크기에서는 제목과 추이 링크를 세로로 — 가로로 두면 글자가 잘린다(MetricRow와 같은 규칙).
            let stacked = typeSize.isAccessibilitySize
            let layout = stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: SaeTheme.Spacing.xs))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            layout {
                weekTitle
                if !stacked { Spacer() }
                trendLink
            }

            WeekDots(scores: scores)

            NoticeText(text: Text("home.week_gap"))

            #if DEBUG
            if !Self.hidesLabLink {
                NavigationLink(value: Route.timingLab) {
                    Text("home.lab_link")
                        .frame(minHeight: 44) // 작은 글씨라도 누르는 영역은 44pt 이상(점검 "Hit area is too small")
                        .contentShape(Rectangle())
                }
                .font(.footnote)
            }
            #endif
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(SaeTheme.Spacing.xl)
    }

    private var weekTitle: some View {
        Text("home.week_title")
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    private var trendLink: some View {
        NavigationLink(value: Route.trend) {
            HStack(spacing: SaeTheme.Spacing.xs) {
                Text("trend.link")
                Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .font(.subheadline)
    }

    #if DEBUG
    /// `-hideLab`: 스크린샷 촬영용 — 개발용 타이밍 랩 입구를 숨긴다.
    private static var hidesLabLink: Bool { CommandLine.arguments.contains("-hideLab") }
    #endif
}

/// 최근 7일의 점수를 점으로 — 높이가 점수(0~100), 빈 동그라미는 유효한 측정이 없던 날.
///
/// 빈 날을 0으로 그리지 않는다(제2조 1항, `ScoreTrend`). 점의 색은 점수와 상관없이 같고, 오늘만 진하게 그린다.
/// VoiceOver에는 몇 날에 점수가 있는지 한 문장으로 읽힌다. 날짜별 숫자는 추이 화면에 있다.
struct WeekDots: View {
    let scores: [DailyScore]
    private let windowDays = 7

    @ScaledMetric(relativeTo: .caption) private var plotHeight: CGFloat = 72

    var body: some View {
        let days = ScoreTrend.days(
            from: scores, day: \.day, endingOn: Date(), windowDays: windowDays, calendar: .current
        )
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                VStack(spacing: SaeTheme.Spacing.xs) {
                    ZStack(alignment: .bottom) {
                        Rectangle().fill(SaeTheme.Palette.hairline).frame(height: 1)
                        if let entry = day.entry {
                            Circle()
                                .fill(index == days.count - 1 ? Color.primary : SaeTheme.Palette.secondaryText)
                                .frame(width: 12, height: 12)
                                .offset(y: -(plotHeight - 12) * CGFloat(entry.score) / 100)
                        } else {
                            Circle()
                                .strokeBorder(SaeTheme.Palette.secondaryText, lineWidth: 1.5)
                                .frame(width: 10, height: 10)
                                .offset(y: -2)
                        }
                    }
                    .frame(height: plotHeight, alignment: .bottom)
                    Text(day.day, format: .dateTime.weekday(.narrow))
                        .font(.caption)
                        .foregroundStyle(SaeTheme.Palette.secondaryText)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(
            format: String(localized: "trend.chart_summary"),
            days.filter { $0.entry != nil }.count, windowDays
        )))
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [PVTSession.self, DailyScore.self, HRVReading.self, TremorReading.self], inMemory: true)
}
