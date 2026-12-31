import Foundation

/// 앱에 들어 있는 별자리 하나.
public struct CatalogConstellation: Equatable, Sendable, Decodable {
    public enum Role: String, Equatable, Sendable, Decodable {
        /// 첫 별자리 — 평소대로 재서 기준을 만든다. 하나뿐이다.
        case baseline
        /// 실험을 시작할 때 고를 수 있는 별자리.
        case recommended
    }

    /// 저장된 별자리가 모양을 가리키는 이름. **한 번 내보낸 키는 지우거나 바꾸지 않는다** — 그 모양으로
    /// 그린 별자리가 모양을 잃는다.
    public let key: String
    public let role: Role
    /// 새로 고를 때 보일지. 추천에서 뺄 때는 항목을 지우지 않고 이 값만 `false`로 둔다.
    public let isOffered: Bool
    public let shape: ConstellationShape

    /// 이름의 String Catalog 키. 이름은 세 언어로 거기에 있다(제5조).
    public var nameKey: String { "constellation.\(key)" }
}

/// 별자리 카탈로그 — 앱과 함께 오는 데이터 파일 하나(`constellations.json`, ROADMAP §3-3).
///
/// 별자리를 더하려면 파일에 항목 하나, String Catalog에 이름 셋을 넣는다. 코드는 바꾸지 않는다.
/// 서버에서 받지 않는다(제3조).
public enum ConstellationCatalog {
    /// 파일에 적힌 순서대로의 모든 별자리(추천에서 뺀 것도 포함).
    ///
    /// 파일은 앱 안에 있고 테스트가 매번 읽어 보므로, 읽지 못하면 빌드가 잘못된 것이다. 빈 목록으로
    /// 조용히 넘어가지 않고 멈춘다.
    public static let all: [CatalogConstellation] = {
        do {
            guard let url = Bundle.module.url(forResource: "constellations", withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try JSONDecoder().decode([CatalogConstellation].self, from: Data(contentsOf: url))
        } catch {
            fatalError("constellations.json: \(error)")
        }
    }()

    /// 첫 별자리(기준 별자리). 카탈로그에 하나뿐이다(테스트가 확인한다).
    public static let baseline: CatalogConstellation = {
        guard let entry = all.first(where: { $0.role == .baseline }) else {
            fatalError("constellations.json: no baseline")
        }
        return entry
    }()

    /// 새 실험에서 고를 수 있는 별자리.
    public static var offered: [CatalogConstellation] {
        all.filter { $0.role == .recommended && $0.isOffered }
    }

    /// 저장된 키의 별자리.
    public static func constellation(for key: String) -> CatalogConstellation? {
        all.first { $0.key == key }
    }
}
