import SaeTiming

/// 별자리의 모양 — 별이 들어갈 자리와 그 사이의 선(ROADMAP §3-3).
///
/// 추천 별자리(카탈로그)와 사용자가 직접 만든 별자리가 같은 타입을 쓴다. 모양은 결과와 무관하다:
/// 어떤 모양이든 자리는 측정으로만 채워진다(제1·2조).
public struct ConstellationShape: Equatable, Sendable, Codable {
    /// 별자리 그림 안의 자리. 왼쪽 위가 (0, 0), 오른쪽 아래가 (100, 100)이다.
    public struct Point: Hashable, Sendable {
        public let x: Double
        public let y: Double

        public init(x: Double, y: Double) {
            self.x = x
            self.y = y
        }
    }

    /// 두 자리를 잇는 선. 값은 `stars`의 순번이다.
    public struct Line: Equatable, Sendable {
        public let from: Int
        public let to: Int

        public init(from: Int, to: Int) {
            self.from = from
            self.to = to
        }
    }

    /// 별자리로 쓸 수 없는 이유.
    public enum Problem: Equatable, Sendable {
        /// 별이 너무 적거나 많다.
        case starCount(Int)
        /// 그림 밖에 있는 별.
        case starOutside(Int)
        /// 앞의 별과 같은 자리에 있는 별.
        case starOverlaps(Int)
        /// 없는 별을 가리키거나, 한 별을 자기 자신과 잇는 선.
        case lineBroken(Int)
        /// 앞의 선과 같은 두 별을 잇는 선(방향은 상관없다).
        case lineRepeated(Int)
        /// 첫 별에서 선을 따라 닿을 수 없는 별.
        case starUnreachable(Int)
    }

    /// 별 수의 범위. 최소는 실험이 결론을 낼 수 있는 최소와 같다 — 더 적으면 별자리를 다 채워도
    /// 결론을 낼 수 없다. 최대 20은 목업에서 정했다(ROADMAP §3-3).
    public static let starCountRange = ExperimentRules.provisional.minimumExperimentCount...20

    /// 별의 자리. **순서대로 채워진다.**
    public let stars: [Point]
    public let lines: [Line]

    public init(stars: [Point], lines: [Line]) {
        self.stars = stars
        self.lines = lines
    }

    /// 이 모양의 문제들. 비어 있으면 별자리로 쓸 수 있다.
    public var problems: [Problem] {
        var found: [Problem] = []
        if !Self.starCountRange.contains(stars.count) { found.append(.starCount(stars.count)) }

        var places: Set<Point> = []
        for (index, star) in stars.enumerated() {
            if !(0...100).contains(star.x) || !(0...100).contains(star.y) { found.append(.starOutside(index)) }
            if !places.insert(star).inserted { found.append(.starOverlaps(index)) }
        }

        var pairs: Set<Set<Int>> = []
        var neighbours: [Int: [Int]] = [:]
        for (index, line) in lines.enumerated() {
            guard stars.indices.contains(line.from), stars.indices.contains(line.to), line.from != line.to else {
                found.append(.lineBroken(index))
                continue
            }
            if !pairs.insert([line.from, line.to]).inserted { found.append(.lineRepeated(index)) }
            neighbours[line.from, default: []].append(line.to)
            neighbours[line.to, default: []].append(line.from)
        }

        var reached: Set<Int> = []
        var next = stars.isEmpty ? [] : [0]
        while let star = next.popLast() {
            if reached.insert(star).inserted { next += neighbours[star, default: []] }
        }
        found += stars.indices.filter { !reached.contains($0) }.map(Problem.starUnreachable)
        return found
    }
}

/// 데이터 파일에는 `[x, y]`로 짧게 적는다.
extension ConstellationShape.Point: Codable {
    public init(from decoder: any Decoder) throws {
        var values = try decoder.unkeyedContainer()
        self.init(x: try values.decode(Double.self), y: try values.decode(Double.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.unkeyedContainer()
        try values.encode(x)
        try values.encode(y)
    }
}

/// 데이터 파일에는 `[from, to]`로 짧게 적는다.
extension ConstellationShape.Line: Codable {
    public init(from decoder: any Decoder) throws {
        var values = try decoder.unkeyedContainer()
        self.init(from: try values.decode(Int.self), to: try values.decode(Int.self))
    }

    public func encode(to encoder: any Encoder) throws {
        var values = encoder.unkeyedContainer()
        try values.encode(from)
        try values.encode(to)
    }
}
