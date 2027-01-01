import XCTest

/// 화면마다 애플의 자동 접근성 점검(`performAccessibilityAudit`)을 돌린다.
///
/// 점검 항목: 대비, 요소 설명, 히트 영역, Dynamic Type 지원, 잘린 텍스트 등. 예외는 하나뿐이다(아래 `audit`).
/// 데모 데이터 화면은
/// DEBUG 인자로 띄운다(메모리 전용 저장소, 실제 저장소는 건드리지 않는다).
final class AccessibilityAuditUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = true
    }

    /// 화면 모드는 기기 설정이 아니라 앱 설정이 정한다. 저장된 값과 상관없이 인자로 고정한다.
    private static let light = ["-appearance", "light"]
    private static let dark = ["-appearance", "dark"]

    private func audit(_ arguments: [String], appearance: [String] = light, waitFor element: (XCUIApplication) -> XCUIElement) throws {
        let app = FlowUITests.launch(arguments + appearance)
        XCTAssertTrue(element(app).waitForExistence(timeout: 5), "점검할 화면이 떴다")
        try app.auditAccessibility { issue in
            // 유일한 예외 — 내비게이션 바의 시스템 버튼(결과 시트의 "완료")에 대한 Dynamic Type 경고.
            // 바 버튼의 글자 크기는 시스템이 정하고, 큰 글자 크기에서는 길게 누르면 뜨는 Large Content Viewer로
            // 보여 준다. 앱 코드로 키울 수 있는 요소가 아니므로 이 조합(유형 + 내비게이션 바 버튼)만 넘긴다.
            if issue.auditType == .dynamicType, let label = issue.element?.label,
               app.navigationBars.buttons[label].exists {
                return true
            }
            // 나머지는 전부 실패로 남기되, 어느 요소인지 메시지에 적는다(점검 결과를 고칠 수 있게).
            XCTFail("Audit: \(issue.compactDescription) — '\(issue.element?.label ?? "-")'")
            return true
        }
    }

    func testOnboarding() throws {
        try audit(["-resetOnboarding"]) { $0.buttons["Get started"] }
    }

    func testHome() throws {
        try audit(["-homeDemo"]) { $0.buttons["Light today's star"] }
    }

    /// 실험 별자리의 홈 — 별이 가장 많고 붙어 있는 전갈자리.
    func testHomeDuringAnExperiment() throws {
        try audit(["-homeDemo", "-demoExperiment", "9", "-demoShape", "scorpius"]) { $0.buttons["Light today's star"] }
    }

    func testChooser() throws {
        try audit(["-chooseDemo"]) { $0.navigationBars["Next constellation"] }
    }

    func testFinishedConstellation() throws {
        try audit(["-constellationDemo"]) { $0.navigationBars["Constellation"] }
    }

    func testPastConstellations() throws {
        let app = FlowUITests.launch(["-homeDemo", "-demoExperiment", "3"] + Self.light)
        app.swipeUp()
        app.buttons["Your constellations"].tap()
        XCTAssertTrue(app.navigationBars["Your constellations"].waitForExistence(timeout: 5))
        try app.auditAccessibility { issue in
            XCTFail("Audit: \(issue.compactDescription) — '\(issue.element?.label ?? "-")'")
            return true
        }
    }

    /// 별 카드 — 반쪽 높이로 뜨는 시트라 두 번 점검한다.
    ///
    /// 부분 높이의 시트에서는 내용이 다 들어가도(620pt로 확인) 안의 모든 글자가 "잘림"으로 보고된다. 같은 내용을 끝까지
    /// 올리면 통과한다. 글자 크기 점검은 글자를 키워 보므로 카드가 스스로 끝까지 올라간다. 그래서 반쪽에서는 이 둘을 빼고,
    /// 끝까지 올린 뒤에는 **모든 항목**을 본다.
    private func auditStarCard(_ appearance: [String]) throws {
        let app = FlowUITests.launch(["-starDemo"] + appearance)
        XCTAssertTrue(app.buttons["See the evidence"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1) // 다 올라온 뒤에
        let report: (XCUIAccessibilityAuditIssue) -> Bool = { issue in
            XCTFail("Audit: \(issue.compactDescription) — '\(issue.element?.label ?? "-")'")
            return true
        }
        try app.auditAccessibility(for: .all.subtracting([.textClipped, .dynamicType]), report)

        let done = app.buttons["Done"]
        XCTAssertGreaterThan(done.frame.minY, app.frame.height * 0.3, "반쪽 높이에서 시작한다")
        app.staticTexts["star 5 of Ursa Minor"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.05)))
        Thread.sleep(forTimeInterval: 1)
        XCTAssertLessThan(done.frame.minY, app.frame.height * 0.2, "시트를 끝까지 올렸다")
        try app.auditAccessibility(report)
    }

    func testStarCard() throws { try auditStarCard(Self.light) }

    func testInstructions() throws {
        try audit(["-autointro"]) { $0.buttons["Start"] }
    }

    /// 건강 앱 접근을 아직 요청하지 않은 상태로 고정한다 — 이전 실행이 남긴 설정(AppStorage)에 따라 HRV 버튼이
    /// 보이기도 안 보이기도 했다. 인자 도메인 값은 저장된 값보다 우선한다. CI의 새 시뮬에서만 드러났던 문제(#24).
    private let hrvNotYetRequested = ["-hrv.accessRequested", "NO"]

    func testResult() throws {
        try audit(["-resultDemo"] + hrvNotYetRequested) { $0.buttons["Done"] }
    }

    func testTrend() throws {
        try audit(["-trendDemo", "-trendSelect", "3"]) { $0.staticTexts["Trend"] }
    }

    /// 무효 세션 — 점수 대신 빨간 사유 문구가 나오는 화면.
    func testInvalidResult() throws {
        try audit(["-resultDemo", "-demoInvalid"] + hrvNotYetRequested) { $0.buttons["Done"] }
    }

    /// 테스트 화면 — 남색 면 위의 자극 원. 라이트/다크와 상관없이 같은 화면이라 한 번만 점검한다.
    /// 점검 중에도 세션이 돌아 자극이 켜질 수 있다(켜진 상태의 "TAP!" 글자도 점검 대상이 된다).
    func testTestScreen() throws {
        try audit(["-autotest"]) { $0.descendants(matching: .any)["touchCatcher"] }
    }

    func testDataScreen() throws {
        let app = FlowUITests.openSettings(["-homeDemo"] + Self.light)
        app.buttons["Data on this device"].tap()
        XCTAssertTrue(app.buttons["Delete all measurement records"].waitForExistence(timeout: 5))
        try app.auditAccessibility { issue in
            XCTFail("Audit: \(issue.compactDescription) — '\(issue.element?.label ?? "-")'")
            return true
        }
    }

    private func auditSettings(_ arguments: [String]) throws {
        let app = FlowUITests.openSettings(["-homeDemo"] + arguments)
        try app.auditAccessibility { issue in
            // `audit`와 같은 예외 — 시스템이 크기를 정하는 바 버튼.
            if issue.auditType == .dynamicType, let label = issue.element?.label,
               app.navigationBars.buttons[label].exists {
                return true
            }
            XCTFail("Audit: \(issue.compactDescription) — '\(issue.element?.label ?? "-")'")
            return true
        }
    }

    func testSettings() throws { try auditSettings(Self.light) }
    func testSettingsInDark() throws { try auditSettings(Self.dark) }

    // MARK: 가장 큰 접근성 글자 크기(AX5)에서 같은 점검

    /// UIKit가 읽는 기본 설정 키로 앱의 글자 크기를 AX5로 띄운다(시스템 설정은 건드리지 않는다).
    private let largestText = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]

    func testHomeAtTheLargestTextSize() throws {
        try audit(["-homeDemo"] + largestText) { $0.buttons["Light today's star"] }
    }

    func testChooserAtTheLargestTextSize() throws {
        try audit(["-chooseDemo"] + largestText) { $0.navigationBars["Next constellation"] }
    }

    func testFinishedConstellationAtTheLargestTextSize() throws {
        try audit(["-constellationDemo"] + largestText) { $0.navigationBars["Constellation"] }
    }

    func testStarCardAtTheLargestTextSize() throws {
        try audit(["-starDemo"] + largestText) { $0.buttons["Done"] }
    }

    func testInstructionsAtTheLargestTextSize() throws {
        try audit(["-autointro"] + largestText) { $0.buttons["Start"] }
    }

    func testResultAtTheLargestTextSize() throws {
        try audit(["-resultDemo"] + hrvNotYetRequested + largestText) { $0.buttons["Done"] }
    }

    func testTrendAtTheLargestTextSize() throws {
        try audit(["-trendDemo", "-trendSelect", "3"] + largestText) { $0.staticTexts["Trend"] }
    }

    // MARK: 다크 모드에서 같은 점검

    /// 한쪽 모드에서만 드러나는 대비 문제가 있다(#35에서는 라이트에서만 걸린 문제가 있었다). 그래서 둘 다 점검한다.
    private func auditInDark(_ arguments: [String], waitFor element: (XCUIApplication) -> XCUIElement) throws {
        try audit(arguments, appearance: Self.dark, waitFor: element)
    }

    func testOnboardingInDark() throws {
        try auditInDark(["-resetOnboarding"]) { $0.buttons["Get started"] }
    }

    func testHomeInDark() throws {
        try auditInDark(["-homeDemo"]) { $0.buttons["Light today's star"] }
    }

    func testChooserInDark() throws {
        try auditInDark(["-chooseDemo"]) { $0.navigationBars["Next constellation"] }
    }

    func testFinishedConstellationInDark() throws {
        try auditInDark(["-constellationDemo"]) { $0.navigationBars["Constellation"] }
    }

    func testStarCardInDark() throws {
        try auditStarCard(Self.dark)
    }

    func testInstructionsInDark() throws {
        try auditInDark(["-autointro"]) { $0.buttons["Start"] }
    }

    func testResultInDark() throws {
        try auditInDark(["-resultDemo"] + hrvNotYetRequested) { $0.buttons["Done"] }
    }

    func testInvalidResultInDark() throws {
        try auditInDark(["-resultDemo", "-demoInvalid"] + hrvNotYetRequested) { $0.buttons["Done"] }
    }

    func testTrendInDark() throws {
        try auditInDark(["-trendDemo", "-trendSelect", "3"]) { $0.staticTexts["Trend"] }
    }
}

private extension XCUIApplication {
    /// `performAccessibilityAudit`을 돌리고, **시간 안에 끝나지 못했을 때만** 한 번 더 돌린다.
    ///
    /// CI의 막 켜진 시뮬레이터에서 첫 점검이 "Audit failed to complete in time"으로 끝난 적이 있다(#47 머지 뒤의 main).
    /// 점검을 마치지 못했다는 뜻이지 문제를 찾았다는 뜻이 아니다. 찾은 문제는 `report`가 바로 실패로 남기므로 다시
    /// 돌려도 없어지지 않고, 두 번째도 끝나지 못하면 실패다.
    func auditAccessibility(
        for types: XCUIAccessibilityAuditType = .all, _ report: @escaping (XCUIAccessibilityAuditIssue) -> Bool
    ) throws {
        do {
            try performAccessibilityAudit(for: types, report)
        } catch let error as NSError where error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56 {
            try performAccessibilityAudit(for: types, report)
        }
    }
}
