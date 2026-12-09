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
                case .search: Label("Search", systemImage: "magnifyingglass").pillStyle()
                case .anchor: Color.clear.frame(height: 1)   // empty, so it adds no visible card
                }
            }
            .padding(context.attributes.kind == .anchor ? 0 : 16)
            .activityBackgroundTint(.black)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let kind = context.attributes.kind
            let weather = kind == .weather
            let anchor = kind == .anchor
            let temp = temperatureText(context.state, stale: context.isStale)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.bottom) {
                    if anchor {
                        EmptyView()
                    } else if weather {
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
                // Compact is a plain rectangle on black, so no disc here.
                if anchor {
                    EmptyView()
                } else if weather {
                    Text(temp).pillStyle()
                } else {
                    Image(systemName: "magnifyingglass").pillStyle()
                }
            } compactTrailing: {
                EmptyView()
            } minimal: {
                if anchor {
                    EmptyView()
                } else {
                    disc(weather ? AnyView(Text(temp).discText()) : AnyView(searchIcon))
                }
            }
            // A tap uses the link on the whole Island, not on its parts.
            .widgetURL(kind == .search ? PillLink.search : PillLink.home)
            // The ring around the circle. Change these two colors to taste.
            .keylineTint(PillColors.disc)
        }
    }

    /// A colored circle that fills the Island's circle, with dark text on top.
    private func disc(_ content: AnyView) -> some View {
        ZStack {
            Circle().fill(PillColors.disc)
            content
        }
        .padding(PillColors.bleed)
    }

    private var searchIcon: some View {
        Image(systemName: "magnifyingglass")
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(PillColors.ink)
            .accessibilityLabel("Search")
    }
}

private func temperatureText(_ state: PillAttributes.ContentState, stale: Bool) -> String {
    if stale { return "–°" }
    return state.temperature.map { "\($0)°" } ?? "–°"
}

/// Sampled from the wallpaper near the Island (#DAC8B6), with black text.
enum PillColors {
    static let disc = Color(red: 218 / 255, green: 200 / 255, blue: 182 / 255)
    static let ink = Color.black
    /// How far the colored disc pushes out toward the black rim. More negative = bigger.
    /// If the edge looks cut off, move it back toward 0.
    static let bleed: CGFloat = -12
}

private extension View {
    func discText() -> some View {
        font(.system(size: 14, weight: .medium)).foregroundStyle(PillColors.ink)
    }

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
