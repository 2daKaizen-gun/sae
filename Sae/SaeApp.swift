import SwiftUI
import SwiftData

/// 앱 진입점 — 冴え(Sae).
///
/// 측정 원자료는 **온디바이스 SwiftData**에만 쌓인다. 서버·계정·동기화는 없다(제3조).
@main
struct SaeApp: App {
    @AppStorage(Appearance.storageKey) private var appearance = Appearance.dark

    var body: some Scene {
        WindowGroup {
            root
                .environment(\.locale, AppLocale.shown)
                .onChange(of: appearance, initial: true) { _, chosen in chosen.applyToWindows() }
        }
        // trial은 세션과의 관계로 함께 담기지만, `DailyScore`·`HRVReading`·`TremorReading`은 세션에서 역참조가
        // 없어 스키마에 직접 넣어야 한다(data-model).
        .modelContainer(for: [PVTSession.self, DailyScore.self, HRVReading.self, TremorReading.self])
    }

    @ViewBuilder
    private var root: some View {
        #if DEBUG
        // 화면 검증용: 메모리 전용 데모 저장소로 바꿔 끼운다. 실제 저장소는 건드리지 않는다.
        if DemoData.isRequested {
            ContentView().modelContainer(DemoData.container)
        } else {
            ContentView()
        }
        #else
        ContentView()
        #endif
    }
}
