import SwiftUI

/// 冴え 디자인 토큰 — 색·여백·모서리·글자 역할을 **한곳에서** 정한다.
///
/// 방향은 "冴えた夜(맑은 밤)": 깊은 남색 면 위에 또렷한 원 하나. 남색 면(`Night`)은 홈·결과 위쪽과 테스트
/// 화면에 쓰고, **라이트/다크 모두 같은 값**이다. 그 아래 본문 면(`Palette`)만 모드에 따라 바뀐다.
/// 기본은 다크이고, 라이트는 설정에서 고를 때만이다(`Appearance`).
/// 글꼴은 SF이며 Dynamic Type을 깨지 않도록 크기 대신 **텍스트 스타일**(또는 `@ScaledMetric`)로 정한다.
///
/// 점수에 좋음/나쁨 색 구간을 두지 않는다. 구간은 출처 없는 새 분류가 되고(제2조), 나쁜 결과를
/// 색으로 포장할 여지를 만든다(제4조). 점수는 늘 같은 색이고, 의미는 옆의 근거가 전한다.
///
/// 대비 수치는 WCAG 2.x 상대 휘도로 계산했다. 글자는 4.5:1 이상, 글자가 아닌 경계는 3:1 이상.
enum SaeTheme {
    /// 여백 단계(pt). 4의 배수로만 쓴다.
    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    /// 모서리 반경(pt).
    enum Radius {
        static let card: CGFloat = 16
        static let button: CGFloat = 14
    }

    /// 남색 면과 그 위의 색 — 모드와 상관없이 같다.
    ///
    /// 테스트 화면도 이 면이다. 자극의 밝기 대비가 라이트/다크 설정에 따라 달라지지 않도록, 측정 조건을 한 벌로
    /// 고정한다(제1조).
    enum Night {
        /// 밤하늘 면 #0E1A2B.
        static let ground = Color(hex: 0x0E1A2B)
        /// 면 위 글자 — 달빛 #E8EEF5. 면 위 14.97:1.
        static let text = Color(hex: 0xE8EEF5)
        /// 면 위 보조 글자 #A9B6C8. 면 위 8.5:1.
        static let secondaryText = Color(hex: 0xA9B6C8)
        /// 점수 원의 빈 고리 #22314A. 장식(면 위 1.34:1) — 점수는 고리가 아니라 숫자로 읽는다.
        static let track = Color(hex: 0x22314A)
        /// 자극 대기 중인 원의 테두리 #7F90A8. 면 위 5.38:1(글자 아닌 경계 기준 3:1 통과).
        static let idleStroke = Color(hex: 0x7F90A8)
        /// 아직 하지 않은 회차 점 #4A5B76. 면 위 2.54:1 — 진행은 접근성 라벨로도 읽힌다.
        static let pendingDot = Color(hex: 0x4A5B76)
        /// 밤하늘(`SpaceBackground`)의 위·가운데·아래. 가운데는 다크 모드 바탕과 같은 색이라 아래 화면으로 이어진다.
        static let skyTop = Color(hex: 0x0B1424)
        static let skyMiddle = Color(hex: 0x070B12)
        static let skyBottom = Color(hex: 0x05070D)
        /// 별자리의 이어진 선 #8EA2BD.
        static let constellationLine = Color(hex: 0x8EA2BD)
        /// 면 위에서 문제를 알리는 글자(무효 사유) #FF6961. 면 위 6.19:1.
        static let problem = Color(hex: 0xFF6961)
    }

    /// 색 역할. 남색 면 밖의 본문 영역.
    enum Palette {
        /// 브랜드 색 — `AccentColor` 에셋(라이트 #1F5A96 / 다크 #8CC4EE). 링크·본문 영역 버튼.
        ///
        /// 라이트: 바탕 7.09 / 표면 6.55. 다크: 바탕 10.55 / 표면 9.26.
        static let brand = Color.accentColor
        /// 화면 바탕 — 라이트 흰색 / 다크 #070B12.
        static let background = Color(light: 0xFFFFFF, dark: 0x070B12)
        /// 카드 표면 — 라이트 #F4F6F9 / 다크 #141B26.
        static let surface = Color(light: 0xF4F6F9, dark: 0x141B26)
        /// 표면 테두리·구분선 — 라이트 #DDE2E9 / 다크 #263040. 장식.
        static let hairline = Color(light: 0xDDE2E9, dark: 0x263040)
        /// 보조 글자색 — 설명·지표 값·안내 문구. 라이트 #636366 / 다크 #98989D.
        ///
        /// 시스템 `.secondary`는 본문 글자의 AA(4.5:1)에 못 미쳤다(#24). 이 색은 라이트 바탕 5.99 / 표면
        /// 5.53, 다크 바탕 6.86 / 표면 6.02.
        static let secondaryText = Color(light: 0x636366, dark: 0x98989D)
        /// 브랜드 색 **위에** 올리는 글자색 — 라이트는 흰색(7.09:1), 다크는 검정(11.25:1).
        static let onBrand = Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? .black : .white
        })
        /// 자극이 켜진 원 — 시안 #5FD3E6. 앱에서 강조색은 이것 하나다(자극과 남색 면 위 주 버튼).
        ///
        /// 남색 면 위 9.94:1. 대기 상태는 같은 면 위의 테두리 원이라, 켜지는 순간 원 안쪽의 밝기가
        /// 면(1:1)에서 시안(9.94:1)으로 바뀐다. 이전의 초록 채움은 대기 회색과 1.74:1이었다.
        static let stimulus = Color(hex: 0x5FD3E6)
        /// 자극 **위에** 올리는 글자색 — 남색. 9.94:1 (이전의 초록 위 흰 글자는 약 2:1).
        static let onStimulus = Night.ground
        /// 문제를 알리는 색(저장 실패·무효 사유). 점수 평가에는 쓰지 않는다.
        ///
        /// 라이트 #A8201A(바탕 7.28 / 표면 6.72), 다크 #FF6961(바탕 6.99). 파괴적 버튼 글자에도 쓴다.
        static let problem = Color(light: 0xA8201A, dark: 0xFF6961)
    }

    /// 글자 역할 — 모두 텍스트 스타일 기반이라 Dynamic Type을 따른다.
    enum Typography {
        /// 카드 안의 작은 점수 숫자. 둥근 SF + 고정폭 숫자로 자릿수가 바뀌어도 흔들리지 않게.
        static let score = Font.system(.largeTitle, design: .rounded).weight(.bold).monospacedDigit()
        static let cardTitle = Font.headline
        static let sectionTitle = Font.footnote.weight(.semibold)
        static let metric = Font.subheadline.monospacedDigit()
        static let notice = Font.caption
        /// 앱 이름 「冴え」 — 명조. 로고 자리에만 쓴다. 기기에 없으면 시스템 세리프로 떨어진다.
        static let logo = Font.custom("HiraMinProN-W3", size: 30, relativeTo: .title)
    }
}

extension Color {
    /// 0xRRGGBB sRGB 색.
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// 라이트/다크 두 값을 가진 색.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
        })
    }
}
