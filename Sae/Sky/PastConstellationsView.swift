import SaeSky
import SwiftData
import SwiftUI

/// 지난 별자리 — 홈의 하늘에는 지금의 별자리만 있으므로, 그 전의 것은 여기서 다시 연다.
///
/// 결론은 목록에 적지 않는다. 나란히 놓으면 "달랐다"가 많은 목록이 좋은 목록처럼 보인다(ROADMAP §3-1).
struct PastConstellationsView: View {
    @Query(sort: \PVTSession.startedAt) private var sessions: [PVTSession]
    @Query(sort: \Experiment.startedAt, order: .reverse) private var experiments: [Experiment]

    var body: some View {
        ScrollView {
            SaeCard {
                ForEach(experiments) { experiment in
                    row(NightSky(sessions: sessions, experiment: experiment), experiment: experiment)
                    Divider()
                }
                row(NightSky(sessions: sessions, experiment: nil), experiment: nil)
            }
            .padding(SaeTheme.Spacing.l)
        }
        .background(SaeTheme.Palette.background)
        .navigationTitle("past.title")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ sky: NightSky, experiment: Experiment?) -> some View {
        NavigationLink(value: Route.constellation(experiment?.id)) {
            HStack(spacing: SaeTheme.Spacing.l) {
                ConstellationFigure(shape: sky.constellation.shape)
                    .frame(width: 76, height: 76)
                VStack(alignment: .leading, spacing: SaeTheme.Spacing.xs) {
                    Text(sky.constellationName).foregroundStyle(Color.primary)
                    Group {
                        if let experiment { Text(verbatim: experiment.changeText) } else { Text("home.baseline_tag") }
                        Text(status(of: sky, experiment: experiment))
                    }
                    .font(SaeTheme.Typography.metric)
                    .foregroundStyle(SaeTheme.Palette.secondaryText)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").imageScale(.small).accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func status(of sky: NightSky, experiment: Experiment?) -> String {
        let count = String(
            format: String(localized: "home.star_count"), sky.filledCount, sky.constellation.shape.stars.count
        )
        if sky.isFull { return count }
        let key: String.LocalizationValue = experiment?.stoppedAt == nil ? "past.drawing" : "past.unfinished"
        return "\(count) · \(String(localized: key))"
    }
}
