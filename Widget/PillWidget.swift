import ActivityKit
import SwiftUI
import WidgetKit

@main
struct PillWidgetBundle: WidgetBundle {
    var body: some Widget { PillLiveActivity() }
}

struct PillLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PillAttributes.self) { context in
            // Lock Screen card
            Group {
                switch context.attributes.kind {
                case .weather: PillDetail(state: context.state, stale: context.isStale)
                case .anchor: Color.clear.frame(height: 1)   // empty, so it adds no visible card
                }
            }
            .padding(context.attributes.kind == .anchor ? 0 : 16)
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let anchor = context.attributes.kind == .anchor
            let temp = temperatureText(context.state, stale: context.isStale)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    if anchor {
                        EmptyView()
                    } else {
                        PillDetail(state: context.state, stale: context.isStale)
                            .padding(.horizontal, 8)
                    }
                }
            } compactLeading: {
                if !anchor { Text(temp).pillStyle() }
            } compactTrailing: {
                EmptyView()
            } minimal: {
                if !anchor { Text(temp).pillStyle() }
            }
            .widgetURL(PillLink.home)
            // The ring around the circle. Change the color to taste.
            .keylineTint(anchor ? Color.clear : PillColors.weatherRing)
        }
    }
}

private func temperatureText(_ state: PillAttributes.ContentState, stale: Bool) -> String {
    if stale { return "–°" }
    return state.temperature.map { "\($0)°" } ?? "–°"
}

enum PillColors {
    static let weatherRing = Color(red: 1.0, green: 0.70, blue: 0.25)
}

private extension View {
    func pillStyle() -> some View {
        // San Francisco Regular, as in the InstaLauncher list.
        font(.system(size: 15, weight: .regular))
            .foregroundStyle(.white)
    }
}

struct PillDetail: View {
    let state: PillAttributes.ContentState
    let stale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Date(), format: .dateTime.weekday(.wide).month(.abbreviated).day())
            HStack(alignment: .firstTextBaseline) {
                Text(temperatureText(state, stale: stale))
                    .font(.system(size: 30, weight: .regular))
                Spacer()
                Text(stale ? "Paused" : state.condition)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.system(size: 17, weight: .regular))
        .foregroundStyle(.white)
    }
}
