import SaeSky
import SwiftUI

/// 밤하늘 그림 — 그리고 있는 별자리(채운 자리·남은 자리), 연습 별, 흩어진 별.
///
/// 어디에 무엇이 놓이는지는 `NightSky`와 `SkyLayout`이 정하고(테스트로 증명됨), 여기서는 그리기만 한다.
struct NightSkyView: View {
    let sky: NightSky
    /// 별마다의 모양. 원자료에서 만든 값이다.
    let shapes: [UUID: StarShape]
    /// 지금 카드로 보고 있는 별. 고리로 표시한다.
    var selected: UUID?
    var onSelect: (UUID) -> Void = { _ in }

    var body: some View {
        GeometryReader { proxy in
            let unit = proxy.size.width / SkyLayout.width
            ZStack {
                NightSkyCanvas(sky: sky, shapes: shapes, selected: selected)
                    .contentShape(Rectangle())
                    // 별마다 버튼을 두지 않는다 — 가까이 붙은 별끼리는 44pt 버튼이 서로를 덮는다.
                    .onTapGesture { place in
                        if let star = sky.star(near: .init(x: place.x / unit, y: place.y / unit)) { onSelect(star.id) }
                    }

                // 보이지 않는 요소 — VoiceOver·스위치 제어·음성 명령은 별을 하나씩 찾아 누른다.
                ForEach(sky.visibleStars) { star in
                    Color.clear
                        .frame(width: 44, height: 44)
                        .accessibilityElement()
                        .accessibilityLabel(Text(sky.label(for: star)))
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { onSelect(star.id) }
                        .position(SkyLayout.position(of: star.place, in: sky).scaled(by: unit))
                        .allowsHitTesting(false)
                }
            }
        }
        .aspectRatio(SkyLayout.width / SkyLayout.height, contentMode: .fit)
    }
}

private extension ConstellationShape.Point {
    func scaled(by unit: CGFloat) -> CGPoint { CGPoint(x: x * unit, y: y * unit) }
}

/// 밤하늘의 그림만 — 누를 수 없다. 홈에서는 버튼 아래에 깔리고, 결과 화면에서는 작게 쓰인다.
struct NightSkyCanvas: View {
    let sky: NightSky
    let shapes: [UUID: StarShape]
    var selected: UUID?

    var body: some View {
        Canvas { context, size in
            let unit = size.width / SkyLayout.width
            drawConstellation(in: context, unit: unit)
            drawStars(in: context, unit: unit)
        }
        .aspectRatio(SkyLayout.width / SkyLayout.height, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private func point(_ position: ConstellationShape.Point, _ unit: CGFloat) -> CGPoint {
        position.scaled(by: unit)
    }

    private func drawConstellation(in context: GraphicsContext, unit: CGFloat) {
        let places = sky.constellation.shape.stars.map { point(SkyLayout.position(ofConstellationPoint: $0), unit) }
        for line in sky.constellation.shape.lines {
            var path = Path()
            path.move(to: places[line.from])
            path.addLine(to: places[line.to])
            let isDrawn = line.from < sky.filledCount && line.to < sky.filledCount
            context.stroke(
                path,
                with: .color(isDrawn ? SaeTheme.Night.constellationLine : SaeTheme.Night.pendingDot),
                style: StrokeStyle(lineWidth: isDrawn ? 1.5 : 1, dash: isDrawn ? [] : [4, 5])
            )
        }
        for place in places.dropFirst(sky.filledCount) {
            // 선이 빈 동그라미 안을 지나지 않게 안쪽을 하늘색으로 덮는다.
            context.fill(RayStar.circle(place, unit * 1.5), with: .color(SaeTheme.Night.skyMiddle))
            context.stroke(
                RayStar.circle(place, unit * 1.5), with: .color(SaeTheme.Night.idleStroke),
                style: StrokeStyle(lineWidth: 1.2, dash: [3, 3])
            )
        }
    }

    private func drawStars(in context: GraphicsContext, unit: CGFloat) {
        for star in sky.visibleStars {
            let center = point(SkyLayout.position(of: star.place, in: sky), unit)
            if star.id == selected {
                context.stroke(RayStar.circle(center, unit * 5), with: .color(SaeTheme.Palette.stimulus), lineWidth: 1.5)
            }
            if case .practice = star.place {
                context.stroke(RayStar.circle(center, unit * 1.5), with: .color(SaeTheme.Night.text), lineWidth: 1.5)
            } else if let shape = shapes[star.id] {
                RayStar.draw(shape, at: center, radius: unit * 2.6, in: context)
            }
        }
    }
}

extension NightSky {
    /// 별자리 이름 — 화면 언어로 하나만.
    var constellationName: String { String(localized: String.LocalizationValue(constellation.nameKey)) }

    /// 별이 어디에 있는지 — "작은곰자리 4번째 별".
    func placeName(of star: Star) -> String {
        switch star.place {
        case .practice(let index):
            String(format: String(localized: "sky.place_practice"), index + 1)
        case .constellation(let index):
            String(format: String(localized: "sky.place_constellation"), constellationName, index + 1)
        case .scattered:
            String(localized: "sky.place_scattered")
        }
    }

    /// VoiceOver가 읽는 별 이름 — 날짜와 자리. 하루에 별이 둘일 수 있어 시각도 넣는다.
    func label(for star: Star) -> String {
        "\(star.startedAt.shown(date: .long, time: .shortened)), \(placeName(of: star))"
    }
}
