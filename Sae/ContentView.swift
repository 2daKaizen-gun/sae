import SwiftUI
import SwiftData
import SaeSky
import SaeTiming

/// 앱 내 이동 목적지.
enum Route: Hashable {
    case timingLab
    case trend
    /// 별자리 하나. 값이 없으면 기준 별자리.
    case constellation(UUID?)
    case pastConstellations
    case testIntro
    case test
}

/// 홈 — 오늘의 밤하늘과, 측정·추이로 가는 입구.
///
/// 유효한 측정 하나가 별 하나다. 홈에는 점수를 보이지 않는다 — 점수는 별을 눌렀을 때와 추이 화면에 있다(ROADMAP §3-3).
///
/// 측정 버튼은 안내 → 테스트 → 결과로 이어지는 사용자용 흐름을 연다. 엔진 계측 화면(타이밍 랩)은
/// 개발용이라 **DEBUG 빌드에서만** 입구를 보인다.
struct ContentView: View {
    @State private var path: [Route] = []
    /// 첫 실행 안내를 마쳤는가. 한 번 보면 다시 뜨지 않는다.
    @AppStorage("onboarding.completed") private var onboardingCompleted = false
    @State private var isShowingSettings = false
    @State private var isChoosingNext = false
    @State private var isConfirmingStop = false
    @State private var didFailToStop = false
    /// 카드로 보고 있는 별의 측정.
    @State private var selectedStar: PVTSession?
    #if DEBUG
    /// `-resultDemo`로 띄우는 결과 화면(DemoData).
    @State private var isShowingDemoResult = false
    #endif
    @Query(sort: \PVTSession.startedAt) private var sessions: [PVTSession]
    @Query(sort: \Experiment.startedAt) private var experiments: [Experiment]
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                let sky = NightSky(sessions: sessions, experiments: experiments)
                VStack(spacing: 0) {
                    skyPanel(sky)
                    skySection(sky)
                }
            }
            .background(SaeTheme.Palette.background)
            .navigationBarTitleDisplayMode(.inline)
            // 바는 맨 위에서는 투명하고(하늘이 상태바까지 이어진다), 스크롤하면 하늘 위쪽 색으로 채워진다.
            .toolbarBackground(SaeTheme.Night.skyTop, for: .navigationBar)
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
                case .constellation(let id): ConstellationView(experimentID: id)
                case .pastConstellations: PastConstellationsView()
                case .testIntro: TestIntroView(onStart: { path.append(.test) })
                case .test: TestView(onDone: { path = [] })
                }
            }
        }
        .sheet(isPresented: $isShowingSettings) { SettingsView() }
        .sheet(isPresented: $isChoosingNext) { chooser }
        .sheet(item: $selectedStar) { session in
            let sky = NightSky(sessions: sessions, experiments: experiments)
            StarCard(session: session, placeName: sky.star(for: session.id).map(sky.placeName) ?? "")
        }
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
            if DemoData.opensConstellation { path = [.constellation(experiments.last?.id)] }
            if DemoData.opensTrend { path = [.trend] }
            if DemoData.opensChooser { isChoosingNext = true }
            if DemoData.opensStar { selectedStar = sessions.last }
            if DemoData.opensResult { isShowingDemoResult = true }
            #endif
        }
        #if DEBUG
        .sheet(isPresented: $isShowingDemoResult) {
            NavigationStack { ResultView(result: DemoData.sampleResult) }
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

    private var chooser: some View {
        #if DEBUG
        // 데모로 열면 둘 다 고른 모습으로(스크린샷·점검용). 사용자에게는 늘 아무것도 고르지 않은 채로 연다.
        if DemoData.opensChooser { return NewConstellationView(choice: .idea(.earlierBed), shapeKey: "cygnus") }
        #endif
        return NewConstellationView()
    }

    /// 하늘 — 로고·날짜와 밤하늘 그림. 화면 폭을 다 쓰고, 어느 모드에서든 어둡다.
    private func skyPanel(_ sky: NightSky) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // 접근성 글자 크기에서는 로고와 날짜를 세로로 — 가로로 두면 글자가 잘린다(MetricRow와 같은 규칙).
            let stacked = typeSize.isAccessibilitySize
            let layout = stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: SaeTheme.Spacing.xs))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
            VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
                layout {
                    SaeLogo()
                    if !stacked { Spacer() }
                    Text(Date(), format: .dateTime.month().day().weekday(.wide))
                        .font(.subheadline)
                        .foregroundStyle(SaeTheme.Night.secondaryText)
                }
                Text("home.sky_title")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(SaeTheme.Night.text)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.horizontal, SaeTheme.Spacing.xl)

            NightSkyView(sky: sky, shapes: sky.shapes(from: sessions), selected: selectedStar?.id) { id in
                selectedStar = sessions.first { $0.id == id }
            }
        }
        // 하늘은 상태바와 바 뒤까지 올라간다. 넉넉히 늘린 만큼은 화면 밖이다.
        .background { SpaceBackground().padding(.top, -120) }
        // 위로 당겨 늘어난 자리까지 하늘색이 이어지도록, 위쪽만 넉넉히 늘려 칠한다.
        .background { SaeTheme.Night.skyTop.padding(.top, -1000) }
    }

    /// 하늘 아래 — 그리고 있는 별자리, 측정 버튼, 추이로 가는 입구.
    private func skySection(_ sky: NightSky) -> some View {
        VStack(alignment: .leading, spacing: SaeTheme.Spacing.l) {
            constellationCard(sky)

            NavigationLink(value: Route.testIntro) {
                Text("home.measure")
            }
            .buttonStyle(NightPrimaryButtonStyle())

            VStack(alignment: .leading, spacing: 0) {
                link("trend.link", to: .trend)
                // 실험을 시작하기 전에는 지난 별자리가 없다.
                if !experiments.isEmpty { link("past.title", to: .pastConstellations) }
            }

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

    private func constellationCard(_ sky: NightSky) -> some View {
        let places = sky.constellation.shape.stars.count
        let experiment = sky.experimentID == nil ? nil : experiments.last
        return SaeCard {
            VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
                Text(sky.constellationName)
                    .font(SaeTheme.Typography.cardTitle)
                    .accessibilityAddTraits(.isHeader)
                Group {
                    if let experiment { Text(verbatim: experiment.changeText) } else { Text("home.baseline_tag") }
                }
                .font(SaeTheme.Typography.notice)
                .foregroundStyle(SaeTheme.Palette.secondaryText)
            }
            Text(String(format: String(localized: "home.star_count"), sky.filledCount, places))
                .font(SaeTheme.Typography.metric)
            NoticeText(text: Text(note(for: sky, experiment: experiment)))
            if !sky.stars.isEmpty { NoticeText(text: Text("home.tap_star")) }
            if didFailToStop { NoticeText(text: Text("home.stop_failed"), isProblem: true) }

            if let experiment, experiment.stoppedAt == nil, !sky.isFull {
                cardButton("home.stop") { isConfirmingStop = true }
                    .confirmationDialog(
                        Text("home.stop_title"), isPresented: $isConfirmingStop, titleVisibility: .visible
                    ) {
                        Button(role: .destructive) { stop(experiment) } label: { Text("home.stop_confirm") }
                        Button(role: .cancel) {} label: { Text("home.stop_cancel") }
                    } message: {
                        Text("home.stop_message")
                    }
            } else if experiment != nil || sky.isFull {
                // 기준을 다 채웠거나, 지난 실험이 끝났거나, 그만뒀다 — 다음 실험을 고를 수 있다.
                cardButton(sky.isFull && experiment != nil ? "home.open_finished" : "home.open") {
                    path = [.constellation(experiment?.id)]
                }
                cardButton("home.next") { isChoosingNext = true }
            }
        }
    }

    private func cardButton(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .multilineTextAlignment(.leading)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .font(.subheadline)
    }

    private func stop(_ experiment: Experiment) {
        do {
            try ExperimentStore.stop(experiment, in: modelContext)
            didFailToStop = false
        } catch {
            didFailToStop = true
        }
    }

    /// 지금 하늘을 읽는 법 한 줄 — 상태마다 가장 필요한 말 하나만.
    private func note(for sky: NightSky, experiment: Experiment?) -> String {
        let hidden = sky.stars.count - sky.visibleStars.count
        if experiment?.stoppedAt != nil { return String(localized: "home.experiment_stopped") }
        if experiment != nil, !sky.isFull { return String(localized: "home.experiment_note") }
        if sky.stars.isEmpty { return String(localized: "home.sky_empty") }
        if experiment == nil, sky.practiceCount < sky.practiceGoal {
            return String(format: String(localized: "home.practice_progress"), sky.practiceCount, sky.practiceGoal)
        }
        if hidden > 0 {
            return String(format: String(localized: "home.scattered_note"), SkyLayout.scatteredCount)
        }
        if sky.isFull { return String(localized: "home.constellation_full") }
        return String(format: String(localized: "home.practice_note"), sky.practiceGoal)
    }

    private func link(_ title: LocalizedStringKey, to route: Route) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: SaeTheme.Spacing.xs) {
                Text(title).multilineTextAlignment(.leading)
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

#Preview {
    ContentView()
        .modelContainer(for: MeasurementData.models, inMemory: true)
}
