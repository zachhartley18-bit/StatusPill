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
                if context.attributes.kind == .weather {
                    PillDetail(state: context.state, stale: context.isStale)
                } else {
                    Label("Search", systemImage: "magnifyingglass").pillStyle()
                }
            }
            .padding(16)
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let weather = context.attributes.kind == .weather
            let temp = temperatureText(context.state, stale: context.isStale)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    if weather {
                        PillDetail(state: context.state, stale: context.isStale)
                            .padding(.horizontal, 8)
                    } else {
                        Button(intent: OpenSearchIntent()) {
                            Label("Search", systemImage: "magnifyingglass")
                                .pillStyle()
                                .frame(maxWidth: .infinity, minHeight: 36)
                                .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                        }
                        .padding(.horizontal, 8)
                    }
                }
            } compactLeading: {
                if weather { Text(temp).pillStyle() } else { searchIcon }
            } compactTrailing: {
                EmptyView()
            } minimal: {
                if weather { Text(temp).pillStyle() } else { searchIcon }
            }
            // A tap uses the link on the whole Island, not on its parts.
            .widgetURL(weather ? PillLink.home : PillLink.search)
            // The ring around the circle. Change these two colors to taste.
            .keylineTint(weather ? Color(red: 1.0, green: 0.70, blue: 0.25) : .white.opacity(0.6))
        }
    }

    private var searchIcon: some View {
        Image(systemName: "magnifyingglass")
            .pillStyle()
            .accessibilityLabel("Search")
    }
}

private func temperatureText(_ state: PillAttributes.ContentState, stale: Bool) -> String {
    if stale { return "–°" }
    return state.temperature.map { "\($0)°" } ?? "–°"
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
