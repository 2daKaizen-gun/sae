import Testing
@testable import SaeSky

/// 별자리 카탈로그(ROADMAP §3-3) 검증 — 잘못 넣은 항목은 여기서 걸린다.
/// 이름이 세 언어에 다 있는지는 앱 테스트(`LocalizationTests`)가 본다.
struct ConstellationCatalogTests {
    /// 내보낸 키. **더하기만 하고 지우거나 바꾸지 않는다** — 저장된 별자리가 이 키로 모양을 찾는다.
    static let releasedKeys = ["ursa-minor", "cygnus", "leo", "gemini", "orion", "ursa-major", "scorpius"]

    @Test func everyShapeIsValid() {
        for entry in ConstellationCatalog.all {
            #expect(entry.shape.problems == [], "\(entry.key)")
        }
    }

    @Test func keysAreUnique() {
        let keys = ConstellationCatalog.all.map(\.key)
        #expect(Set(keys).count == keys.count)
    }

    /// 키 목록이 이 테스트와 같다 — 새 별자리를 넣으면 여기에도 적어, 다음부터 지워지지 않게 한다.
    @Test func releasedKeysAreKept() {
        #expect(Set(ConstellationCatalog.all.map(\.key)) == Set(Self.releasedKeys))
    }

    /// 기준은 작은곰자리 하나이고, 추천에는 나오지 않는다.
    @Test func ursaMinorIsTheOnlyBaseline() {
        #expect(ConstellationCatalog.all.filter { $0.role == .baseline }.map(\.key) == ["ursa-minor"])
        #expect(!ConstellationCatalog.offered.contains { $0.role == .baseline })
    }

    /// 고를 수 있는 추천은 다섯 개 이상(2026-12-29 결정).
    @Test func atLeastFiveAreOffered() {
        #expect(ConstellationCatalog.offered.count >= 5)
    }

    @Test func aSavedKeyFindsItsShape() throws {
        let cygnus = try #require(ConstellationCatalog.constellation(for: "cygnus"))
        #expect(cygnus.shape.stars.count == 8)
        #expect(cygnus.nameKey == "constellation.cygnus")
        #expect(ConstellationCatalog.constellation(for: "lighthouse") == nil)
    }
}
