import XCTest

/// 측정 → 점수 → 저장 → 홈의 별 — 실제 흐름 전체를 한 번에 지나간다.
///
/// 메모리 전용 빈 저장소(`-homeDemo -demoNoHistory`)에서 시작해 이전 실행의 상태에 기대지 않고, 기기의 실제
/// 기록을 남기지 않는다. 자극은 진짜 `PVTSessionRunner`가 띄우고, 테스트는 패드에 "TAP!"이 뜨면 누른다 —
/// 측정 엔진은 그대로이고, 사람 대신 UI 테스트가 반응할 뿐이다. UI 테스트의 반응은 사람보다 느릴 수 있으므로
/// **점수 값은 검사하지 않는다**(낮게 나올 수 있다). 검사하는 것은 "유효한 세션이 점수가 되어 저장되고 홈에
/// 별로 보인다"는 흐름이다.
final class EndToEndSessionUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAValidSessionBecomesAStar() {
        let app = FlowUITests.launch(["-homeDemo", "-demoNoHistory", "-hrv.accessRequested", "NO"])

        XCTAssertTrue(app.staticTexts["0 of 7 stars"].waitForExistence(timeout: 5), "빈 하늘에서 시작")
        app.buttons["Light today's star"].tap()
        XCTAssertTrue(app.buttons["Start"].waitForExistence(timeout: 5))
        app.buttons["Start"].tap()

        respondToEveryStimulus(app)

        // 결과: 무효("점수 없음")가 아니라 점수와 사에짱 대사가 있다.
        XCTAssertTrue(app.navigationBars["Result"].waitForExistence(timeout: 10), "12번째 응답 뒤 결과 화면")
        XCTAssertTrue(app.staticTexts["Practice star 1 of 5"].waitForExistence(timeout: 5), "오늘의 별과 자리")
        XCTAssertTrue(app.staticTexts["Saechaan"].exists, "사에짱 한마디")
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Sae score'")).firstMatch.exists,
                      "점수 카드(라벨+숫자 한 요소)")
        XCTAssertFalse(app.staticTexts["no score — the session was not valid"].exists, "유효 세션이어야 한다")

        // 완료 → 홈: 첫 별(연습 별)이 떠 있다. 홈에는 점수가 없다.
        app.navigationBars["Result"].buttons["Done"].tap()
        let star = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label ENDSWITH 'practice star 1'")).firstMatch
        XCTAssertTrue(star.waitForExistence(timeout: 5), "홈에 별 하나")
        XCTAssertFalse(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Sae score,'")).firstMatch.exists)
    }

    /// 백조자리 7/8에서 한 번 더 재면 완성 — 결과 화면에서 완성된 별자리를 열고, 닫으면 결과가 그대로 있다.
    func testTheLastStarFinishesTheConstellation() {
        let app = FlowUITests.launch(["-homeDemo", "-demoExperiment", "7", "-hrv.accessRequested", "NO"])
        XCTAssertTrue(app.staticTexts["7 of 8 stars"].waitForExistence(timeout: 5))
        app.buttons["Light today's star"].tap()
        XCTAssertTrue(app.buttons["Start"].waitForExistence(timeout: 5))
        app.buttons["Start"].tap()
        respondToEveryStimulus(app)

        XCTAssertTrue(app.staticTexts["Now star 8 of 8 in Cygnus"].waitForExistence(timeout: 10))
        app.buttons["See the finished constellation"].tap()
        XCTAssertTrue(app.navigationBars["Constellation"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Usual median"].exists, "결론의 숫자")
        app.navigationBars["Constellation"].buttons["Done"].tap()

        // 닫았을 때 테스트가 다시 시작되지 않는다.
        XCTAssertTrue(app.navigationBars["Result"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["touchCatcher"].waitForExistence(timeout: 3))
        app.navigationBars["Result"].buttons["Done"].tap()
        XCTAssertTrue(app.staticTexts["8 of 8 stars"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Draw the next constellation"].exists)
    }

    /// 자극마다 패드를 누른다 — 사람 대신 반응할 뿐, 측정 엔진은 그대로다.
    private func respondToEveryStimulus(_ app: XCUIApplication) {
        // 12번의 자극마다: "TAP!"이 뜨면 패드를 누르고, 꺼질 때까지 기다린다. ISI는 최대 10초.
        let pad = app.descendants(matching: .any)["touchCatcher"]
        let lit = app.staticTexts["TAP!"]
        XCTAssertTrue(pad.waitForExistence(timeout: 5), "테스트 화면의 자극 패드")
        for round in 1...12 {
            XCTAssertTrue(lit.waitForExistence(timeout: 15), "자극 \(round)이 켜진다")
            pad.tap()
            let off = NSPredicate(format: "exists == false")
            let gone = expectation(for: off, evaluatedWith: lit)
            wait(for: [gone], timeout: 5)
        }
    }
}
