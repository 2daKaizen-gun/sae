import XCTest

/// 실제 탭으로 사용자 흐름을 지나간다 — 시뮬 합성 탭(CGEvent) 대신 정식 UI 테스트로.
///
/// 문구로 요소를 찾으므로 언어를 영어로 고정한다. 3언어 문구 자체는 String Catalog 검사가 맡는다.
final class FlowUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// 앱을 영어로, 주어진 DEBUG 인자와 함께 띄운다(인자는 README의 DEBUG launch arguments 표).
    static func launch(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + arguments
        app.launch()
        return app
    }

    /// 홈의 톱니바퀴로 설정 시트를 연 앱.
    static func openSettings(_ arguments: [String] = []) -> XCUIApplication {
        let app = launch(arguments)
        XCTAssertTrue(app.buttons["Settings"].waitForExistence(timeout: 5), "홈의 설정 버튼")
        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5), "설정 시트")
        return app
    }

    /// 화면 모드 — 다크가 기본이고, 라이트를 고르면 그 줄이 선택되며 다시 켜도 남는다.
    func testAppearanceIsDarkUntilLightIsChosen() {
        let app = Self.openSettings(["-homeDemo", "-resetAppearance"])
        XCTAssertTrue(app.buttons["Dark (default)"].isSelected)
        app.buttons["Light"].tap()
        XCTAssertTrue(app.buttons["Light"].isSelected)
        XCTAssertFalse(app.buttons["Dark (default)"].isSelected)
        app.terminate()

        let again = Self.openSettings(["-homeDemo"])
        XCTAssertTrue(again.buttons["Light"].isSelected, "고른 값이 남는다")
        again.buttons["Dark (default)"].tap()
    }

    /// 별을 누르면 그날의 결과 — 홈에는 점수가 없고, 카드와 그 안의 근거에만 있다.
    func testTappingAStarShowsThatDaysResult() {
        let app = Self.launch(["-homeDemo"])
        let score = app.staticTexts.matching(NSPredicate(format: "label MATCHES 'Sae score [0-9]+'")).firstMatch
        let star = app.buttons.matching(NSPredicate(format: "label ENDSWITH 'star 4 of Ursa Minor'")).firstMatch
        XCTAssertTrue(star.waitForExistence(timeout: 5), "작은곰자리의 4번째 별")
        XCTAssertFalse(score.exists, "홈에는 점수가 없다")

        star.tap()
        XCTAssertTrue(score.waitForExistence(timeout: 5), "카드의 점수")
        XCTAssertTrue(app.staticTexts["star 4 of Ursa Minor"].exists, "어느 별인지")
        XCTAssertTrue(app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'that time'")).firstMatch.exists, "지난 측정의 말")

        app.buttons["See the evidence"].tap()
        XCTAssertTrue(app.navigationBars["Result"].waitForExistence(timeout: 5), "결과 화면")
        XCTAssertFalse(app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS 'hand tremor'")).firstMatch.exists, "지금 재는 참고 지표는 없다")
        app.navigationBars["Result"].buttons.firstMatch.tap()
        app.buttons["Done"].tap()
        XCTAssertTrue(star.waitForExistence(timeout: 5))
    }

    /// 오리온 허리띠의 세 별은 44pt보다 가까이 붙어 있다. 그래도 화면을 누르면 누른 별의 카드가 열린다.
    func testStarsCloseTogetherCanBeTappedApart() {
        let app = Self.launch(["-homeDemo", "-demoExperiment", "11", "-demoShape", "orion"])
        for number in 4...6 {
            let star = app.buttons.matching(NSPredicate(format: "label ENDSWITH 'star \(number) of Orion'")).firstMatch
            XCTAssertTrue(star.waitForExistence(timeout: 5))
            star.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            XCTAssertTrue(app.staticTexts["star \(number) of Orion"].waitForExistence(timeout: 5), "누른 별의 카드")
            app.buttons["Done"].tap()
            XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5))
        }
    }

    /// 기준을 채운 뒤: 바꿀 것을 직접 적고 모양을 골라 시작 → 홈에 빈 별자리 → 그만두기 → 다시 고를 수 있다.
    func testChoosingDrawingAndStoppingAConstellation() {
        let app = Self.launch(["-homeDemo", "-demoStars", "12"])
        XCTAssertTrue(app.staticTexts["7 of 7 stars"].waitForExistence(timeout: 5))
        app.buttons["Draw the next constellation"].tap()

        let start = app.buttons["Start drawing this constellation"]
        let own = app.buttons["In your own words"]
        XCTAssertTrue(own.waitForExistence(timeout: 5))
        own.tap()
        let field = app.descendants(matching: .any).matching(
            NSPredicate(format: "elementType IN %@", [XCUIElement.ElementType.textField, .textView].map(\.rawValue))).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("Tea instead of coffee\n")
        app.swipeUp()
        XCTAssertFalse(start.isEnabled, "모양을 고르기 전에는 시작할 수 없다")
        app.buttons["Cygnus, 8 stars"].tap()
        app.swipeUp()
        start.tap()

        XCTAssertTrue(app.staticTexts["0 of 8 stars"].waitForExistence(timeout: 5), "빈 별자리에서 시작")
        XCTAssertTrue(app.staticTexts["Tea instead of coffee"].exists, "적은 그대로 보인다")
        XCTAssertFalse(app.buttons["Draw the next constellation"].exists, "한 번에 하나만")

        app.buttons["Stop this constellation"].tap()
        XCTAssertTrue(app.buttons["Stop"].waitForExistence(timeout: 5))
        app.buttons["Stop"].tap()
        XCTAssertTrue(app.buttons["Draw the next constellation"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["You stopped this constellation, so it has no conclusion."].exists)
    }

    /// 결론이 무엇이든 완성 화면의 구성과 사에짱의 말이 같다(ROADMAP §3-1). 그만둔 별자리에는 결론이 없다.
    func testEveryConclusionLooksTheSame() {
        let headlines = [
            ("faster", "The difference was larger than your usual spread. Responses were faster in this period."),
            ("slower", "The difference was larger than your usual spread. Responses were slower in this period."),
            ("within", "Within your usual spread. These measurements cannot tell the two periods apart."),
        ]
        var layouts: [[String]] = []
        for (verdict, headline) in headlines {
            let app = Self.launch(["-constellationDemo", "-demoVerdict", verdict])
            XCTAssertTrue(app.staticTexts[headline].waitForExistence(timeout: 5), verdict)
            // 숫자와 결론 문장을 뺀 나머지 글은 결론과 상관없이 같아야 한다.
            layouts.append(app.staticTexts.allElementsBoundByIndex.map(\.label).filter {
                $0 != headline && $0.rangeOfCharacter(from: .decimalDigits) == nil
            })
            XCTAssertTrue(layouts.last!.contains { $0.contains("whatever the conclusion is") }, "사에짱의 말")
            app.terminate()
        }
        XCTAssertEqual(layouts[0], layouts[1])
        XCTAssertEqual(layouts[0], layouts[2])

        let stopped = Self.launch(["-constellationDemo", "-demoVerdict", "stopped"])
        XCTAssertTrue(stopped.staticTexts["You stopped this constellation, so it has no conclusion."].waitForExistence(timeout: 5))
        XCTAssertFalse(stopped.staticTexts["Usual median"].exists)
    }

    /// 지난 별자리에서 하나를 지우면 목록에서 사라지고, 홈은 작은곰자리로 돌아간다.
    func testDeletingAConstellationFromTheList() {
        let app = Self.launch(["-homeDemo", "-demoExperiment", "8"])
        XCTAssertTrue(app.staticTexts["8 of 8 stars"].waitForExistence(timeout: 5))
        app.swipeUp()
        app.buttons["Your constellations"].tap()
        let cygnus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Cygnus'")).firstMatch
        XCTAssertTrue(cygnus.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Ursa Minor'")).firstMatch.exists)
        cygnus.tap()

        let delete = app.buttons["Delete this constellation"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        while !delete.isHittable { app.swipeUp() }
        delete.tap()
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 5))
        app.buttons["Delete"].tap()

        XCTAssertTrue(app.navigationBars["Your constellations"].waitForExistence(timeout: 5), "목록으로 돌아온다")
        XCTAssertTrue(cygnus.waitForNonExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["7 of 7 stars"].waitForExistence(timeout: 5))
    }

    /// 첫 실행: 온보딩 → 시작하기 → 홈 → 오늘의 별 띄우기 → 안내 화면.
    func testFirstRunOnboardingLeadsToTheInstructions() {
        let app = Self.launch(["-resetOnboarding"])

        XCTAssertTrue(app.staticTexts["What it is not"].waitForExistence(timeout: 5), "온보딩이 한계를 먼저 말한다")
        app.buttons["Get started"].tap()

        let measure = app.buttons["Light today's star"]
        XCTAssertTrue(measure.waitForExistence(timeout: 5), "온보딩을 닫으면 홈")
        measure.tap()

        XCTAssertTrue(app.buttons["Start"].waitForExistence(timeout: 5), "오늘의 별 띄우기는 안내 화면을 연다")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS '12 rounds'")).firstMatch.exists,
                      "안내의 trial 수는 코드 값(12)")
    }

    /// 온보딩은 한 번만 — 닫은 뒤 다시 띄우면 홈이 바로 나온다.
    func testOnboardingIsShownOnlyOnce() {
        let first = Self.launch(["-resetOnboarding"])
        XCTAssertTrue(first.buttons["Get started"].waitForExistence(timeout: 5))
        first.buttons["Get started"].tap()
        first.terminate()

        let again = Self.launch()
        XCTAssertTrue(again.buttons["Light today's star"].waitForExistence(timeout: 5))
        XCTAssertFalse(again.buttons["Get started"].exists)
    }

    /// 지원하지 않는 언어의 휴대폰 — 문구도 날짜도 한국어로 나온다(한 화면에 한 언어).
    func testUnsupportedLanguageShowsKorean() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(fr-FR)", "-AppleLocale", "fr_FR", "-homeDemo"]
        app.launch()

        XCTAssertTrue(app.buttons["오늘의 별 띄우기"].waitForExistence(timeout: 5), "문구는 한국어")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS '요일'")).firstMatch.exists,
                      "날짜도 한국어")
    }
}
