import CoreGraphics
import Testing
@testable import Sae

/// 자극 패드 높이 규칙 — 테스트 화면이 쓸 수 있는 높이의 55%(반올림), 최소 280pt. 세션 시작 때 한 번 정하고 세션 안에서는 바꾸지 않는다
/// (`TestView.padHeight(forScreenHeight:)`, timing-engine §6-1).
///
/// 이전에는 모든 기기에서 420pt 고정이었다. 규칙이 바뀌면 화면마다 측정 조건이 달라지므로 값을 테스트로 묶어 둔다.
struct PadHeightRuleTests {
    @Test(arguments: [
        (CGFloat(852), CGFloat(469)),  // 468.6 → 469
        (CGFloat(956), CGFloat(526)),  // 525.8 → 526
        (CGFloat(667), CGFloat(367)),  // 366.85 → 367
    ])
    func isFiftyFivePercentOfTheScreenRounded(screen: CGFloat, pad: CGFloat) {
        #expect(TestView.padHeight(forScreenHeight: screen) == pad)
    }

    @Test func neverGoesBelowTheFloor() {
        // 원과 둘레의 진행 점이 들어가는 최소 높이.
        #expect(TestView.padHeight(forScreenHeight: 400) == 280)
        #expect(TestView.padHeight(forScreenHeight: 0) == 280)
    }

    @Test func isAWholeNumberOfPoints() {
        let height = TestView.padHeight(forScreenHeight: 813.7)
        #expect(height == height.rounded())
    }
}
