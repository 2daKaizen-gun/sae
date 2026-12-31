import SaeSky
import SwiftUI

/// 빛줄기 별 그리기. 모양(`StarShape`)만 별마다 다르고 **크기·밝기·색은 모든 별이 같다** — 점수를 받지 않는다.
enum RayStar {
    /// - Parameter radius: 그날 중앙값과 같은 반응의 빛줄기 길이.
    static func draw(_ shape: StarShape, at center: CGPoint, radius: CGFloat, in context: GraphicsContext) {
        let glow = radius * StarShape.lengthRange.upperBound // 가장 긴 빛줄기까지 — 그림 칸을 넘지 않는다
        context.fill(
            circle(center, glow),
            with: .radialGradient(
                Gradient(colors: [SaeTheme.Palette.stimulus.opacity(0.28), SaeTheme.Palette.stimulus.opacity(0)]),
                center: center, startRadius: 0, endRadius: glow
            )
        )
        var rays = Path()
        for case let ray? in shape.rays {
            let angle = Angle.degrees(ray.angleDegrees - 90).radians // 12시 방향부터
            let length = radius * ray.length
            rays.move(to: center)
            rays.addLine(to: CGPoint(x: center.x + cos(angle) * length, y: center.y + sin(angle) * length))
        }
        context.stroke(
            rays, with: .color(SaeTheme.Palette.stimulus.opacity(0.9)),
            style: StrokeStyle(lineWidth: max(1, radius * 0.07), lineCap: .round)
        )
        context.fill(circle(center, radius * 0.2), with: .color(SaeTheme.Night.text))
    }

    static func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }
}

/// 별 하나만 크게 — 카드와 결과 화면에서 쓴다. 장식이라 VoiceOver는 건너뛴다(내용은 옆의 글자가 말한다).
struct RayStarView: View {
    let shape: StarShape

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            RayStar.draw(
                shape, at: CGPoint(x: size.width / 2, y: size.height / 2),
                radius: side / 2 / StarShape.lengthRange.upperBound, in: context
            )
        }
        .accessibilityHidden(true)
    }
}
