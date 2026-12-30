import Foundation

/// 날짜·요일·숫자를 쓸 때의 로케일 — **화면의 문구와 같은 언어**로 맞춘다(ROADMAP §3-3 "한 화면에는 한 언어만").
///
/// 휴대폰 언어가 앱의 세 언어 중 하나면 시스템 로케일이 이미 문구와 같은 언어다. 하나도 없으면(예: 프랑스어)
/// 문구는 한국어로 나오는데 날짜만 다른 언어로 나온다. 그 경우에만 언어를 문구 쪽으로 바꾸고, 지역은 그대로 둔다.
enum AppLocale {
    /// 지금 앱이 쓰는 로케일.
    static let shown = locale(
        device: .current,
        shownLanguage: Bundle.main.preferredLocalizations.first ?? "ko"
    )

    static func locale(device: Locale, shownLanguage: String) -> Locale {
        guard device.language.languageCode?.identifier != shownLanguage else { return device }
        var components = Locale.Components(locale: device)
        components.languageComponents = Locale.Language.Components(
            languageCode: Locale.LanguageCode(shownLanguage),
            region: device.region
        )
        return Locale(components: components)
    }
}

extension Date {
    /// 문자열로 만드는 날짜 — `Text(_:format:)`과 달리 환경의 로케일을 받지 못하므로 직접 넘긴다.
    func shown(date: Date.FormatStyle.DateStyle, time: Date.FormatStyle.TimeStyle) -> String {
        formatted(Date.FormatStyle(date: date, time: time, locale: AppLocale.shown))
    }
}
