import SwiftUI

/// 우주 배경 — 어두운 하늘에 성운과 은하수. 화면 모드와 상관없이 늘 같다(ROADMAP §3-3).
///
/// 배경 별은 적고 작고 흐리다. 측정으로 생긴 별이 먼저 보여야 하고, 장식이 데이터로 읽히면 안 된다.
/// 움직이지 않으며, 테스트 화면에는 쓰지 않는다(제1조).
struct SpaceBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: SaeTheme.Night.skyTop, location: 0),
                    .init(color: SaeTheme.Night.skyMiddle, location: 0.6),
                    .init(color: SaeTheme.Night.skyBottom, location: 1),
                ],
                startPoint: .top, endPoint: .bottom
            )
            nebula(0x7850C8, opacity: 0.35, center: UnitPoint(x: 0.78, y: 0.22), radius: 0.52)
            nebula(0x288CAA, opacity: 0.30, center: UnitPoint(x: 0.18, y: 0.70), radius: 0.48)
            nebula(0xC85A96, opacity: 0.16, center: UnitPoint(x: 0.60, y: 0.85), radius: 0.35)
            milkyWay
            Canvas { context, size in
                for star in Self.stars {
                    let radius = star.radius * size.width
                    context.fill(
                        Path(ellipseIn: CGRect(
                            x: star.x * size.width - radius, y: star.y * size.height - radius,
                            width: radius * 2, height: radius * 2
                        )),
                        with: .color(SaeTheme.Night.text.opacity(star.opacity))
                    )
                }
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private func nebula(_ hex: UInt32, opacity: Double, center: UnitPoint, radius: Double) -> some View {
        EllipticalGradient(
            colors: [Color(hex: hex).opacity(opacity), Color(hex: hex).opacity(0)],
            center: center, startRadiusFraction: 0, endRadiusFraction: radius
        )
    }

    private var milkyWay: some View {
        let light = Color(hex: 0xDCE6FF)
        return LinearGradient(
            stops: [
                .init(color: light.opacity(0), location: 0.30),
                .init(color: light.opacity(0.03), location: 0.39),
                .init(color: light.opacity(0.09), location: 0.46),
                .init(color: light.opacity(0.11), location: 0.50),
                .init(color: light.opacity(0.09), location: 0.54),
                .init(color: light.opacity(0.03), location: 0.61),
                .init(color: light.opacity(0), location: 0.70),
            ],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
    }

    private struct BackgroundStar {
        let x, y, radius, opacity: Double
    }

    /// 늘 같은 자리의 배경 별. 난수가 아니라 정해진 수열이라 다시 그려도 별이 옮겨 다니지 않는다.
    private static let stars: [BackgroundStar] = {
        var seed = 3
        func next() -> Double {
            seed = seed * 16_807 % 2_147_483_647
            return Double(seed) / 2_147_483_647
        }
        _ = next()
        return (0..<16).map { _ in
            BackgroundStar(x: next(), y: next(), radius: 0.0015 + next() * 0.002, opacity: 0.12 + next() * 0.3)
        }
    }()
}

#Preview {
    SpaceBackground()
}
